import Foundation


public extension String {
    var localized: String {
        VpGramStrings.string(self)
    }
}

enum VpGramStrings {
    static func string(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), table: "vpGram", bundle: resourceBundle)
    }
}


private extension VpGramStrings {
    static var resourceBundle: Bundle {
        if let cachedBundle {
            return cachedBundle
        }
        
        let classBundle = Bundle(for: BundleMarker.self)
        if
            let bundlePath = classBundle.path(forResource: "GlobalControlPanelsContextResourcesBundle", ofType: "bundle"),
            let bundle = Bundle(path: bundlePath)
        {
            cachedBundle = bundle
            return bundle
        }
        
        if
            let bundlePath = Bundle.main.path(forResource: "GlobalControlPanelsContextResourcesBundle", ofType: "bundle"),
            let bundle = Bundle(path: bundlePath)
        {
            cachedBundle = bundle
            return bundle
        }
        
        for framework in Bundle.allFrameworks {
            if
                let bundlePath = framework.path(forResource: "GlobalControlPanelsContextResourcesBundle", ofType: "bundle"),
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
