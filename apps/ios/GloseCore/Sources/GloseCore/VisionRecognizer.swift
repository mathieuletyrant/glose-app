#if canImport(Vision)
import Foundation
import Vision

/// Apple's text recognition (Vision), on the iPhone: nothing of the capture leaves it.
public struct VisionRecognizer: TextRecognizer {
    public init() {}

    public func lines(in image: Data) async throws(GlossFailure) -> [ScreenLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        do {
            try VNImageRequestHandler(data: image).perform([request])
        } catch {
            throw .unreadableCapture
        }
        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            // Vision counts from the bottom left corner; a capture is laid out from the top.
            let box = observation.boundingBox
            return ScreenLine(text: text, box: .init(left: Double(box.minX), top: Double(1 - box.maxY), width: Double(box.width), height: Double(box.height)))
        }
    }
}
#endif
