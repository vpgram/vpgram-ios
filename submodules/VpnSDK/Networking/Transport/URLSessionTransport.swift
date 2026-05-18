import Foundation

public final class URLSessionTransport: ApiClientTransport {
    private let urlSession: URLSession
    
    public init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }
    
    // MARK: - ApiClientTransport
    
    public func data(for urlRequest: URLRequest) async throws -> (URLResponse, Data) {
        return try await data(for: urlRequest, delegate: nil)
    }
    
    public func data(for urlRequest: URLRequest, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (URLResponse, Data) {
        let (data, response) = try await urlSession.data(for: urlRequest, delegate: delegate)
        return (response, data)
    }
    
    public func download(for urlRequest: URLRequest) async throws -> (URLResponse, URL) {
        return try await download(for: urlRequest, delegate: nil)
    }
    
    public func download(for urlRequest: URLRequest, delegate: (any URLSessionTaskDelegate)?) async throws -> (URLResponse, URL) {
        let (url, response) = try await urlSession.download(for: urlRequest, delegate: delegate)
        return (response, url)
    }
    
    public func uploadTask(withStreamedRequest urlRequest: URLRequest) -> UploadTaskProtocol {
        return urlSession.uploadTask(withStreamedRequest: urlRequest)
    }
}
