import AppKit
import CoreImage

public struct QRCode: Sendable {
    public let modules: [[Bool]]
    public let options: QROptions

    public var moduleCount: Int { modules.count }
}

public enum QRGeneratorError: Error, CustomStringConvertible {
    case generationFailed
    case invalidInput
    case renderFailed
    case logoLoadFailed(URL)
    case verificationFailed

    public var description: String {
        switch self {
        case .generationFailed: "Failed to generate QR code"
        case .invalidInput: "Invalid input string"
        case .renderFailed: "Failed to render QR code image"
        case .logoLoadFailed(let url): "Failed to load logo from \(url.path)"
        case .verificationFailed: "QR code is not decodable. Try reducing --logo-size or simplifying --style."
        }
    }
}

public struct QRGenerator: Sendable {
    public init() {}

    public func generate(from string: String, options: QROptions = QROptions()) throws -> QRCode {
        guard let data = string.data(using: .utf8) else {
            throw QRGeneratorError.invalidInput
        }

        guard let filter = CIFilter(name: "CIQRCodeGenerator") else {
            throw QRGeneratorError.generationFailed
        }

        filter.setValue(data, forKey: "inputMessage")
        filter.setValue(options.effectiveCorrectionLevel.rawValue, forKey: "inputCorrectionLevel")

        guard let ciImage = filter.outputImage else {
            throw QRGeneratorError.generationFailed
        }

        let modules = extractModules(from: ciImage)
        return QRCode(modules: modules, options: options)
    }

    private func extractModules(from ciImage: CIImage) -> [[Bool]] {
        let extent = ciImage.extent
        let width = Int(extent.width)
        let height = Int(extent.height)

        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: extent) else {
            return []
        }

        guard let dataProvider = cgImage.dataProvider,
              let pixelData = dataProvider.data,
              let pointer = CFDataGetBytePtr(pixelData) else {
            return []
        }

        let bytesPerPixel = cgImage.bitsPerPixel / 8
        let bytesPerRow = cgImage.bytesPerRow

        var modules: [[Bool]] = []
        for y in 0..<height {
            var row: [Bool] = []
            for x in 0..<width {
                let offset = y * bytesPerRow + x * bytesPerPixel
                let r = pointer[offset]
                let isDark = r < 128
                row.append(isDark)
            }
            modules.append(row)
        }

        return modules
    }
}
