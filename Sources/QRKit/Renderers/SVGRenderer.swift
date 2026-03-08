import CoreGraphics
import Foundation

public struct SVGRenderer {
    public init() {}

    public func render(_ qrCode: QRCode, to url: URL) throws {
        let svg = renderString(qrCode)
        try svg.write(to: url, atomically: true, encoding: .utf8)
    }

    public func renderString(_ qrCode: QRCode) -> String {
        let modules = qrCode.modules
        let options = qrCode.options
        let quietZone = options.quietZone
        let scale = options.scale

        guard !modules.isEmpty else { return "" }

        let moduleCount = modules.count
        let totalModules = moduleCount + quietZone * 2
        let imageSize = CGFloat(totalModules) * scale

        let bgHex = hexColor(from: options.backgroundColor)
        let fgHex = hexColor(from: options.foregroundColor)

        var svg = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \(Int(imageSize)) \(Int(imageSize))" width="\(Int(imageSize))" height="\(Int(imageSize))">
        <rect width="100%" height="100%" fill="\(bgHex)"/>
        """

        for y in 0..<moduleCount {
            for x in 0..<moduleCount {
                if modules[y][x] {
                    let px = CGFloat(x + quietZone) * scale
                    let py = CGFloat(y + quietZone) * scale
                    svg += "\n<rect x=\"\(Int(px))\" y=\"\(Int(py))\" width=\"\(Int(scale))\" height=\"\(Int(scale))\" fill=\"\(fgHex)\"/>"
                }
            }
        }

        svg += "\n</svg>\n"
        return svg
    }

    private func hexColor(from cgColor: CGColor) -> String {
        guard let components = cgColor.components, components.count >= 3 else {
            return "#000000"
        }

        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)

        return String(format: "#%02x%02x%02x", r, g, b)
    }
}
