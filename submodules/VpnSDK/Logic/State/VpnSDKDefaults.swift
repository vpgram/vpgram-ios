import Foundation

public enum VpnSDKDefaults {
    private enum Keys {
        static let isTunnelConfigurationEstablished = "vpn.isTunnelConfigurationEstablished"
        static let isVpGramOnboardingHasShown = "vpn.isVpGramOnboardingHasShown"
    }

    public static var isTunnelConfigurationEstablished: Bool {
        get {
            UserDefaults.standard.bool(forKey: Keys.isTunnelConfigurationEstablished)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Keys.isTunnelConfigurationEstablished)
        }
    }

    public static var isVpGramOnboardingHasShown: Bool {
        get {
            UserDefaults.standard.bool(forKey: Keys.isVpGramOnboardingHasShown)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Keys.isVpGramOnboardingHasShown)
        }
    }
}
