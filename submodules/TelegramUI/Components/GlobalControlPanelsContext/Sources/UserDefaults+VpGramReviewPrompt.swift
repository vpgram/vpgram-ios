import Foundation

private enum VpGramReviewPromptUserDefaultsKeys {
    static let firstSignInAt = "vpgram.reviewPrompt.firstSignInTimestamp"
    static let lastSeenAt = "vpgram.reviewPrompt.lastSeenTimestamp"
    static let qualifiedOpens = "vpgram.reviewPrompt.qualifiedOpenCount"
    static let lastHandledOpen = "vpgram.reviewPrompt.lastHandledOpenCount"
    static let lastPromptAt = "vpgram.reviewPrompt.lastPresentedTimestamp"
    static let isFlowCompleted = "vpgram.reviewPrompt.isFlowCompleted"
}

extension UserDefaults {
    var vpgramReviewPromptFirstSignInAt: TimeInterval? {
        get {
            self.object(forKey: VpGramReviewPromptUserDefaultsKeys.firstSignInAt) as? TimeInterval
        }
        set {
            self.set(newValue, forKey: VpGramReviewPromptUserDefaultsKeys.firstSignInAt)
        }
    }
    
    var vpgramReviewPromptLastSeenAt: TimeInterval? {
        get {
            self.object(forKey: VpGramReviewPromptUserDefaultsKeys.lastSeenAt) as? TimeInterval
        }
        set {
            self.set(newValue, forKey: VpGramReviewPromptUserDefaultsKeys.lastSeenAt)
        }
    }
    
    var vpgramReviewPromptQualifiedOpens: Int {
        get {
            self.object(forKey: VpGramReviewPromptUserDefaultsKeys.qualifiedOpens) as? Int ?? 0
        }
        set {
            self.set(newValue, forKey: VpGramReviewPromptUserDefaultsKeys.qualifiedOpens)
        }
    }
    
    var vpgramReviewPromptLastHandledOpen: Int {
        get {
            self.object(forKey: VpGramReviewPromptUserDefaultsKeys.lastHandledOpen) as? Int ?? 0
        }
        set {
            self.set(newValue, forKey: VpGramReviewPromptUserDefaultsKeys.lastHandledOpen)
        }
    }
    
    var vpgramReviewPromptLastPromptAt: TimeInterval? {
        get {
            self.object(forKey: VpGramReviewPromptUserDefaultsKeys.lastPromptAt) as? TimeInterval
        }
        set {
            self.set(newValue, forKey: VpGramReviewPromptUserDefaultsKeys.lastPromptAt)
        }
    }
    
    var vpgramReviewPromptIsFlowCompleted: Bool {
        get {
            self.object(forKey: VpGramReviewPromptUserDefaultsKeys.isFlowCompleted) as? Bool ?? false
        }
        set {
            self.set(newValue, forKey: VpGramReviewPromptUserDefaultsKeys.isFlowCompleted)
        }
    }
}
