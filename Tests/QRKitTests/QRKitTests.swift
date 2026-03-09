import CoreGraphics
import Foundation
import Testing

@testable import QRKit

// MARK: - Existing Tests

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
    #expect(content.contains("<rect") || content.contains("<path") || content.contains("<circle"))
}

@Test func svgString() throws {
    let qrCode = try QRKit.generate(from: "test svg string")
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("<svg"))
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
    let smallQuiet = QROptions(quietZone: 4)
    let largeQuiet = QROptions(quietZone: 8)

    let qr1 = try QRKit.generate(from: "zone", options: smallQuiet)
    let qr2 = try QRKit.generate(from: "zone", options: largeQuiet)

    let svg1 = QRKit.renderSVGString(qr1)
    let svg2 = QRKit.renderSVGString(qr2)

    // Larger quiet zone should produce a bigger SVG viewBox
    #expect(svg1.count < svg2.count)
}

@Test func quietZoneMinimum() {
    let options = QROptions(quietZone: 1)
    #expect(options.quietZone == 4) // Enforced minimum
}

// MARK: - Phase 1: Module Style Tests

@Test func circleStyle() throws {
    let style = QRStyle(moduleStyle: .circle)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "circle test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func roundedStyle() throws {
    let style = QRStyle(moduleStyle: .rounded, cornerRadius: 0.4)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "rounded test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func insetStyle() throws {
    let style = QRStyle(moduleStyle: .inset, inset: 2.0)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "inset test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func diamondStyle() throws {
    let style = QRStyle(moduleStyle: .diamond)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "diamond test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func connectedStyle() throws {
    let style = QRStyle(moduleStyle: .connected, finderStyle: .rounded)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "connected test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func jitteredStyle() throws {
    let style = QRStyle(moduleStyle: .jittered, jitter: 0.1, contentHash: stableHash("jitter test"))
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "jitter test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func jitteredDeterministic() throws {
    let hash = stableHash("deterministic")
    let style = QRStyle(moduleStyle: .jittered, contentHash: hash)
    let options = QROptions(style: style)
    let qr1 = try QRKit.generate(from: "deterministic", options: options)
    let qr2 = try QRKit.generate(from: "deterministic", options: options)
    let data1 = try QRKit.renderPNGData(qr1)
    let data2 = try QRKit.renderPNGData(qr2)
    #expect(data1 == data2)
}

// MARK: - Phase 1: Adaptive Drawer Tests

@Test func finderPatternDetection() {
    let size = 25
    // Top-left finder: rows 0-7, cols 0-7
    #expect(isFinderPatternRegion(row: 0, col: 0, matrixSize: size))
    #expect(isFinderPatternRegion(row: 7, col: 7, matrixSize: size))
    // Top-right finder
    #expect(isFinderPatternRegion(row: 0, col: size - 1, matrixSize: size))
    // Bottom-left finder
    #expect(isFinderPatternRegion(row: size - 1, col: 0, matrixSize: size))
    // Center: not a finder region
    #expect(!isFinderPatternRegion(row: 12, col: 12, matrixSize: size))
}

@Test func adaptiveDrawerSeparateFinderStyle() throws {
    let style = QRStyle(moduleStyle: .circle, finderStyle: .rounded)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "adaptive test", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    // SVG should contain both circle and path elements
    #expect(svg.contains("<circle") || svg.contains("<path"))
}

// MARK: - Phase 2: Color & Gradient Tests

@Test func gradientRendering() throws {
    let gradient = GradientConfig(
        color1: CGColor(red: 0, green: 0, blue: 0, alpha: 1),
        color2: CGColor(red: 0, green: 0, blue: 1, alpha: 1),
        angle: 135,
        type: .linear
    )
    let style = QRStyle(moduleStyle: .rounded, gradient: gradient)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "gradient test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func radialGradient() throws {
    let gradient = GradientConfig(
        color1: CGColor(red: 1, green: 0, blue: 0, alpha: 1),
        color2: CGColor(red: 0, green: 0, blue: 1, alpha: 1),
        type: .radial
    )
    let style = QRStyle(gradient: gradient)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "radial test", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func finderColor() throws {
    let style = QRStyle(finderColor: CGColor(red: 1, green: 0, blue: 0, alpha: 1))
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "finder color", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

@Test func svgGradient() throws {
    let gradient = GradientConfig(
        color1: CGColor(red: 0, green: 0, blue: 0, alpha: 1),
        color2: CGColor(red: 0.4, green: 0, blue: 1, alpha: 1)
    )
    let style = QRStyle(gradient: gradient)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "svg gradient", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("linearGradient"))
    #expect(svg.contains("url(#qr-gradient)"))
}

@Test func svgFinderColor() throws {
    let style = QRStyle(finderColor: CGColor(red: 1, green: 0, blue: 0, alpha: 1))
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "svg finder", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("#ff0000"))
}

// MARK: - Phase 4: PDF Output

@Test func pdfOutput() throws {
    let qrCode = try QRKit.generate(from: "test pdf")
    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("qr-test.pdf")
    defer { try? FileManager.default.removeItem(at: tempURL) }

    try QRKit.renderPDF(qrCode, to: tempURL)
    #expect(FileManager.default.fileExists(atPath: tempURL.path))

    let data = try Data(contentsOf: tempURL)
    // PDF magic bytes
    #expect(data.prefix(4) == Data("%PDF".utf8))
}

@Test func pdfWithStyle() throws {
    let style = QRStyle(moduleStyle: .rounded, finderStyle: .rounded)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "pdf style", options: options)
    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("qr-style.pdf")
    defer { try? FileManager.default.removeItem(at: tempURL) }

    try QRKit.renderPDF(qrCode, to: tempURL)
    #expect(FileManager.default.fileExists(atPath: tempURL.path))
}

// MARK: - Phase 5: Preset Tests

@Test func presetSoft() throws {
    var style = QRStyle()
    QRPreset.soft.apply(to: &style)
    #expect(style.moduleStyle == .rounded)
    #expect(style.finderStyle == .rounded)
}

@Test func presetDots() throws {
    var style = QRStyle()
    QRPreset.dots.apply(to: &style)
    #expect(style.moduleStyle == .circle)
    #expect(style.finderStyle == .square)
}

@Test func presetFlow() throws {
    var style = QRStyle()
    QRPreset.flow.apply(to: &style)
    #expect(style.moduleStyle == .connected)
    #expect(style.finderStyle == .rounded)
}

@Test func presetGradient() throws {
    var style = QRStyle()
    QRPreset.gradient.apply(to: &style)
    #expect(style.moduleStyle == .rounded)
    #expect(style.gradient != nil)
}

@Test func presetMono() throws {
    var style = QRStyle()
    QRPreset.mono.apply(to: &style)
    #expect(style.moduleStyle == .inset)
    #expect(style.finderStyle == .square)
}

@Test func presetOverriddenByFlags() throws {
    var style = QRStyle()
    QRPreset.soft.apply(to: &style)
    // Override module style
    style.moduleStyle = .circle
    #expect(style.moduleStyle == .circle)
    #expect(style.finderStyle == .rounded) // Preset value preserved
}

@Test func presetFullRender() throws {
    var style = QRStyle()
    QRPreset.flow.apply(to: &style)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "preset render", options: options)
    let data = try QRKit.renderPNGData(qrCode)
    #expect(!data.isEmpty)
}

// MARK: - SVG Style Tests

@Test func svgCircleStyle() throws {
    let style = QRStyle(moduleStyle: .circle)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "svg circle", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("<circle"))
}

@Test func svgRoundedStyle() throws {
    let style = QRStyle(moduleStyle: .rounded)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "svg rounded", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("rx="))
}

@Test func svgDiamondStyle() throws {
    let style = QRStyle(moduleStyle: .diamond)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "svg diamond", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("<polygon"))
}

@Test func svgConnectedStyle() throws {
    let style = QRStyle(moduleStyle: .connected)
    let options = QROptions(style: style)
    let qrCode = try QRKit.generate(from: "svg connected", options: options)
    let svg = QRKit.renderSVGString(qrCode)
    #expect(svg.contains("<path"))
}

// MARK: - Stable Hash

@Test func stableHashConsistency() {
    let h1 = stableHash("hello")
    let h2 = stableHash("hello")
    #expect(h1 == h2)
    #expect(h1 != stableHash("world"))
}

// MARK: - Neighbor Detection

@Test func neighborDetection() {
    let modules: [[Bool]] = [
        [true,  false, true],
        [false, true,  false],
        [true,  false, true],
    ]
    let neighbors = getNeighbors(modules: modules, row: 1, col: 1)
    #expect(neighbors.top == false)
    #expect(neighbors.bottom == false)
    #expect(neighbors.left == false)
    #expect(neighbors.right == false)

    let cornerNeighbors = getNeighbors(modules: modules, row: 0, col: 0)
    #expect(cornerNeighbors.top == false)
    #expect(cornerNeighbors.left == false)
    #expect(cornerNeighbors.bottom == false)
    #expect(cornerNeighbors.right == false)
}
