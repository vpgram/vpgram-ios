import Foundation
import Postbox
import SwiftSignalKit
import TelegramCore
import Display
import AlertUI
import PresentationDataUtils

final class ReviewDemoAutoReplyManager {
    private let context: AccountContextImpl
    private let disposable = MetaDisposable()
    private var handledOutgoingMessageIds = Set<MessageId>()

    init(context: AccountContextImpl) {
        self.context = context

        let peerId = ReviewDemoData.chatContact.peerId
        self.disposable.set((context.account.postbox.aroundMessageHistoryViewForLocation(
            .peer(peerId: peerId, threadId: nil),
            anchor: .upperBound,
            ignoreMessagesInTimestampRange: nil,
            ignoreMessageIds: Set(),
            count: 20,
            fixedCombinedReadStates: nil,
            topTaggedMessageIdNamespaces: Set(),
            tag: nil,
            appendMessagesFromTheSameGroup: false,
            namespaces: .not(Namespaces.Message.allNonRegular),
            orderStatistics: []
        )
        |> map { view, _, _ -> Message? in
            return view.entries.max(by: { lhs, rhs in
                lhs.message.index < rhs.message.index
            })?.message
        }
        |> distinctUntilChanged(isEqual: { lhs, rhs in
            if let lhs, let rhs {
                return lhs.id == rhs.id
            }
            return lhs == nil && rhs == nil
        })
        |> deliverOnMainQueue).start(next: { [weak self] message in
            guard let self, let message else {
                return
            }
            guard message.id.peerId == peerId else {
                return
            }
            guard !message.flags.contains(.Incoming) else {
                return
            }
            guard message.author?.id == self.context.account.peerId else {
                return
            }
            guard !message.text.isEmpty else {
                return
            }
            guard !message.text.lowercased().hasPrefix("demo message:") else {
                return
            }
            guard !self.handledOutgoingMessageIds.contains(message.id) else {
                return
            }

            self.handledOutgoingMessageIds.insert(message.id)
        }))
    }

    deinit {
        self.disposable.dispose()
    }
}

enum ReviewDemoSupport {
    static func handleDemoCallAttemptIfNeeded(context: AccountContextImpl, peerId: PeerId) -> Bool {
        guard ReviewDemoData.isDemoModeEnabled(), ReviewDemoData.isDemoPeer(peerId) else {
            return false
        }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        context.sharedContext.mainWindow?.present(
            textAlertController(
                context: context,
                title: "Demo call",
                text: "Demo call: calling is disabled in review mode.",
                actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]
            ),
            on: .root
        )
        return true
    }
}
