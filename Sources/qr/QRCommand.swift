import ArgumentParser
import CoreGraphics
import Foundation
import QRKit

@main
struct QRCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "qr",
        abstract: "Generate QR codes from the command line.",
        version: "1.0.0"
    )

    @Argument(help: "The text or URL to encode.")
    var string: String

    @Option(name: [.short, .long], help: "Save as PNG to the given file path.")
    var output: String?

    @Option(help: "Save as SVG to the given file path.")
    var svg: String?

    @Option(help: "Pixel scale factor for image output (default: 10).")
    var scale: Double = 10

    @Option(help: "Foreground color as hex, e.g. \"#000000\".")
    var foreground: String = "#000000"

    @Option(help: "Background color as hex, e.g. \"#ffffff\".")
    var background: String = "#ffffff"

    @Option(name: .long, help: "Quiet zone in modules (default: 4).")
    var quietZone: Int = 4

    @Option(help: "Path to a logo image to overlay in the center.")
    var logo: String?

    @Option(help: "Error correction level: L, M, Q, H (default: M).")
    var correction: String = "M"

    @Flag(help: "Copy the QR code image to the clipboard.")
    var copy: Bool = false

    @Flag(help: "Suppress terminal output.")
    var noTerminal: Bool = false

    func run() throws {
        let correctionLevel = QROptions.CorrectionLevel(rawValue: correction.uppercased()) ?? .M

        let options = QROptions(
            correctionLevel: correctionLevel,
            scale: CGFloat(scale),
            foregroundColor: parseHexColor(foreground),
            backgroundColor: parseHexColor(background),
            quietZone: quietZone,
            logoURL: logo.map { URL(fileURLWithPath: $0) }
        )

        let qrCode = try QRKit.generate(from: string, options: options)

        if !noTerminal {
            print(QRKit.renderTerminal(qrCode))
        }

        if let outputPath = output {
            let url = URL(fileURLWithPath: outputPath)
            try QRKit.renderPNG(qrCode, to: url)
            printErr("Saved PNG to \(outputPath)")
        }

        if let svgPath = svg {
            let url = URL(fileURLWithPath: svgPath)
            try QRKit.renderSVG(qrCode, to: url)
            printErr("Saved SVG to \(svgPath)")
        }

        if copy {
            try QRKit.copyToPasteboard(qrCode)
            printErr("Copied to clipboard")
        }
    }

    private func printErr(_ message: String) {
        let stderr = FileHandle.standardError
        stderr.write(Data((message + "\n").utf8))
    }

    private func parseHexColor(_ hex: String) -> CGColor {
        var hexString = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hexString.hasPrefix("#") {
            hexString.removeFirst()
        }

        guard hexString.count == 6, let hexValue = UInt64(hexString, radix: 16) else {
            return CGColor(red: 0, green: 0, blue: 0, alpha: 1)
        }

        let r = CGFloat((hexValue >> 16) & 0xFF) / 255.0
        let g = CGFloat((hexValue >> 8) & 0xFF) / 255.0
        let b = CGFloat(hexValue & 0xFF) / 255.0

        return CGColor(red: r, green: g, blue: b, alpha: 1)
    }
}
