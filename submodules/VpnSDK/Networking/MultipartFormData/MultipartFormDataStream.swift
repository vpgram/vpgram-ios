import Foundation

open class MultipartFormDataStream: InputStream, StreamDelegate {
    private var streams = [InputStream]()

    public let boundary: String
    public let contentSize: UInt64

    override open var hasBytesAvailable: Bool {
        if let stream = streams.first {
            return stream.hasBytesAvailable
        } else {
            return false
        }
    }

    private var _delegate: StreamDelegate?
    override open var delegate: StreamDelegate? {
        get {
            return _delegate
        }
        set {
            _delegate = newValue
            streams.first?.delegate = self
        }
    }

    override open var streamStatus: Stream.Status {
        return streams.first?.streamStatus ?? .atEnd
    }

    override open var streamError: Error? {
        return streams.first?.streamError
    }

    public init(
        bodyParts: [MultipartFormData.BodyPart],
        boundary: String
    ) throws {
        var contentLength: UInt64 = 0
        for bodyPart in bodyParts {
            bodyPart.hasInitialBoundary = false
            bodyPart.hasFinalBoundary = false
        }
        bodyParts.first?.hasInitialBoundary = true
        bodyParts.last?.hasFinalBoundary = true
        for bodyPart in bodyParts {
            // Add part header stream to streams list
            var headerData = Data()
            if bodyPart.hasInitialBoundary {
                headerData.appendString("--\(boundary)\(lineBreak)")
            } else {
                headerData.appendString("\(lineBreak)--\(boundary)\(lineBreak)")
            }
            for (key, value) in bodyPart.headers {
                headerData.appendString("\(key): \(value)\(lineBreak)")
            }
            headerData.appendString(lineBreak)
            contentLength += UInt64(headerData.count)
            let headerStream = InputStream(data: headerData)
            streams.append(headerStream)

            // Add part body stream to streams list
            contentLength += bodyPart.bodyContentLength
            streams.append(bodyPart.bodyStream)

            // Add final boundary after last part
            if bodyPart.hasFinalBoundary {
                var finalData = Data()
                finalData.appendString("\(lineBreak)--\(boundary)--")
                contentLength += UInt64(finalData.count)
                let finalStream = InputStream(data: finalData)
                streams.append(finalStream)
            }
        }
        self.contentSize = contentLength
        self.boundary = boundary

        super.init(data: Data())
    }

    override open func open() {
        guard let currentStream = streams.first else {
            assertionFailure("Trying to open already read stream")
            return
        }
        currentStream.open()
    }

    override open func close() {
        // streams can be empty, it's valid if all substreams were read in `read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int)`
        streams.first?.close()
    }

    override open func schedule(in aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {
        for s in streams {
            s.schedule(in: aRunLoop, forMode: mode)
        }
    }

    override open func remove(from aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {
        for s in streams {
            s.remove(from: aRunLoop, forMode: mode)
        }
    }

    override open func property(forKey key: Stream.PropertyKey) -> Any? {
        guard let currentStream = streams.first else {
            assertionFailure("Trying to read property of already read stream")
            return nil
        }
        return currentStream.property(forKey: key)
    }

    override open func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int) -> Int {
        guard var currentStream = streams.first else {
            assertionFailure("Trying to read from already read stream")
            return -1
        }

        var bytesRead = 0
        while bytesRead == 0, streams.count > 0 {
            bytesRead = currentStream.read(buffer, maxLength: len)
            if currentStream.hasBytesAvailable == false {
                currentStream.delegate = nil
                currentStream.close()
                streams.removeFirst()
                if let nextStream = streams.first {
                    currentStream = nextStream
                    currentStream.open()
                    currentStream.delegate = self
                }
            }
        }
//        #if DEBUG // Uncomment for debug
//            LogD("read: \(bytesRead), sub streams.count: \(streams.count)")
//        #endif
        return bytesRead
    }

    open func stream(_ aStream: Stream, handle eventCode: Stream.Event) {
        switch eventCode {
        case .errorOccurred:
            _delegate?.stream?(self, handle: .errorOccurred)
        default:
            break
        }
    }
}
