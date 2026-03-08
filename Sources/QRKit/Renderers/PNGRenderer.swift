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

    // Fill background
    context.setFillColor(options.backgroundColor)
    context.fill(CGRect(x: 0, y: 0, width: imageSize, height: imageSize))

    // Draw modules
    context.setFillColor(options.foregroundColor)
    for y in 0..<moduleCount {
        for x in 0..<moduleCount {
            if modules[y][x] {
                let rect = CGRect(
                    x: CGFloat(x + quietZone) * scale,
                    y: CGFloat(moduleCount - 1 - y + quietZone) * scale,
                    width: scale,
                    height: scale
                )
                context.fill(rect)
            }
        }
    }

    // Overlay logo if provided
    if let logoURL = options.logoURL {
        try overlayLogo(logoURL, on: context, imageSize: imageSize)
    }

    guard let cgImage = context.makeImage() else {
        throw QRGeneratorError.renderFailed
    }

    return cgImage
}

private func overlayLogo(_ logoURL: URL, on context: CGContext, imageSize: Int) throws {
    guard let logoImage = NSImage(contentsOf: logoURL) else {
        throw QRGeneratorError.logoLoadFailed(logoURL)
    }

    guard let logoCGImage = logoImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        throw QRGeneratorError.logoLoadFailed(logoURL)
    }

    let logoSize = CGFloat(imageSize) * 0.2
    let logoOrigin = (CGFloat(imageSize) - logoSize) / 2

    // Draw white background behind logo for contrast
    let padding = logoSize * 0.1
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.fill(CGRect(
        x: logoOrigin - padding,
        y: logoOrigin - padding,
        width: logoSize + padding * 2,
        height: logoSize + padding * 2
    ))

    context.draw(logoCGImage, in: CGRect(
        x: logoOrigin,
        y: logoOrigin,
        width: logoSize,
        height: logoSize
    ))
}
