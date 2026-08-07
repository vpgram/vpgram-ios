public struct RemoteConfigKey: RawRepresentable, Equatable, Hashable, Comparable {
    public static func < (lhs: RemoteConfigKey, rhs: RemoteConfigKey) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }

    public private(set) var rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}
