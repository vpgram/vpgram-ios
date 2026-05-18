import Combine
import Foundation

public extension ApiClient {
    internal func emitEvent(_ event: Event) {
        eventsStreamContinuation?.yield(event)
    }
    
    func subscribeToEvents(handler: @escaping (ApiClient.Event) -> Void) -> Task<Void, Never> {
        return Task {
            for await event in eventsStream {
                handler(event)
            }
        }
    }
    
    func eventsPublisher() -> AnyPublisher<ApiClient.Event, Never> {
        let subject = PassthroughSubject<ApiClient.Event, Never>()
        var task: Task<Void, Never>?
        var isFinished = false
        
        return subject.handleEvents(
            receiveSubscription: { [eventsStream, subject] sss in
                task = Task {
                    for await event in eventsStream {
                        guard !Task.isCancelled else { break }
                        subject.send(event)
                    }
                    if isFinished == false {
                        isFinished = true
                        subject.send(completion: .finished)
                    }
                }
            },
            receiveCancel: {
                task?.cancel()
                task = nil
                if isFinished == false {
                    isFinished = true
                    subject.send(completion: .finished)
                }
            }
        )
        .eraseToAnyPublisher()
    }
}
