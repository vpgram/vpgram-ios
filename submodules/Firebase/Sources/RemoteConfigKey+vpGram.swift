extension RemoteConfigKey {
    static let tgChannelURL = RemoteConfigKey("tg_channel_url")
    static let tgChannelId = RemoteConfigKey("tg_channel_id")
    static let reviewPromptCooldownDays = RemoteConfigKey("review_prompt_cooldown_days")
}

extension RemoteConfigProtocol {
    public func tgChannelURL() -> String? {
        getString(for: .tgChannelURL)
    }

    public func tgChannelId() -> Int? {
        getInt(for: .tgChannelId)
    }
    
    public func reviewPromptCooldownDays() -> Int {
        getInt(for: .reviewPromptCooldownDays)
    }
}
