import Foundation

public extension Bundle {
    var versionNumber: String {
        return self.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var buildNumber: Int {
        return Int(self.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0") ?? 0
    }
}
