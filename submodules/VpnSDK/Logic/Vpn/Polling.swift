import Foundation

actor Polling<T: Sendable> {
    init(config: PollingConfig) {
        self.config = config
    }

    func poll(
        action: @Sendable @escaping () async throws -> T,
        isComplete: @escaping (T) async throws -> Bool
    ) async throws -> T {
        guard !isPolling else {
            throw PollingError.pollInProgress
        }

        isPolling = true
        defer { isPolling = false }

        let startDate = Date()

        if config.initialDelay > 0 {
            try await Task.sleep(nanoseconds: delayNanoseconds)
            try Task.checkCancellation()
        }

        while true {
            let elapsedTime = Date().timeIntervalSince(startDate)
            if elapsedTime >= config.timeout {
                throw PollingError.timeout
            }

            let response = try await action()
            try Task.checkCancellation()

            if try await isComplete(response) {
                return response
            }

            try await Task.sleep(nanoseconds: delayNanoseconds)
            try Task.checkCancellation()
        }
    }

    private var delayNanoseconds: UInt64 {
        UInt64(max(0, config.initialDelay) * 1_000_000_000)
    }

    private let config: PollingConfig
    private var isPolling = false
}

enum PollingError: LocalizedError {
    case pollInProgress
    case timeout
}
