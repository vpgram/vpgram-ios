import Foundation

struct PollingConfig: Sendable {
    let interval: TimeInterval
    let timeout: TimeInterval
    let initialDelay: TimeInterval

    init(
        interval: TimeInterval,
        timeout: TimeInterval,
        initialDelay: TimeInterval = 0
    ) {
        self.interval = interval
        self.timeout = timeout
        self.initialDelay = initialDelay
    }
}
