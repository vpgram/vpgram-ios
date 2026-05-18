import Foundation

public protocol ApiClientTransport: Sendable {
    func data(for urlRequest: URLRequest) async throws -> (URLResponse, Data)
    func data(for urlRequest: URLRequest, delegate: (any URLSessionTaskDelegate)?) async throws -> (URLResponse, Data)
    func download(for urlRequest: URLRequest) async throws -> (URLResponse, URL)
    func download(for urlRequest: URLRequest, delegate: (any URLSessionTaskDelegate)?) async throws -> (URLResponse, URL)
    func uploadTask(withStreamedRequest: URLRequest) -> UploadTaskProtocol
}
