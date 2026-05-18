import Foundation
import Postbox
import SwiftSignalKit

public let ReviewDemoModeDefaultsKey = "ReviewDemoModeEnabled"
public let ReviewDemoContactsPermissionGrantedDefaultsKey = "ReviewDemoContactsPermissionGranted"
public let ReviewDemoCallsSeededDefaultsKey = "ReviewDemoCallsSeeded"
public let ReviewDemoCallsVariantsSeededV4DefaultsKey = "ReviewDemoCallsVariantsSeededV4"

public struct ReviewDemoContact {
    public let peerId: PeerId
    public let firstName: String
    public let lastName: String
    public let phoneNumber: String

    public init(peerId: PeerId, firstName: String, lastName: String, phoneNumber: String) {
        self.peerId = peerId
        self.firstName = firstName
        self.lastName = lastName
        self.phoneNumber = phoneNumber
    }
}

public enum ReviewDemoData {
    private static func makePeerId(_ value: Int64) -> PeerId {
        return PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(value))
    }

    public static let reviewMockPhoneDigits = "15550001111"
    public static let reviewMockOtpCode = "11111"

    public static let chatContact = ReviewDemoContact(
        peerId: makePeerId(15550002222),
        firstName: "Demo Chat",
        lastName: "Friend",
        phoneNumber: "15550002222"
    )

    public static let callContact = ReviewDemoContact(
        peerId: makePeerId(15550003333),
        firstName: "Demo Call",
        lastName: "Friend",
        phoneNumber: "15550003333"
    )

    public static let contactsContact = ReviewDemoContact(
        peerId: makePeerId(15550004444),
        firstName: "Demo Contact",
        lastName: "Friend",
        phoneNumber: "15550004444"
    )

    public static let contacts: [ReviewDemoContact] = [
        chatContact,
        callContact,
        contactsContact
    ]

    public static var contactPeerIds: Set<PeerId> {
        return Set(self.contacts.map(\.peerId))
    }

    public static func isDemoModeEnabled() -> Bool {
        return UserDefaults.standard.bool(forKey: ReviewDemoModeDefaultsKey)
    }

    public static func shouldExposeDemoContactsInContactsTab() -> Bool {
        return UserDefaults.standard.bool(forKey: ReviewDemoContactsPermissionGrantedDefaultsKey)
    }

    public static func isMockLogin(phoneDigits: String, otpDigits: String) -> Bool {
        return phoneDigits == self.reviewMockPhoneDigits && otpDigits == self.reviewMockOtpCode
    }

    public static func isDemoPeer(_ peerId: PeerId) -> Bool {
        return self.contactPeerIds.contains(peerId)
    }
}

public func ensureReviewDemoData(account: Account) -> Signal<Never, NoError> {
    guard ReviewDemoData.isDemoModeEnabled() else {
        return .complete()
    }
    return account.postbox.transaction { transaction in
        ensureReviewDemoData(transaction: transaction, selfPeerId: account.peerId)
    }
    |> ignoreValues
}

public func ensureReviewDemoData(transaction: Transaction, selfPeerId: PeerId) {
    guard ReviewDemoData.isDemoModeEnabled() else {
        return
    }

    var peers: [TelegramUser] = []
    for contact in ReviewDemoData.contacts {
        peers.append(makeReviewDemoUser(contact))
    }
    transaction.updatePeersInternal(peers, update: { _, updated -> Peer? in
        return updated
    })

    var contactPeerIds = transaction.getContactPeerIds()
    if ReviewDemoData.shouldExposeDemoContactsInContactsTab() {
        for peerId in ReviewDemoData.contactPeerIds {
            contactPeerIds.insert(peerId)
        }
    } else {
        for peerId in ReviewDemoData.contactPeerIds {
            contactPeerIds.remove(peerId)
        }
    }
    transaction.replaceContactPeerIds(contactPeerIds)

    for peerId in ReviewDemoData.contactPeerIds {
        if case .notIncluded = transaction.getPeerChatListInclusion(peerId) {
            transaction.updatePeerChatListInclusion(peerId, inclusion: .ifHasMessagesOrOneOf(groupId: .root, pinningIndex: nil, minTimestamp: nil))
        }
    }

    // Demo chats are local-only, so remote history holes must be cleared.
    // Otherwise ChatHistory tries to fetch from network and stays in loading state.
    for peerId in ReviewDemoData.contactPeerIds {
        transaction.removeHole(
            peerId: peerId,
            threadId: nil,
            namespace: Namespaces.Message.Cloud,
            space: .everywhere,
            range: 1 ... (Int32.max - 1)
        )
        for tag in MessageTags.all {
            transaction.removeHole(
                peerId: peerId,
                threadId: nil,
                namespace: Namespaces.Message.Cloud,
                space: .tag(tag),
                range: 1 ... (Int32.max - 1)
            )
        }
    }

    let now = Int32(Date().timeIntervalSince1970)
    var callId: Int64 = 7_000_000_000
    func nextCallId() -> Int64 {
        callId += 1
        return callId
    }

    let chatPeerId = ReviewDemoData.chatContact.peerId
    let callPeerId = ReviewDemoData.callContact.peerId
    let contactsPeerId = ReviewDemoData.contactsContact.peerId

    var messagesToInsert: [StoreMessage] = []

    if transaction.getTopPeerMessageIndex(peerId: chatPeerId, namespace: Namespaces.Message.Cloud) == nil {
        var messageId = (transaction.getTopPeerMessageId(peerId: chatPeerId, namespace: Namespaces.Message.Cloud)?.id ?? 1000)
        func nextChatMessageId() -> Int32 {
            messageId += 1
            return messageId
        }

        messagesToInsert.append(makeReviewDemoTextMessage(
            peerId: chatPeerId,
            authorId: chatPeerId,
            messageId: nextChatMessageId(),
            timestamp: now - 1400,
            text: "Demo message: Hello from Demo Chat Friend.",
            incoming: true
        ))
        messagesToInsert.append(makeReviewDemoTextMessage(
            peerId: chatPeerId,
            authorId: selfPeerId,
            messageId: nextChatMessageId(),
            timestamp: now - 1300,
            text: "Demo message: Hi! This is a demo chat.",
            incoming: false
        ))
        messagesToInsert.append(makeReviewDemoTextMessage(
            peerId: chatPeerId,
            authorId: chatPeerId,
            messageId: nextChatMessageId(),
            timestamp: now - 1200,
            text: "Demo message: How are you?",
            incoming: true
        ))

        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: chatPeerId,
            authorId: chatPeerId,
            messageId: nextChatMessageId(),
            timestamp: now - 1000,
            incoming: true,
            callId: nextCallId(),
            discardReason: .hangup,
            duration: 83,
            isVideo: false
        ))
        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: chatPeerId,
            authorId: selfPeerId,
            messageId: nextChatMessageId(),
            timestamp: now - 700,
            incoming: false,
            callId: nextCallId(),
            discardReason: .hangup,
            duration: 112,
            isVideo: false
        ))
    }

    if transaction.getTopPeerMessageIndex(peerId: callPeerId, namespace: Namespaces.Message.Cloud) == nil {
        var messageId = (transaction.getTopPeerMessageId(peerId: callPeerId, namespace: Namespaces.Message.Cloud)?.id ?? 1000)
        messageId += 1
        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: callPeerId,
            authorId: selfPeerId,
            messageId: messageId,
            timestamp: now - 900,
            incoming: false,
            callId: nextCallId(),
            discardReason: .hangup,
            duration: 46,
            isVideo: false
        ))
    }

    if transaction.getTopPeerMessageIndex(peerId: contactsPeerId, namespace: Namespaces.Message.Cloud) == nil {
        var messageId = (transaction.getTopPeerMessageId(peerId: contactsPeerId, namespace: Namespaces.Message.Cloud)?.id ?? 1000)
        messageId += 1
        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: contactsPeerId,
            authorId: contactsPeerId,
            messageId: messageId,
            timestamp: now - 800,
            incoming: true,
            callId: nextCallId(),
            discardReason: .missed,
            duration: nil,
            isVideo: false
        ))
    }

    if !UserDefaults.standard.bool(forKey: ReviewDemoCallsSeededDefaultsKey) {
        var callPeerMessageId = (transaction.getTopPeerMessageId(peerId: callPeerId, namespace: Namespaces.Message.Cloud)?.id ?? 1000)
        callPeerMessageId += 1
        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: callPeerId,
            authorId: callPeerId,
            messageId: callPeerMessageId,
            timestamp: now - 3600,
            incoming: true,
            callId: nextCallId(),
            discardReason: .hangup,
            duration: 215,
            isVideo: false
        ))

        var contactsPeerMessageId = (transaction.getTopPeerMessageId(peerId: contactsPeerId, namespace: Namespaces.Message.Cloud)?.id ?? 1000)
        contactsPeerMessageId += 1
        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: contactsPeerId,
            authorId: selfPeerId,
            messageId: contactsPeerMessageId,
            timestamp: now - 7200,
            incoming: false,
            callId: nextCallId(),
            discardReason: .hangup,
            duration: 61,
            isVideo: false
        ))

        UserDefaults.standard.set(true, forKey: ReviewDemoCallsSeededDefaultsKey)
    }

    func appendGuaranteedCallIfMissing(
        peerId: PeerId,
        messageId: Int32,
        timestamp: Int32,
        incoming: Bool,
        authorId: PeerId,
        discardReason: PhoneCallDiscardReason?,
        duration: Int32?
    ) {
        let id = MessageId(peerId: peerId, namespace: Namespaces.Message.Cloud, id: messageId)
        if transaction.getMessage(id) == nil {
            messagesToInsert.append(makeReviewDemoCallMessage(
                peerId: peerId,
                authorId: authorId,
                messageId: messageId,
                timestamp: timestamp,
                incoming: incoming,
                callId: nextCallId(),
                discardReason: discardReason,
                duration: duration,
                isVideo: false
            ))
        }
    }

    if !UserDefaults.standard.bool(forKey: ReviewDemoCallsVariantsSeededV4DefaultsKey) {
        appendGuaranteedCallIfMissing(
            peerId: ReviewDemoData.chatContact.peerId,
            messageId: 990_011,
            timestamp: now - 90,
            incoming: true,
            authorId: ReviewDemoData.chatContact.peerId,
            discardReason: .hangup,
            duration: 127
        )
        appendGuaranteedCallIfMissing(
            peerId: ReviewDemoData.contactsContact.peerId,
            messageId: 990_012,
            timestamp: now - 110,
            incoming: true,
            authorId: ReviewDemoData.contactsContact.peerId,
            discardReason: .missed,
            duration: nil
        )
        appendGuaranteedCallIfMissing(
            peerId: ReviewDemoData.callContact.peerId,
            messageId: 990_013,
            timestamp: now - 130,
            incoming: false,
            authorId: selfPeerId,
            discardReason: .disconnect,
            duration: nil
        )
        appendGuaranteedCallIfMissing(
            peerId: ReviewDemoData.chatContact.peerId,
            messageId: 990_014,
            timestamp: now - 150,
            incoming: false,
            authorId: selfPeerId,
            discardReason: .busy,
            duration: nil
        )
        messagesToInsert.append(makeReviewDemoCallMessage(
            peerId: ReviewDemoData.contactsContact.peerId,
            authorId: selfPeerId,
            messageId: 990_015,
            timestamp: now - 170,
            incoming: false,
            callId: nextCallId(),
            discardReason: .hangup,
            duration: 185,
            isVideo: true
        ))
        UserDefaults.standard.set(true, forKey: ReviewDemoCallsVariantsSeededV4DefaultsKey)
    }

    if !messagesToInsert.isEmpty {
        var demoCallMessages: [StoreMessage] = []
        for message in messagesToInsert {
            for media in message.media {
                if let action = media as? TelegramMediaAction, case .phoneCall = action.action {
                    demoCallMessages.append(message)
                    break
                }
            }
        }

        if !demoCallMessages.isEmpty {
            transaction.replaceGlobalMessageTagsHole(
                globalTags: [.Calls, .MissedCalls],
                index: MessageIndex.absoluteUpperBound(),
                with: nil,
                messages: demoCallMessages
            )
        }

        let _ = transaction.addMessages(messagesToInsert, location: .UpperHistoryBlock)
    }
}

private func makeReviewDemoUser(_ contact: ReviewDemoContact) -> TelegramUser {
    return TelegramUser(
        id: contact.peerId,
        accessHash: nil,
        firstName: contact.firstName,
        lastName: contact.lastName,
        username: nil,
        phone: contact.phoneNumber,
        photo: [],
        botInfo: nil,
        restrictionInfo: nil,
        flags: [],
        emojiStatus: nil,
        usernames: [],
        storiesHidden: nil,
        nameColor: nil,
        backgroundEmojiId: nil,
        profileColor: nil,
        profileBackgroundEmojiId: nil,
        subscriberCount: nil,
        verificationIconFileId: nil
    )
}

private func makeReviewDemoTextMessage(peerId: PeerId, authorId: PeerId, messageId: Int32, timestamp: Int32, text: String, incoming: Bool) -> StoreMessage {
    let (tags, globalTags) = tagsForStoreMessage(
        incoming: incoming,
        attributes: [],
        media: [],
        textEntities: nil,
        isPinned: false
    )
    return StoreMessage(
        id: MessageId(peerId: peerId, namespace: Namespaces.Message.Cloud, id: messageId),
        customStableId: nil,
        globallyUniqueId: Int64(timestamp) * 10_000 + Int64(messageId),
        groupingKey: nil,
        threadId: nil,
        timestamp: timestamp,
        flags: incoming ? [.Incoming] : [],
        tags: tags,
        globalTags: globalTags,
        localTags: [],
        forwardInfo: nil,
        authorId: authorId,
        text: text,
        attributes: [],
        media: []
    )
}

private func makeReviewDemoCallMessage(peerId: PeerId, authorId: PeerId, messageId: Int32, timestamp: Int32, incoming: Bool, callId: Int64, discardReason: PhoneCallDiscardReason?, duration: Int32?, isVideo: Bool) -> StoreMessage {
    let media: [Media] = [TelegramMediaAction(action: .phoneCall(callId: callId, discardReason: discardReason, duration: duration, isVideo: isVideo))]
    let (tags, globalTags) = tagsForStoreMessage(
        incoming: incoming,
        attributes: [],
        media: media,
        textEntities: nil,
        isPinned: false
    )
    return StoreMessage(
        id: MessageId(peerId: peerId, namespace: Namespaces.Message.Cloud, id: messageId),
        customStableId: nil,
        globallyUniqueId: Int64(timestamp) * 10_000 + Int64(messageId),
        groupingKey: nil,
        threadId: nil,
        timestamp: timestamp,
        flags: incoming ? [.Incoming] : [],
        tags: tags,
        globalTags: globalTags,
        localTags: [],
        forwardInfo: nil,
        authorId: authorId,
        text: "",
        attributes: [],
        media: media
    )
}
