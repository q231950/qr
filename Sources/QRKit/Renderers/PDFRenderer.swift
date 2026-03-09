import CoreGraphics
import Foundation

public struct PDFRenderer {
    public init() {}

    public func render(_ qrCode: QRCode, to url: URL) throws {
        let modules = qrCode.modules
        let options = qrCode.options
        let quietZone = options.quietZone
        let scale = options.scale

        guard !modules.isEmpty else {
            throw QRGeneratorError.renderFailed
        }

        let moduleCount = modules.count
        let totalModules = moduleCount + quietZone * 2
        let imageSize = CGFloat(totalModules) * scale

        var mediaBox = CGRect(x: 0, y: 0, width: imageSize, height: imageSize)

        guard let context = CGContext(url as CFURL, mediaBox: &mediaBox, nil) else {
            throw QRGeneratorError.renderFailed
        }

        context.beginPage(mediaBox: &mediaBox)
        drawQRContent(into: context, qrCode: qrCode, imageSize: Int(imageSize))

        if let logoURL = options.logoURL {
            try overlayLogo(logoURL, on: context, imageSize: Int(imageSize), style: options.style)
        }

        context.endPage()
        context.closePDF()
    }
}
