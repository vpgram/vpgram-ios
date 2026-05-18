import Foundation

class ApiSessionTaskDelegate: NSObject, URLSessionTaskDelegate {
    private(set) var metrics: URLSessionTaskMetrics?
    
    override init() {
        super.init()
    }
    
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didFinishCollecting metrics: URLSessionTaskMetrics
    ) {
        self.metrics = metrics
    }
}
