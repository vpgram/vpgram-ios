import Foundation

public extension Error {
    var isFileNotFoundNSError: Bool {
        let nsError = self as NSError
        return nsError.domain == NSCocoaErrorDomain && nsError.code == 260
    }

    var isUrlSessionTaskCancelledNSError: Bool {
        let nsError = self as NSError
        return nsError.domain == NSURLErrorDomain && nsError.code == -999
    }
}

@Sendable
public func wrappingErrors<R>(
    work: () async throws -> R,
    mapError: (any Error) -> any Error
) async throws -> R {
    do {
        return try await work()
    } catch {
        throw mapError(error)
    }
}

public extension Optional<String> {
    func ifNilOrEmpty(_ fallback: String) -> String {
        return self?.ifEmpty(fallback) ?? fallback
    }

    var isNilOrEmpty: Bool {
        self?.isEmpty ?? true
    }
}

public extension String {
    enum TruncationPosition {
        case head
        case middle
        case tail
    }

    var trimmed: String {
        self.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isTrimmedEmpty: Bool {
        trimmed.isEmpty
    }

    func ifEmpty(_ fallback: String) -> String {
        isEmpty ? fallback : self
    }

    func truncated(
        limit: Int,
        position: TruncationPosition = .tail,
        leader: String = "..."
    ) -> String {
        guard count > limit else { return self }
        switch position {
        case .head:
            return leader + suffix(limit)
        case .middle:
            let headCount = Int(ceil(Float(limit - leader.count) / 2.0))
            let tailCount = Int(floor(Float(limit - leader.count) / 2.0))
            return "\(prefix(headCount))\(leader)\(suffix(tailCount))"
        case .tail:
            return prefix(limit) + leader
        }
    }
}
