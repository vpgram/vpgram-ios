import Foundation

enum VpnSDKConfig {
    struct Values {
        let apiBaseUrl: String
        let vpnDisplayNameInIOSSettings: String
        let tunnelBundleWGId: String
        let bundleId: String
        let groupBundleId: String
        let keychainAccessGroup: String
        let keychainServiceName: String
        let shouldDebug: Bool
    }

    private struct CodableValues: Decodable {
        let apiBaseUrl: String
        let vpnDisplayNameInIOSSettings: String
        let tunnelBundleWGId: String
        let bundleId: String
        let groupBundleId: String
        let keychainAccessGroup: String
        let keychainServiceName: String
        let shouldDebug: Bool
    }

    static let current: Values = load()

    private static func load() -> Values {
        let bundle = resolveResourceBundle()
        let candidates: [(String, String)] = [
            ("VpnSDKConfig.local", "json"),
            ("VpnSDKConfig", "json"),
        ]

        for (name, ext) in candidates {
            if let url = bundle.url(forResource: name, withExtension: ext), let loaded = parse(url: url) {
                return loaded
            }
            if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: "Config"), let loaded = parse(url: url) {
                return loaded
            }
        }

        preconditionFailure(
            "VpnSDKConfig.json not found in VpnSDKResourcesBundle. Add Config/VpnSDKConfig.local.json or Config/VpnSDKConfig.json with all required keys."
        )
    }

    private static func parse(url: URL) -> Values? {
        guard let data = try? Data(contentsOf: url) else {
            assertionFailure("Failed to load VpnSDK config file at: \(url.path)")
            return nil
        }
        guard let raw = try? JSONDecoder().decode(CodableValues.self, from: data) else {
            assertionFailure("Failed to decode VpnSDK config file at: \(url.path)")
            return nil
        }

        return Values(
            apiBaseUrl: raw.apiBaseUrl,
            vpnDisplayNameInIOSSettings: raw.vpnDisplayNameInIOSSettings,
            tunnelBundleWGId: raw.tunnelBundleWGId,
            bundleId: raw.bundleId,
            groupBundleId: raw.groupBundleId,
            keychainAccessGroup: raw.keychainAccessGroup,
            keychainServiceName: raw.keychainServiceName,
            shouldDebug: raw.shouldDebug
        )
    }

    private static func resolveResourceBundle() -> Bundle {
        let classBundle = Bundle(for: BundleMarker.self)
        if
            let bundlePath = classBundle.path(forResource: "VpnSDKResourcesBundle", ofType: "bundle"),
            let bundle = Bundle(path: bundlePath)
        {
            return bundle
        }
        if
            let bundlePath = Bundle.main.path(forResource: "VpnSDKResourcesBundle", ofType: "bundle"),
            let bundle = Bundle(path: bundlePath)
        {
            return bundle
        }
        for framework in Bundle.allFrameworks {
            if
                let bundlePath = framework.path(forResource: "VpnSDKResourcesBundle", ofType: "bundle"),
                let bundle = Bundle(path: bundlePath)
            {
                return bundle
            }
        }
        return classBundle
    }

    private final class BundleMarker {}
}
