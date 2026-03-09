import ArgumentParser
import CoreGraphics
import Foundation
import QRKit

@main
struct QRCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "qr",
        abstract: "Generate QR codes from the command line.",
        version: "2.0.0"
    )

    // MARK: - Core Options

    @Argument(help: "The text or URL to encode.")
    var string: String

    @Option(name: [.short, .long], help: "Save as PNG to the given file path.")
    var output: String?

    @Option(help: "Save as SVG to the given file path.")
    var svg: String?

    @Option(help: "Save as PDF to the given file path.")
    var pdf: String?

    @Option(help: "Pixel scale factor for image output (default: 10).")
    var scale: Double = 10

    @Option(help: "Foreground color as hex, e.g. \"#000000\".")
    var foreground: String = "#000000"

    @Option(help: "Background color as hex, e.g. \"#ffffff\".")
    var background: String = "#ffffff"

    @Option(name: .long, help: "Quiet zone in modules (minimum/default: 4).")
    var quietZone: Int = 4

    @Option(help: "Error correction level: L, M, Q, H (default: M).")
    var correction: String = "M"

    @Flag(help: "Copy the QR code image to the clipboard.")
    var copy: Bool = false

    @Flag(help: "Suppress terminal output.")
    var noTerminal: Bool = false

    // MARK: - Style Options

    @Option(help: "Module style: square, circle, rounded, inset, diamond, connected, jittered.")
    var style: String?

    @Option(help: "Finder pattern style: square, rounded.")
    var finderStyle: String?

    @Option(help: "Corner radius fraction for rounded style (0.0–0.5, default: 0.3).")
    var cornerRadius: Double?

    @Option(name: .long, help: "Inset in points for inset style (default: 1.5).")
    var insetAmount: Double?

    @Option(help: "Jitter magnitude for jittered style (0.0–0.5, default: 0.15).")
    var jitter: Double?

    // MARK: - Gradient Options

    @Option(help: "Gradient start color as hex.")
    var gradientFrom: String?

    @Option(help: "Gradient end color as hex.")
    var gradientTo: String?

    @Option(help: "Gradient angle in degrees (default: 135).")
    var gradientAngle: Double?

    @Option(help: "Gradient type: linear, radial (default: linear).")
    var gradientType: String?

    // MARK: - Finder Color

    @Option(help: "Finder pattern color as hex (defaults to foreground).")
    var finderColor: String?

    // MARK: - Logo Options

    @Option(help: "Path to a logo image to overlay in the center.")
    var logo: String?

    @Option(help: "Logo size as fraction of QR side (0.05–0.35, default: 0.20).")
    var logoSize: Double?

    @Option(help: "Logo corner radius fraction (0.0–0.5, default: 0.18).")
    var logoCornerRadius: Double?

    @Flag(inversion: .prefixedNo, help: "Draw white halo around logo (default: true).")
    var logoHalo: Bool = true

    @Option(help: "Logo halo size as fraction of logo size (default: 0.08).")
    var logoHaloSize: Double?

    // MARK: - Preset

    @Option(help: "Style preset: default, soft, dots, flow, gradient, mono.")
    var preset: String?

    // MARK: - Verification

    @Flag(help: "Verify QR code is decodable after rendering.")
    var verify: Bool = false

    // MARK: - Run

    func run() throws {
        let correctionLevel = QROptions.CorrectionLevel(rawValue: correction.uppercased()) ?? .M

        // Build QRStyle
        var qrStyle = QRStyle()

        // Apply preset first (individual flags override)
        if let presetName = preset {
            guard let p = QRPreset(rawValue: presetName) else {
                throw ValidationError("Unknown preset '\(presetName)'. Available: \(QRPreset.allCases.map(\.rawValue).joined(separator: ", "))")
            }
            p.apply(to: &qrStyle)
        }

        // Override with individual style flags
        if let styleName = style {
            guard let s = ModuleStyle(rawValue: styleName) else {
                throw ValidationError("Unknown style '\(styleName)'. Available: \(ModuleStyle.allCases.map(\.rawValue).joined(separator: ", "))")
            }
            qrStyle.moduleStyle = s
        }

        if let finderStyleName = finderStyle {
            guard let fs = FinderStyle(rawValue: finderStyleName) else {
                throw ValidationError("Unknown finder style '\(finderStyleName)'. Available: \(FinderStyle.allCases.map(\.rawValue).joined(separator: ", "))")
            }
            qrStyle.finderStyle = fs
        }

        if let cr = cornerRadius {
            qrStyle.cornerRadius = CGFloat(cr)
        }

        if let ia = insetAmount {
            qrStyle.inset = CGFloat(ia)
        }

        if let j = jitter {
            qrStyle.jitter = CGFloat(j)
        }

        // Gradient
        if let from = gradientFrom, let to = gradientTo {
            var config = GradientConfig(
                color1: parseHexColor(from),
                color2: parseHexColor(to)
            )
            if let angle = gradientAngle {
                config.angle = CGFloat(angle)
            }
            if let typeName = gradientType, let t = GradientType(rawValue: typeName) {
                config.type = t
            }
            qrStyle.gradient = config
        }

        // Finder color
        if let fc = finderColor {
            qrStyle.finderColor = parseHexColor(fc)
        }

        // Logo style options
        if let ls = logoSize {
            qrStyle.logoSize = CGFloat(ls)
        }
        if let lcr = logoCornerRadius {
            qrStyle.logoCornerRadius = CGFloat(lcr)
        }
        qrStyle.logoHalo = logoHalo
        if let lhs = logoHaloSize {
            qrStyle.logoHaloSize = CGFloat(lhs)
        }

        // Content hash for deterministic jitter
        qrStyle.contentHash = stableHash(string)

        let options = QROptions(
            correctionLevel: correctionLevel,
            scale: CGFloat(scale),
            foregroundColor: parseHexColor(foreground),
            backgroundColor: parseHexColor(background),
            quietZone: quietZone,
            logoURL: logo.map { URL(fileURLWithPath: $0) },
            style: qrStyle,
            verify: verify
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

        if let pdfPath = pdf {
            let url = URL(fileURLWithPath: pdfPath)
            try QRKit.renderPDF(qrCode, to: url)
            printErr("Saved PDF to \(pdfPath)")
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
