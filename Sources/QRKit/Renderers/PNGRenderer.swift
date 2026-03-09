import AppKit
import CoreImage
import Foundation

public struct PNGRenderer {
    public init() {}

    public func render(_ qrCode: QRCode, to url: URL) throws {
        let image = try renderCGImage(qrCode)

        let rep = NSBitmapImageRep(cgImage: image)
        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            throw QRGeneratorError.renderFailed
        }

        try pngData.write(to: url)
    }

    public func renderData(_ qrCode: QRCode) throws -> Data {
        let image = try renderCGImage(qrCode)

        let rep = NSBitmapImageRep(cgImage: image)
        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            throw QRGeneratorError.renderFailed
        }

        return pngData
    }
}

// MARK: - Shared Rendering

func renderCGImage(_ qrCode: QRCode) throws -> CGImage {
    let modules = qrCode.modules
    let options = qrCode.options
    let quietZone = options.quietZone
    let scale = options.scale

    guard !modules.isEmpty else {
        throw QRGeneratorError.renderFailed
    }

    let moduleCount = modules.count
    let totalModules = moduleCount + quietZone * 2
    let imageSize = Int(CGFloat(totalModules) * scale)

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(
        data: nil,
        width: imageSize,
        height: imageSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw QRGeneratorError.renderFailed
    }

    drawQRContent(into: context, qrCode: qrCode, imageSize: imageSize)

    // Overlay logo if provided
    if let logoURL = options.logoURL {
        try overlayLogo(logoURL, on: context, imageSize: imageSize, style: options.style)
    }

    guard let cgImage = context.makeImage() else {
        throw QRGeneratorError.renderFailed
    }

    // Verify decodability if requested
    if options.verify {
        try verifyDecodable(cgImage)
    }

    return cgImage
}

// MARK: - Module Rendering

/// Draws all QR modules into the given CGContext using the configured style.
/// This is the shared render path used by PNG, PDF, and pasteboard renderers.
func drawQRContent(into context: CGContext, qrCode: QRCode, imageSize: Int) {
    let modules = qrCode.modules
    let options = qrCode.options
    let style = options.style
    let quietZone = options.quietZone
    let scale = options.scale
    let moduleCount = modules.count

    // Fill background
    context.setFillColor(options.backgroundColor)
    context.fill(CGRect(x: 0, y: 0, width: imageSize, height: imageSize))

    let hasGradient = style.gradient != nil
    let hasFinderColor = style.finderColor != nil

    // Accumulate paths for all dark modules
    let dataPath = CGMutablePath()
    let finderPath = CGMutablePath()

    for row in 0..<moduleCount {
        for col in 0..<moduleCount {
            guard modules[row][col] else { continue }

            let rect = CGRect(
                x: CGFloat(col + quietZone) * scale,
                y: CGFloat(moduleCount - 1 - row + quietZone) * scale,
                width: scale,
                height: scale
            )

            let neighbors = getNeighbors(modules: modules, row: row, col: col)
            let isFinder = isFinderPatternRegion(row: row, col: col, matrixSize: moduleCount)

            let activeStyle = isFinder ? finderModuleStyle(style.finderStyle) : style.moduleStyle
            let path = modulePath(
                style: activeStyle,
                rect: rect,
                neighbors: neighbors,
                row: row,
                col: col,
                styleOptions: style
            )

            if isFinder {
                finderPath.addPath(path)
            } else {
                dataPath.addPath(path)
            }
        }
    }

    // Draw modules
    if hasGradient {
        let gradientConfig = style.gradient!

        // Build the clip path for gradient — includes finder modules unless they have a separate color
        let gradientClipPath = CGMutablePath()
        gradientClipPath.addPath(dataPath)
        if !hasFinderColor {
            gradientClipPath.addPath(finderPath)
        }

        context.saveGState()
        context.addPath(gradientClipPath)
        context.clip()
        drawGradient(gradientConfig, in: context, size: CGFloat(imageSize))
        context.restoreGState()

        // Draw finder modules with solid color if they have a separate color
        if hasFinderColor {
            context.setFillColor(style.finderColor!)
            context.addPath(finderPath)
            context.fillPath()
        }
    } else {
        // Draw data modules with foreground color
        context.setFillColor(options.foregroundColor)
        context.addPath(dataPath)
        context.fillPath()

        // Draw finder modules — use finder color if specified, otherwise foreground
        context.setFillColor(hasFinderColor ? style.finderColor! : options.foregroundColor)
        context.addPath(finderPath)
        context.fillPath()
    }
}

// MARK: - Logo Compositing

func overlayLogo(_ logoURL: URL, on context: CGContext, imageSize: Int, style: QRStyle) throws {
    guard let logoImage = NSImage(contentsOf: logoURL) else {
        throw QRGeneratorError.logoLoadFailed(logoURL)
    }

    guard let logoCGImage = logoImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        throw QRGeneratorError.logoLoadFailed(logoURL)
    }

    let qrSize = CGFloat(imageSize)
    // logoSize is a side-length fraction (0.20 = 20% of QR side)
    let logoSide = qrSize * style.logoSize
    let logoOrigin = (qrSize - logoSide) / 2
    let logoRect = CGRect(x: logoOrigin, y: logoOrigin, width: logoSide, height: logoSide)

    // Draw white halo behind logo
    if style.logoHalo {
        let haloInset = logoSide * style.logoHaloSize
        let haloRect = logoRect.insetBy(dx: -haloInset, dy: -haloInset)
        let haloCornerRadius = haloRect.width * style.logoCornerRadius

        let haloPath = CGPath(
            roundedRect: haloRect,
            cornerWidth: haloCornerRadius,
            cornerHeight: haloCornerRadius,
            transform: nil
        )

        context.saveGState()
        context.addPath(haloPath)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fillPath()
        context.restoreGState()
    }

    // Clip to rounded rect and draw logo
    let logoCornerRadius = logoSide * style.logoCornerRadius
    let clipPath = CGPath(
        roundedRect: logoRect,
        cornerWidth: logoCornerRadius,
        cornerHeight: logoCornerRadius,
        transform: nil
    )

    context.saveGState()
    context.addPath(clipPath)
    context.clip()
    context.draw(logoCGImage, in: logoRect)
    context.restoreGState()
}

// MARK: - Decodability Verification

func verifyDecodable(_ cgImage: CGImage) throws {
    let ciImage = CIImage(cgImage: cgImage)
    guard let detector = CIDetector(
        ofType: CIDetectorTypeQRCode,
        context: nil,
        options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
    ) else {
        throw QRGeneratorError.verificationFailed
    }

    let features = detector.features(in: ciImage)
    if features.isEmpty {
        throw QRGeneratorError.verificationFailed
    }
}
