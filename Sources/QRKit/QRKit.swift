import Foundation

public enum QRKit {
    private static let generator = QRGenerator()

    public static func generate(from string: String, options: QROptions = QROptions()) throws -> QRCode {
        try generator.generate(from: string, options: options)
    }

    public static func renderTerminal(_ qrCode: QRCode) -> String {
        TerminalRenderer().render(qrCode)
    }

    public static func renderPNG(_ qrCode: QRCode, to url: URL) throws {
        try PNGRenderer().render(qrCode, to: url)
    }

    public static func renderPNGData(_ qrCode: QRCode) throws -> Data {
        try PNGRenderer().renderData(qrCode)
    }

    public static func renderSVG(_ qrCode: QRCode, to url: URL) throws {
        try SVGRenderer().render(qrCode, to: url)
    }

    public static func renderSVGString(_ qrCode: QRCode) -> String {
        SVGRenderer().renderString(qrCode)
    }

    public static func renderPDF(_ qrCode: QRCode, to url: URL) throws {
        try PDFRenderer().render(qrCode, to: url)
    }

    public static func copyToPasteboard(_ qrCode: QRCode) throws {
        try PasteboardRenderer().render(qrCode)
    }
}
