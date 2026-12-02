import Foundation
import UIKit
import Vision

/// On-device AI receipt reading with Apple's Vision framework.
/// Step 1 (here): a machine-learning text recognizer reads every line of the photo.
/// Step 2 (ReceiptParser): rules pick out the store, date, total and receipt number.
/// Nothing leaves the phone: no API key, no internet, no cost.
enum ReceiptScanner {
    enum ScanError: LocalizedError {
        case unreadableImage
        case noTextFound

        var errorDescription: String? {
            switch self {
            case .unreadableImage: "This photo could not be read."
            case .noTextFound: "No text was found. Try a sharper, well-lit photo of the receipt."
            }
        }
    }

    static func scan(_ imageData: Data) async throws -> ReceiptParser.Result {
        guard let image = UIImage(data: imageData), let cgImage = image.cgImage else {
            throw ScanError.unreadableImage
        }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        let lines: [String]
        do {
            lines = try await recognizeLines(in: cgImage, orientation: orientation, level: .accurate)
        } catch {
            // Some simulators can't run the accurate model; the fast one still works.
            lines = try await recognizeLines(in: cgImage, orientation: orientation, level: .fast)
        }

        guard !lines.isEmpty else { throw ScanError.noTextFound }
        return ReceiptParser.parse(lines)
    }

    /// Runs the text recognizer off the main thread and returns the receipt's rows, top to bottom.
    private static func recognizeLines(
        in image: CGImage,
        orientation: CGImagePropertyOrientation,
        level: VNRequestTextRecognitionLevel
    ) async throws -> [String] {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = level
                request.usesLanguageCorrection = true
                if level == .accurate {
                    request.recognitionLanguages = ["en-US", "fr-FR"]   // the fast model is English-only
                }

                do {
                    try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
                    continuation.resume(returning: Self.rows(from: request.results ?? []))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Vision returns separate pieces of text ("TOTAL" on the left, "$263.28" on the right).
    /// Pieces at the same height are joined into one row, rows sorted top to bottom.
    private static func rows(from observations: [VNRecognizedTextObservation]) -> [String] {
        let pieces: [(text: String, box: CGRect)] = observations
            .compactMap { observation in
                guard let text = observation.topCandidates(1).first?.string else { return nil }
                return (text, observation.boundingBox)
            }
            .sorted { $0.box.midY > $1.box.midY }   // Vision's y axis points up

        var rows: [[(text: String, box: CGRect)]] = []
        for piece in pieces {
            if let first = rows.last?.first,
               abs(first.box.midY - piece.box.midY) < max(first.box.height, piece.box.height) * 0.5 {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }

        return rows.map { row in
            row.sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " ")
        }
    }
}

private extension CGImagePropertyOrientation {
    /// Photos keep their rotation separately; Vision needs it to read the text upright.
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
