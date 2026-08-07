import Foundation
import SwiftSignalKit
import Firebase

public struct VpGramReviewPromptState: Equatable {
    public let shouldPresentPrompt: Bool
    
    public init(shouldPresentPrompt: Bool) {
        self.shouldPresentPrompt = shouldPresentPrompt
    }
}

public final class VpGramReviewPromptManager {
    
    public static let shared = VpGramReviewPromptManager()
    
    public var state: Signal<VpGramReviewPromptState, NoError> {
        self.statePromise.get()
    }
    
    private let userDefaults: UserDefaults
    private let remoteConfig: RemoteConfigProtocol
    private let statePromise: ValuePromise<VpGramReviewPromptState>
    
    private init(
        userDefaults: UserDefaults = .standard,
        remoteConfig: RemoteConfigProtocol = FirebaseRemoteConfig.shared
    ) {
        self.userDefaults = userDefaults
        self.remoteConfig = remoteConfig
        self.statePromise = ValuePromise(VpGramReviewPromptState(shouldPresentPrompt: false), ignoreRepeated: true)
        self.refreshState()
    }
    
    public func markFirstSignInNow() {
        if self.userDefaults.vpgramReviewPromptFirstSignInAt == nil {
            self.userDefaults.vpgramReviewPromptFirstSignInAt = self.now
        }
        self.refreshState()
    }
    
    public func handleAuthorizedUserAvailable() {
        if self.userDefaults.vpgramReviewPromptFirstSignInAt == nil {
            // Existing users don't have historical telemetry for this feature,
            // so we backfill the entry date and open count to make them eligible.
            self.userDefaults.vpgramReviewPromptFirstSignInAt = self.now - Constants.minDaysSinceFirstSignIn
            self.userDefaults.vpgramReviewPromptQualifiedOpens = max(
                self.userDefaults.vpgramReviewPromptQualifiedOpens,
                Constants.minQualifiedOpens
            )
        }
        self.refreshState()
    }
    
    public func handleDidBecomeActive() {
        let lastSeenAt = self.userDefaults.vpgramReviewPromptLastSeenAt
        if lastSeenAt == nil || self.now - (lastSeenAt ?? 0.0) >= Constants.minAbsenceDuration {
            self.userDefaults.vpgramReviewPromptQualifiedOpens += 1
        }
        self.refreshState()
    }
    
    public func handleDidEnterBackground() {
        self.userDefaults.vpgramReviewPromptLastSeenAt = self.now
    }
    
    public func handleWillTerminate() {
        self.userDefaults.vpgramReviewPromptLastSeenAt = self.now
    }
    
    public func markPromptPresentedNow() {
        self.userDefaults.vpgramReviewPromptLastPromptAt = self.now
        self.refreshState()
    }
    
    public func handleInitialDismiss() {
        self.applyCooldown()
    }
    
    public func handleAppStoreDismiss() {
        self.applyCooldown()
    }
    
    public func handleProblemReport() {
        self.applyCooldown()
    }
    
    public func handleAppStoreOpen() {
        self.markCurrentOpenHandled()
        self.userDefaults.vpgramReviewPromptIsFlowCompleted = true
        self.refreshState()
    }
    
    private func refreshState() {
        self.statePromise.set(VpGramReviewPromptState(shouldPresentPrompt: self.shouldPresentPrompt))
    }
    
    private var shouldPresentPrompt: Bool {
        guard !self.userDefaults.vpgramReviewPromptIsFlowCompleted else {
            return false
        }
        guard let firstSignInAt = self.userDefaults.vpgramReviewPromptFirstSignInAt else {
            return false
        }
        guard self.userDefaults.vpgramReviewPromptQualifiedOpens >= Constants.minQualifiedOpens else {
            return false
        }
        guard self.now - firstSignInAt >= Constants.minDaysSinceFirstSignIn else {
            return false
        }
        guard self.userDefaults.vpgramReviewPromptLastHandledOpen < self.userDefaults.vpgramReviewPromptQualifiedOpens else {
            return false
        }
        if let lastPromptAt = self.userDefaults.vpgramReviewPromptLastPromptAt,
           self.now - lastPromptAt < self.cooldown {
            return false
        }
        return true
    }
    
    private var cooldown: TimeInterval {
        let cooldownDays = self.remoteConfig.reviewPromptCooldownDays()
        let days = cooldownDays > 0 ? cooldownDays : Constants.defaultCooldownDays
        return TimeInterval(days) * Constants.secondsPerDay
    }
    
    private var now: TimeInterval {
        Date().timeIntervalSince1970
    }
    
    private func applyCooldown() {
        self.markCurrentOpenHandled()
        if self.userDefaults.vpgramReviewPromptLastPromptAt == nil {
            self.userDefaults.vpgramReviewPromptLastPromptAt = self.now
        }
        self.refreshState()
    }
    
    private func markCurrentOpenHandled() {
        self.userDefaults.vpgramReviewPromptLastHandledOpen = self.userDefaults.vpgramReviewPromptQualifiedOpens
    }

    private enum Constants {
        static let defaultCooldownDays = 7
        static let secondsPerDay: TimeInterval = 24.0 * 60.0 * 60.0
        static let minDaysSinceFirstSignIn: TimeInterval = 3.0 * secondsPerDay
        static let minAbsenceDuration: TimeInterval = 60.0 * 60.0
        static let minQualifiedOpens: Int = 10
    }
}
