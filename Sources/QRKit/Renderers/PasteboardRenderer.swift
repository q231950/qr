import AppKit

public struct PasteboardRenderer {
    public init() {}

    public func render(_ qrCode: QRCode) throws {
        let cgImage = try renderCGImage(qrCode)
        let size = NSSize(width: cgImage.width, height: cgImage.height)
        let nsImage = NSImage(cgImage: cgImage, size: size)

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([nsImage])
    }
}
