import Foundation
import Firebase
import SwiftSignalKit
import Postbox

private let trackedChannelMembershipCheckInterval: Int32 = 12 * 60 * 60
private let trackedChannelBannerDismissCooldown: Int32 = 2 * 24 * 60 * 60

public enum TrackedChannelMembershipStatus: Int32, Codable {
    case unknown = 0
    case unsubscribed = 1
    case subscribed = 2
}

public struct TrackedChannelMembershipState: Equatable {
    public let status: TrackedChannelMembershipStatus
    public let lastCheckTimestamp: Int32?
    public let forceRecheckOnNextChatListUpdate: Bool
    
    public init(
        status: TrackedChannelMembershipStatus,
        lastCheckTimestamp: Int32?,
        forceRecheckOnNextChatListUpdate: Bool
    ) {
        self.status = status
        self.lastCheckTimestamp = lastCheckTimestamp
        self.forceRecheckOnNextChatListUpdate = forceRecheckOnNextChatListUpdate
    }
    
    static let initial = TrackedChannelMembershipState(
        status: .unknown,
        lastCheckTimestamp: nil,
        forceRecheckOnNextChatListUpdate: false
    )
}

private protocol TrackedChannelBannerStorage {
    func membershipState(accountPeerId: PeerId) -> Signal<TrackedChannelMembershipState, NoError>
    func updateMembershipState(
        accountPeerId: PeerId,
        clearDismissTimestamp: Bool,
        _ f: @escaping (TrackedChannelMembershipState) -> TrackedChannelMembershipState
    ) -> Signal<Void, NoError>
    func dismissTimestamp() -> Signal<Int32?, NoError>
    func setDismissTimestamp(_ timestamp: Int32?) -> Signal<Void, NoError>
}

private final class TrackedChannelMembershipNotice: Codable {
    let status: Int32
    let lastCheckTimestamp: Int32?
    let forceRecheckOnNextChatListUpdate: Bool
    
    init(state: TrackedChannelMembershipState) {
        self.status = state.status.rawValue
        self.lastCheckTimestamp = state.lastCheckTimestamp
        self.forceRecheckOnNextChatListUpdate = state.forceRecheckOnNextChatListUpdate
    }
    
    var state: TrackedChannelMembershipState {
        return TrackedChannelMembershipState(
            status: TrackedChannelMembershipStatus(rawValue: self.status) ?? .unknown,
            lastCheckTimestamp: self.lastCheckTimestamp,
            forceRecheckOnNextChatListUpdate: self.forceRecheckOnNextChatListUpdate
        )
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        self.status = try container.decode(Int32.self, forKey: "s")
        self.lastCheckTimestamp = try container.decodeIfPresent(Int32.self, forKey: "t")
        self.forceRecheckOnNextChatListUpdate = try container.decodeIfPresent(Int32.self, forKey: "f") == 1
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        try container.encode(self.status, forKey: "s")
        try container.encodeIfPresent(self.lastCheckTimestamp, forKey: "t")
        try container.encode((self.forceRecheckOnNextChatListUpdate ? 1 : 0) as Int32, forKey: "f")
    }
}

private final class TrackedChannelTimestampNotice: Codable {
    let value: Int32
    
    init(value: Int32) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        self.value = try container.decode(Int32.self, forKey: "v")
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        try container.encode(self.value, forKey: "v")
    }
}

private func trackedChannelNoticeNamespace(_ namespace: Int32) -> ValueBoxKey {
    let key = ValueBoxKey(length: 4)
    key.setInt32(0, value: namespace)
    return key
}

private func trackedChannelGlobalNoticeKey(_ key: Int32) -> ValueBoxKey {
    let value = ValueBoxKey(length: 4)
    value.setInt32(0, value: key)
    return value
}

private func trackedChannelPeerScopedNoticeKey(peerId: PeerId, key: Int32) -> ValueBoxKey {
    let value = ValueBoxKey(length: 12)
    value.setInt64(0, value: peerId.toInt64())
    value.setInt32(8, value: key)
    return value
}

private enum TrackedChannelBannerNoticeKeys {
    private static let applicationSpecificGlobalNamespace: Int32 = 2
    private static let trackedChannelMembershipNamespace: Int32 = 12
    private static let publicChannelLinkGlobalKey: Int32 = 5
    
    static func dismissTimestamp() -> NoticeEntryKey {
        return NoticeEntryKey(
            namespace: trackedChannelNoticeNamespace(applicationSpecificGlobalNamespace),
            key: trackedChannelGlobalNoticeKey(publicChannelLinkGlobalKey)
        )
    }
    
    static func membershipState(peerId: PeerId) -> NoticeEntryKey {
        return NoticeEntryKey(
            namespace: trackedChannelNoticeNamespace(trackedChannelMembershipNamespace),
            key: trackedChannelPeerScopedNoticeKey(peerId: peerId, key: 0)
        )
    }
}

private final class AccountManagerTrackedChannelBannerStorage: TrackedChannelBannerStorage {
    private let accountManager: AccountManager<TelegramAccountManagerTypes>
    
    init(accountManager: AccountManager<TelegramAccountManagerTypes>) {
        self.accountManager = accountManager
    }
    
    func membershipState(accountPeerId: PeerId) -> Signal<TrackedChannelMembershipState, NoError> {
        return self.accountManager.noticeEntry(key: TrackedChannelBannerNoticeKeys.membershipState(peerId: accountPeerId))
        |> map { entry -> TrackedChannelMembershipState in
            if let value = entry.value?.get(TrackedChannelMembershipNotice.self) {
                return value.state
            } else {
                return .initial
            }
        }
        |> distinctUntilChanged
    }
    
    func updateMembershipState(
        accountPeerId: PeerId,
        clearDismissTimestamp: Bool,
        _ f: @escaping (TrackedChannelMembershipState) -> TrackedChannelMembershipState
    ) -> Signal<Void, NoError> {
        return self.accountManager.transaction { transaction -> Void in
            let key = TrackedChannelBannerNoticeKeys.membershipState(peerId: accountPeerId)
            let currentState: TrackedChannelMembershipState
            if let value = transaction.getNotice(key)?.get(TrackedChannelMembershipNotice.self) {
                currentState = value.state
            } else {
                currentState = .initial
            }
            let updatedState = f(currentState)
            if updatedState != currentState {
                if let entry = CodableEntry(TrackedChannelMembershipNotice(state: updatedState)) {
                    transaction.setNotice(key, entry)
                }
            }
            if clearDismissTimestamp {
                transaction.setNotice(TrackedChannelBannerNoticeKeys.dismissTimestamp(), nil)
            }
        }
    }
    
    func dismissTimestamp() -> Signal<Int32?, NoError> {
        return self.accountManager.noticeEntry(key: TrackedChannelBannerNoticeKeys.dismissTimestamp())
        |> map { entry -> Int32? in
            return entry.value?.get(TrackedChannelTimestampNotice.self)?.value
        }
        |> distinctUntilChanged
    }
    
    func setDismissTimestamp(_ timestamp: Int32?) -> Signal<Void, NoError> {
        return self.accountManager.transaction { transaction -> Void in
            if let timestamp {
                if let entry = CodableEntry(TrackedChannelTimestampNotice(value: timestamp)) {
                    transaction.setNotice(TrackedChannelBannerNoticeKeys.dismissTimestamp(), entry)
                }
            } else {
                transaction.setNotice(TrackedChannelBannerNoticeKeys.dismissTimestamp(), nil)
            }
        }
    }
}

private struct TrackedChannelMembershipEvaluator {
    func status(chatList: EngineChatList, trackedChannelId: Int64) -> TrackedChannelMembershipStatus {
        let isSubscribed = chatList.items.contains { item in
            guard let peer = item.renderedPeer.peer else {
                return false
            }
            return peer.id.toInt64() == trackedChannelId
        }
        return isSubscribed ? .subscribed : .unsubscribed
    }
}

final class TrackedChannelBannerManager {
    private let accountPeerId: PeerId
    private let storage: TrackedChannelBannerStorage
    private let membershipEvaluator: TrackedChannelMembershipEvaluator
    private let currentTrackedChannelId: () -> Int64?
    private let currentTimestamp: () -> Int32
    private let checkInProgress = Atomic<Bool>(value: false)
    
    init(
        accountPeerId: PeerId,
        accountManager: AccountManager<TelegramAccountManagerTypes>,
        currentTrackedChannelId: @escaping () -> Int64? = {
            return FirebaseRemoteConfig.shared.tgChannelId().flatMap(Int64.init)
        },
        currentTimestamp: @escaping () -> Int32 = {
            return Int32(Date().timeIntervalSince1970)
        }
    ) {
        self.accountPeerId = accountPeerId
        self.storage = AccountManagerTrackedChannelBannerStorage(accountManager: accountManager)
        self.membershipEvaluator = TrackedChannelMembershipEvaluator()
        self.currentTrackedChannelId = currentTrackedChannelId
        self.currentTimestamp = currentTimestamp
    }
    
    func shouldShowBanner() -> Signal<Bool, NoError> {
        return combineLatest(
            self.storage.membershipState(accountPeerId: self.accountPeerId),
            self.storage.dismissTimestamp(),
            self.currentTimestampSignal()
        )
        |> map { membershipState, dismissTimestamp, timestamp -> Bool in
            if membershipState.status == .subscribed {
                return false
            }
            if let dismissTimestamp, dismissTimestamp + trackedChannelBannerDismissCooldown > timestamp {
                return false
            }
            return true
        }
        |> distinctUntilChanged
    }
    
    func handleChatListUpdate(_ chatList: EngineChatList) {
        guard let trackedChannelId = self.currentTrackedChannelId() else {
            return
        }
        let timestamp = self.currentTimestamp()
        let _ = (self.storage.membershipState(accountPeerId: self.accountPeerId)
        |> take(1)).startStandalone(next: { [weak self] state in
            guard let self else {
                return
            }
            guard self.shouldPerformMembershipCheck(state: state, timestamp: timestamp) else {
                return
            }
            guard self.beginCheck() else {
                return
            }
            
            let nextStatus = self.membershipEvaluator.status(chatList: chatList, trackedChannelId: trackedChannelId)
            let shouldClearDismissTimestamp = state.status == .subscribed && nextStatus == .unsubscribed
            
            let _ = self.storage.updateMembershipState(
                accountPeerId: self.accountPeerId,
                clearDismissTimestamp: shouldClearDismissTimestamp,
                { _ in
                    return TrackedChannelMembershipState(
                        status: nextStatus,
                        lastCheckTimestamp: timestamp,
                        forceRecheckOnNextChatListUpdate: false
                    )
                }
            ).startStandalone(completed: { [weak self] in
                self?.endCheck()
            })
        })
    }
    
    func handleBannerTap() -> Signal<Void, NoError> {
        return self.storage.updateMembershipState(accountPeerId: self.accountPeerId, clearDismissTimestamp: false, { state in
            return TrackedChannelMembershipState(
                status: state.status,
                lastCheckTimestamp: state.lastCheckTimestamp,
                forceRecheckOnNextChatListUpdate: true
            )
        })
    }
    
    func handleBannerDismiss() -> Signal<Void, NoError> {
        return self.storage.setDismissTimestamp(self.currentTimestamp())
    }
    
    func handleAppDidBecomeActive() -> Signal<Void, NoError> {
        return self.storage.updateMembershipState(accountPeerId: self.accountPeerId, clearDismissTimestamp: false, { state in
            guard state.status == .subscribed else {
                return state
            }
            return TrackedChannelMembershipState(
                status: state.status,
                lastCheckTimestamp: state.lastCheckTimestamp,
                forceRecheckOnNextChatListUpdate: true
            )
        })
    }
    
    private func currentTimestampSignal() -> Signal<Int32, NoError> {
        return Signal { [currentTimestamp] subscriber in
            subscriber.putNext(currentTimestamp())
            
            let timer = SwiftSignalKit.Timer(
                timeout: 60.0,
                repeat: true,
                completion: {
                    subscriber.putNext(currentTimestamp())
                },
                queue: Queue.concurrentDefaultQueue()
            )
            timer.start()
            
            return ActionDisposable {
                timer.invalidate()
            }
        }
    }
    
    private func shouldPerformMembershipCheck(state: TrackedChannelMembershipState, timestamp: Int32) -> Bool {
        if state.forceRecheckOnNextChatListUpdate {
            return true
        }
        guard let lastCheckTimestamp = state.lastCheckTimestamp else {
            return true
        }
        return lastCheckTimestamp + trackedChannelMembershipCheckInterval <= timestamp
    }
    
    private func beginCheck() -> Bool {
        var didBegin = false
        let _ = self.checkInProgress.modify { current in
            if current {
                return current
            } else {
                didBegin = true
                return true
            }
        }
        return didBegin
    }
    
    private func endCheck() {
        let _ = self.checkInProgress.swap(false)
    }
}
