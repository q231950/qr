import CoreGraphics
import Foundation
import Testing

@testable import QRKit

@Test func basicGeneration() throws {
    let qrCode = try QRKit.generate(from: "https://example.com")
    #expect(qrCode.moduleCount > 0)
    #expect(qrCode.modules.count == qrCode.modules[0].count) // Square
}

@Test func correctionLevelUpgradeWithLogo() throws {
    let options = QROptions(
        correctionLevel: .L,
        logoURL: URL(fileURLWithPath: "/tmp/fake-logo.png")
    )
    #expect(options.effectiveCorrectionLevel == .H)
}

@Test func correctionLevelPreservedWithoutLogo() {
    let options = QROptions(correctionLevel: .Q)
    #expect(options.effectiveCorrectionLevel == .Q)
}

@Test func terminalOutput() throws {
    let qrCode = try QRKit.generate(from: "hello")
    let output = QRKit.renderTerminal(qrCode)
    #expect(!output.isEmpty)
    #expect(output.contains("█") || output.contains("▄") || output.contains("▀"))
}

@Test func pngOutput() throws {
    let qrCode = try QRKit.generate(from: "test png")
    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("qr-test.png")
    defer { try? FileManager.default.removeItem(at: tempURL) }

    try QRKit.renderPNG(qrCode, to: tempURL)
    #expect(FileManager.default.fileExists(atPath: tempURL.path))

    let data = try Data(contentsOf: tempURL)
    // PNG magic bytes
    #expect(data.prefix(4) == Data([0x89, 0x50, 0x4E, 0x47]))
}

@Test func pngData() throws {
    let qrCode = try QRKit.generate(from: "test png data")
    let data = try QRKit.renderPNGData(qrCode)
    #expect(data.prefix(4) == Data([0x89, 0x50, 0x4E, 0x47]))
}

@Test func svgOutput() throws {
    let qrCode = try QRKit.generate(from: "test svg")
    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("qr-test.svg")
    defer { try? FileManager.default.removeItem(at: tempURL) }

    try QRKit.renderSVG(qrCode, to: tempURL)
    #expect(FileManager.default.fileExists(atPath: tempURL.path))

    let content = try String(contentsOf: tempURL, encoding: .utf8)
    #expect(content.contains("<svg"))
    #expect(content.contains("<rect"))
}

@Test func svgString() throws {
    let qrCode = try QRKit.generate(from: "test svg string")
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("<svg"))
    #expect(svg.contains("<rect"))
}

@Test func customColors() throws {
    let options = QROptions(
        foregroundColor: CGColor(red: 1, green: 0, blue: 0, alpha: 1),
        backgroundColor: CGColor(red: 0, green: 0, blue: 1, alpha: 1)
    )
    let qrCode = try QRKit.generate(from: "colors", options: options)
    #expect(qrCode.moduleCount > 0)
}

@Test func customScale() throws {
    let options = QROptions(scale: 20)
    let qrCode = try QRKit.generate(from: "scale", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func quietZone() throws {
    let smallQuiet = QROptions(quietZone: 1)
    let largeQuiet = QROptions(quietZone: 8)

    let qr1 = try QRKit.generate(from: "zone", options: smallQuiet)
    let qr2 = try QRKit.generate(from: "zone", options: largeQuiet)

    let svg1 = QRKit.renderSVGString(qr1)
    let svg2 = QRKit.renderSVGString(qr2)

    // Larger quiet zone should produce a bigger SVG viewBox
    #expect(svg1.count < svg2.count)
}
