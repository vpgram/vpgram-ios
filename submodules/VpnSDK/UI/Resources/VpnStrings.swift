import UIKit

public extension String {
    var localized: String {
        VpnStrings.string(self)
    }
}

enum VpnStrings {
    static func string(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), table: "VpnSDK", bundle: resourceBundle)
    }

    static func image(named name: String) -> UIImage? {
        UIImage(named: name, in: resourceBundle, compatibleWith: nil)
    }

    static func resourceURL(named name: String, ext: String = "mp4") -> URL? {
        resourceBundle.url(forResource: name, withExtension: ext)
    }
}

private extension VpnStrings {
    static var resourceBundle: Bundle {
        if let cached = cachedBundle {
            return cached
        }

        let classBundle = Bundle(for: BundleMarker.self)
        if
            let bundlePath = classBundle.path(forResource: "VpnSDKResourcesBundle", ofType: "bundle"),
            let bundle = Bundle(path: bundlePath)
        {
            cachedBundle = bundle
            return bundle
        }

        if
            let bundlePath = Bundle.main.path(forResource: "VpnSDKResourcesBundle", ofType: "bundle"),
            let bundle = Bundle(path: bundlePath)
        {
            cachedBundle = bundle
            return bundle
        }

        for framework in Bundle.allFrameworks {
            if
                let bundlePath = framework.path(forResource: "VpnSDKResourcesBundle", ofType: "bundle"),
                let bundle = Bundle(path: bundlePath)
            {
                cachedBundle = bundle
                return bundle
            }
        }

        cachedBundle = classBundle
        return classBundle
    }

    private final class BundleMarker {}

    static var cachedBundle: Bundle?
}
