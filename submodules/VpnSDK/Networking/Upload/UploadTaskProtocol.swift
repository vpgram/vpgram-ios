import Foundation

public protocol UploadTaskProtocol: AnyObject {
    var state: URLSessionTask.State { get }
    var delegate: URLSessionTaskDelegate? { get set }
    func resume()
    func cancel()
}

extension URLSessionUploadTask: UploadTaskProtocol { }

public class MockUploadTask: UploadTaskProtocol {
    public var state: URLSessionTask.State = .suspended
    public var delegate: URLSessionTaskDelegate?
    private var isCancelled = false
    
    public init(
        state: URLSessionTask.State = .suspended,
        delegate: URLSessionTaskDelegate? = nil,
        isCancelled: Bool = false
    ) {
        self.state = state
        self.delegate = delegate
        self.isCancelled = isCancelled
    }
    
    public func resume() {
        state = .running
        // Can simulate delegate calls here
    }
    
    public func cancel() {
        state = .canceling
        isCancelled = true
    }
}
