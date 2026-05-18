import Foundation

public final class MultipartFormData: @unchecked Sendable {
    public let boundary: String = UUID().uuidString
    public private(set) var bodyParts: [BodyPart] = []
    private let streamBufferSize: Int
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        //
        // The optimal read/write buffer size in bytes for input and output streams is 1024 (1KB). For more
        // information, please refer to the following article:
        //   - https://developer.apple.com/library/mac/documentation/Cocoa/Conceptual/Streams/Articles/ReadingInputStreams.html
        //
        self.streamBufferSize = 1024
        self.fileManager = fileManager
    }

    public func addTextPart(name: String, value: String) throws {
        let headers: [String: String] = [
            "Content-Disposition": "form-data; name=\"\(name)\"",
            "Content-Type": "text/plain",
        ]
        guard let data = value.data(using: .utf8) else {
            throw MultipartEncodingError.multipartEncodingFailed(reason: .stringToDataEncodingFailed(string: value))
        }
        let stream = InputStream(data: data)
        let length = UInt64(data.count)
        bodyParts.append(BodyPart(headers: headers, bodyStream: stream, bodyContentLength: length))
    }

    public func addJsonPart(name: String, jsonData: Data) {
        let headers: [String: String] = [
            "Content-Disposition": "form-data; name=\"\(name)\"",
            "Content-Type": "application/json",
        ]
        let stream = InputStream(data: jsonData)
        let length = UInt64(jsonData.count)
        bodyParts.append(BodyPart(headers: headers, bodyStream: stream, bodyContentLength: length))
    }

    public func addDataPart(
        name: String,
        fileName: String,
        data: Data,
        mimeType: String
    ) {
        let headers: [String: String] = [
            "Content-Disposition": "form-data; name=\"\(name)\"; filename=\"\(fileName)\"",
            "Content-Type": mimeType,
        ]
        let stream = InputStream(data: data)
        let length = UInt64(data.count)
        bodyParts.append(BodyPart(headers: headers, bodyStream: stream, bodyContentLength: length))
    }

    public func addFilePart(
        name: String,
        fileName: String,
        fileURL: URL,
        mimeType: String
    ) throws {
        let headers: [String: String] = [
            "Content-Disposition": "form-data; name=\"\(name)\"; filename=\"\(fileName)\"",
            "Content-Type": mimeType,
        ]
        // ============================================================
        //                 Check 1 - is file URL?
        // ============================================================
        guard fileURL.isFileURL else {
            throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartURLInvalid(url: fileURL))
        }
        // ============================================================
        //              Check 2 - is file URL reachable?
        // ============================================================
        do {
            let isReachable = try fileURL.checkPromisedItemIsReachable()
            guard isReachable else {
                throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartFileNotReachable(at: fileURL))
            }
        } catch {
            if error is MultipartEncodingError {
                throw error
            } else {
                throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartFileNotReachableWithError(atURL: fileURL, error: error))
            }
        }
        // ============================================================
        //            Check 3 - is file URL a directory?
        // ============================================================
        var isDirectory: ObjCBool = false
        let path = fileURL.path
        guard fileManager.fileExists(atPath: path, isDirectory: &isDirectory), !isDirectory.boolValue else {
            throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartFileIsDirectory(at: fileURL))
        }
        // ============================================================
        //          Check 4 - can the file size be extracted?
        // ============================================================
        let bodyContentLength: UInt64
        do {
            guard let fileSize = try fileManager.attributesOfItem(atPath: path)[.size] as? NSNumber else {
                throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartFileSizeNotAvailable(at: fileURL))
            }
            bodyContentLength = fileSize.uint64Value
        } catch {
            if error is MultipartEncodingError {
                throw error
            } else {
                throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartFileSizeQueryFailedWithError(forURL: fileURL, error: error))
            }
        }
        // ============================================================
        //       Check 5 - can a stream be created from file URL?
        // ============================================================
        guard let stream = InputStream(url: fileURL) else {
            throw MultipartEncodingError.multipartEncodingFailed(reason: .bodyPartInputStreamCreationFailed(for: fileURL))
        }
        bodyParts.append(BodyPart(headers: headers, bodyStream: stream, bodyContentLength: bodyContentLength))
    }

    @discardableResult
    public func encodeData(to request: inout URLRequest) throws -> Data {
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var httpBody = Data()
        for bodyPart in bodyParts {
            bodyPart.hasInitialBoundary = false
            bodyPart.hasFinalBoundary = false
        }
        bodyParts.first?.hasInitialBoundary = true
        bodyParts.last?.hasFinalBoundary = true
        for bodyPart in bodyParts {
            var bodyPartData = Data()
            if bodyPart.hasInitialBoundary {
                bodyPartData.appendString("--\(boundary)\(lineBreak)")
            }
            for (key, value) in bodyPart.headers {
                bodyPartData.appendString("\(key): \(value)\(lineBreak)")
            }
            bodyPartData.appendString(lineBreak)
            try bodyPartData.append(encodeBodyStream(for: bodyPart))
            bodyPartData.appendString(lineBreak)
            if bodyPart.hasFinalBoundary {
                bodyPartData.appendString("--\(boundary)--")
            } else {
                bodyPartData.appendString("--\(boundary)\(lineBreak)")
            }
            httpBody.append(bodyPartData)
        }
        request.httpBody = httpBody
        return httpBody
    }

    private func encodeBodyStream(for bodyPart: BodyPart) throws -> Data {
        let inputStream = bodyPart.bodyStream
        inputStream.open()
        defer { inputStream.close() }

        var encoded = Data()

        while inputStream.hasBytesAvailable {
            var buffer = [UInt8](repeating: 0, count: streamBufferSize)
            let bytesRead = inputStream.read(&buffer, maxLength: streamBufferSize)

            if let error = inputStream.streamError {
                throw MultipartEncodingError.multipartEncodingFailed(reason: .inputStreamReadFailed(error: error))
            }

            if bytesRead > 0 {
                encoded.append(buffer, count: bytesRead)
            } else {
                break
            }
        }

        guard UInt64(encoded.count) == bodyPart.bodyContentLength else {
            let error = MultipartEncodingError.UnexpectedInputStreamLength(
                bytesExpected: bodyPart.bodyContentLength,
                bytesRead: UInt64(encoded.count)
            )
            throw MultipartEncodingError.multipartEncodingFailed(reason: .inputStreamReadFailed(error: error))
        }

        return encoded
    }

    public final class BodyPart: @unchecked Sendable {
        public let headers: [String: String]
        public let bodyStream: InputStream
        public let bodyContentLength: UInt64
        var hasInitialBoundary = false
        var hasFinalBoundary = false

        public init(
            headers: [String: String],
            bodyStream: InputStream,
            bodyContentLength: UInt64
        ) {
            self.headers = headers
            self.bodyStream = bodyStream
            self.bodyContentLength = bodyContentLength
        }
    }
}

let lineBreak = "\r\n"

extension Data {
    mutating func appendString(_ string: String) {
        if let data = string.data(using: .utf8) {
            append(data)
        }
    }
}
