import Foundation

public struct Connection: Sendable, Equatable, Hashable, Codable {
    public let countryCode: String
    public let title: String
    public let titleLocalized: String?
    public let configurationUrl: URL?
    public let vpnType: VPNType
    public let isApiBasicAuthEnabled: Bool
    public let relativePath: String?
    public let anonymousRelativePath: String?
    public let keyType: String?

    public init(
        countryCode: String,
        title: String,
        titleLocalized: String? = nil,
        configurationUrl: URL?,
        vpnType: VPNType,
        isApiBasicAuthEnabled: Bool,
        relativePath: String?,
        anonymousRelativePath: String?,
        keyType: String?
    ) {
        self.countryCode = countryCode
        self.title = title
        self.titleLocalized = titleLocalized
        self.configurationUrl = configurationUrl
        self.vpnType = vpnType
        self.isApiBasicAuthEnabled = isApiBasicAuthEnabled
        self.relativePath = relativePath
        self.anonymousRelativePath = anonymousRelativePath
        self.keyType = keyType
    }

    public init?(from dictionary: [String: Any]) {
        guard
            let countryCode = dictionary["country_code"] as? String,
            let title = dictionary["title"] as? String,
            let vpnTypeString = dictionary["vpn_type"] as? String,
            let isApiBasicAuthEnabled = dictionary["is_api_basic_auth_enabled"] as? Bool else
        { return nil }

        self.countryCode = countryCode
        self.title = title
        // Parse title_localized: {"ru": "...", "en": "..."}
        if let titleLocalizedDict = dictionary["title_localized"] as? [String: String] {
            let languageCode = Locale.current.languageCode ?? "en"
            self.titleLocalized = titleLocalizedDict[languageCode] ?? titleLocalizedDict["en"]
        } else {
            self.titleLocalized = nil
        }
        if
            let configurationUrlString = dictionary["configuration_url"] as? String,
            let configurationUrl = URL(string: configurationUrlString)
        {
            self.configurationUrl = configurationUrl
        } else {
            self.configurationUrl = nil
        }
        self.vpnType = VPNType.fromString(vpnTypeString)
        self.isApiBasicAuthEnabled = isApiBasicAuthEnabled
        self.relativePath = dictionary["relative_path"] as? String
        self.anonymousRelativePath = dictionary["anonymous_relative_path"] as? String
        // To support backward compatibility parse both keys
        let typeKey = dictionary["type_key"] as? String
        let keyType = dictionary["key_type"] as? String
        self.keyType = typeKey ?? keyType

        if self.relativePath == nil && self.configurationUrl == nil {
            assertionFailure("Connection should have at least one of relative_path or configuration_url")
        }
    }
}

