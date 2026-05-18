import Foundation

public class UploadStreamedTask: NSObject, URLSessionDataDelegate {
    public private(set) var urlSessionUploadTask: UploadTaskProtocol?
    public private(set) var inputStream: InputStream?
    public var completionHandler: ((Data?, URLResponse?, (any Error)?) -> Void)?
    private var receivedData: Data?
    private var receivedResponse: URLResponse?
    public var progressHandler: ((Double) -> Void)?
    public private(set) var metrics: URLSessionTaskMetrics?

    public init(
        urlSessionUploadTask: UploadTaskProtocol,
        inputStream: InputStream,
        progressHandler: ((Double) -> Void)? = nil,
        completionHandler: ((Data?, URLResponse?, (any Error)?) -> Void)? = nil
    ) {
        self.urlSessionUploadTask = urlSessionUploadTask
        self.inputStream = inputStream
        self.completionHandler = completionHandler
        self.progressHandler = progressHandler
        super.init()
        urlSessionUploadTask.delegate = self
    }

    public func cancel() {
        urlSessionUploadTask?.cancel()
        if (inputStream?.streamStatus ?? .closed) != .closed {
            inputStream?.close()
        }
    }

    public func resume() {
        urlSessionUploadTask?.resume()
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, needNewBodyStream completionHandler: @escaping (InputStream?) -> Void) {
        if let inputStream {
            completionHandler(inputStream)
        }
    }

    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        if receivedData == nil {
            receivedData = Data()
        }
        receivedData?.append(data)
    }

    public func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        receivedResponse = response
        // Tell Delegate to continue with this task as regular data task
        completionHandler(.allow)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        urlSessionUploadTask = nil
        completionHandler?(receivedData, receivedResponse, error)
        completionHandler = nil
        progressHandler = nil
        inputStream = nil
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
//        #if DEBUG // Uncomment for debug
//            print("sent: \(bytesSent), total sent: \(totalBytesSent), total expected: \(totalBytesExpectedToSend)")
//            print("progress: \(Double(totalBytesSent) / Double(totalBytesExpectedToSend))")
//        #endif
        progressHandler?(Double(totalBytesSent) / Double(totalBytesExpectedToSend))
    }
    
    public func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didFinishCollecting metrics: URLSessionTaskMetrics
    ) {
        self.metrics = metrics
    }
}
