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
        let style = options.style
        let quietZone = options.quietZone
        let scale = options.scale

        guard !modules.isEmpty else { return "" }

        let moduleCount = modules.count
        let totalModules = moduleCount + quietZone * 2
        let imageSize = CGFloat(totalModules) * scale

        let bgHex = hexColor(from: options.backgroundColor)
        let fgHex = hexColor(from: options.foregroundColor)

        let hasGradient = style.gradient != nil
        let hasFinderColor = style.finderColor != nil

        var svg = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \(Int(imageSize)) \(Int(imageSize))" width="\(Int(imageSize))" height="\(Int(imageSize))">
        """

        // Gradient definition
        if hasGradient {
            svg += "\n" + gradientDef(style.gradient!, imageSize: imageSize)
        }

        svg += "\n<rect width=\"100%\" height=\"100%\" fill=\"\(bgHex)\"/>"

        // Collect data and finder module elements separately
        var dataElements: [String] = []
        var finderElements: [String] = []

        for row in 0..<moduleCount {
            for col in 0..<moduleCount {
                guard modules[row][col] else { continue }

                let px = CGFloat(col + quietZone) * scale
                let py = CGFloat(row + quietZone) * scale  // SVG Y increases downward, no flip
                let rect = SVGRect(x: px, y: py, width: scale, height: scale)

                let neighbors = getNeighbors(modules: modules, row: row, col: col)
                let isFinder = isFinderPatternRegion(row: row, col: col, matrixSize: moduleCount)

                let activeStyle = isFinder ? finderModuleStyle(style.finderStyle) : style.moduleStyle
                let element = svgModuleElement(style: activeStyle, rect: rect, neighbors: neighbors,
                                               row: row, col: col, styleOptions: style)

                if isFinder {
                    finderElements.append(element)
                } else {
                    dataElements.append(element)
                }
            }
        }

        // Render elements with appropriate fills
        if hasGradient {
            let gradientFill = "url(#qr-gradient)"
            let dataFill = gradientFill
            let finderFill = hasFinderColor ? hexColor(from: style.finderColor!) : gradientFill

            svg += "\n<g fill=\"\(dataFill)\">"
            for el in dataElements { svg += "\n\(el)" }
            svg += "\n</g>"

            if !finderElements.isEmpty {
                svg += "\n<g fill=\"\(finderFill)\">"
                for el in finderElements { svg += "\n\(el)" }
                svg += "\n</g>"
            }
        } else {
            let finderFill = hasFinderColor ? hexColor(from: style.finderColor!) : fgHex

            if hasFinderColor {
                // Separate groups for different colors
                svg += "\n<g fill=\"\(fgHex)\">"
                for el in dataElements { svg += "\n\(el)" }
                svg += "\n</g>"

                svg += "\n<g fill=\"\(finderFill)\">"
                for el in finderElements { svg += "\n\(el)" }
                svg += "\n</g>"
            } else {
                // Single group for all modules
                svg += "\n<g fill=\"\(fgHex)\">"
                for el in dataElements { svg += "\n\(el)" }
                for el in finderElements { svg += "\n\(el)" }
                svg += "\n</g>"
            }
        }

        svg += "\n</svg>\n"
        return svg
    }
}

// MARK: - SVG Helpers

private struct SVGRect {
    var x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat
    var minX: CGFloat { x }
    var minY: CGFloat { y }
    var maxX: CGFloat { x + width }
    var maxY: CGFloat { y + height }
    var midX: CGFloat { x + width / 2 }
    var midY: CGFloat { y + height / 2 }
}

private func svgModuleElement(
    style: ModuleStyle,
    rect: SVGRect,
    neighbors: ModuleNeighbors,
    row: Int,
    col: Int,
    styleOptions: QRStyle
) -> String {
    switch style {
    case .square:
        return "<rect x=\"\(fmt(rect.x))\" y=\"\(fmt(rect.y))\" width=\"\(fmt(rect.width))\" height=\"\(fmt(rect.height))\"/>"

    case .circle:
        let r = min(rect.width, rect.height) / 2
        return "<circle cx=\"\(fmt(rect.midX))\" cy=\"\(fmt(rect.midY))\" r=\"\(fmt(r))\"/>"

    case .rounded:
        let r = min(rect.width, rect.height) * styleOptions.cornerRadius
        return "<rect x=\"\(fmt(rect.x))\" y=\"\(fmt(rect.y))\" width=\"\(fmt(rect.width))\" height=\"\(fmt(rect.height))\" rx=\"\(fmt(r))\" ry=\"\(fmt(r))\"/>"

    case .inset:
        let inset = styleOptions.inset
        return "<rect x=\"\(fmt(rect.x + inset))\" y=\"\(fmt(rect.y + inset))\" width=\"\(fmt(rect.width - inset * 2))\" height=\"\(fmt(rect.height - inset * 2))\"/>"

    case .diamond:
        let cx = rect.midX, cy = rect.midY
        let hw = rect.width / 2, hh = rect.height / 2
        return "<polygon points=\"\(fmt(cx)),\(fmt(cy - hh)) \(fmt(cx + hw)),\(fmt(cy)) \(fmt(cx)),\(fmt(cy + hh)) \(fmt(cx - hw)),\(fmt(cy))\"/>"

    case .connected:
        return svgConnectedPath(rect, neighbors: neighbors)

    case .jittered:
        return svgJitteredCircle(rect, row: row, col: col, styleOptions: styleOptions)
    }
}

/// Connected style path in SVG coordinates (Y down).
/// In SVG: top = minY, bottom = maxY.
private func svgConnectedPath(_ rect: SVGRect, neighbors: ModuleNeighbors) -> String {
    let radius = min(rect.width, rect.height) * 0.45
    let minX = rect.minX, minY = rect.minY
    let maxX = rect.maxX, maxY = rect.maxY

    // SVG Y-down: top = minY side, bottom = maxY side
    let roundTL = !neighbors.top && !neighbors.left
    let roundTR = !neighbors.top && !neighbors.right
    let roundBR = !neighbors.bottom && !neighbors.right
    let roundBL = !neighbors.bottom && !neighbors.left

    var d = ""

    // Start at top-left, going clockwise
    if roundTL {
        d += "M\(fmt(minX)) \(fmt(minY + radius))"
        d += "A\(fmt(radius)) \(fmt(radius)) 0 0 1 \(fmt(minX + radius)) \(fmt(minY))"
    } else {
        d += "M\(fmt(minX)) \(fmt(minY))"
    }

    // Top edge → top-right
    if roundTR {
        d += "L\(fmt(maxX - radius)) \(fmt(minY))"
        d += "A\(fmt(radius)) \(fmt(radius)) 0 0 1 \(fmt(maxX)) \(fmt(minY + radius))"
    } else {
        d += "L\(fmt(maxX)) \(fmt(minY))"
    }

    // Right edge → bottom-right
    if roundBR {
        d += "L\(fmt(maxX)) \(fmt(maxY - radius))"
        d += "A\(fmt(radius)) \(fmt(radius)) 0 0 1 \(fmt(maxX - radius)) \(fmt(maxY))"
    } else {
        d += "L\(fmt(maxX)) \(fmt(maxY))"
    }

    // Bottom edge → bottom-left
    if roundBL {
        d += "L\(fmt(minX + radius)) \(fmt(maxY))"
        d += "A\(fmt(radius)) \(fmt(radius)) 0 0 1 \(fmt(minX)) \(fmt(maxY - radius))"
    } else {
        d += "L\(fmt(minX)) \(fmt(maxY))"
    }

    d += "Z"
    return "<path d=\"\(d)\"/>"
}

private func svgJitteredCircle(_ rect: SVGRect, row: Int, col: Int, styleOptions: QRStyle) -> String {
    var rng = SeededSVGRNG(seed: UInt64(bitPattern: Int64(styleOptions.contentHash &+ row &* 31 &+ col &* 37)))
    let maxOffset = min(rect.width, rect.height) * styleOptions.jitter
    let dx = CGFloat(rng.nextDouble()) * maxOffset * 2 - maxOffset
    let dy = CGFloat(rng.nextDouble()) * maxOffset * 2 - maxOffset
    let r = min(rect.width, rect.height) / 2
    return "<circle cx=\"\(fmt(rect.midX + dx))\" cy=\"\(fmt(rect.midY + dy))\" r=\"\(fmt(r))\"/>"
}

/// Duplicate of SeededRNG for SVG module (avoids cross-file dependency on private type).
private struct SeededSVGRNG {
    var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 1 : seed }
    mutating func next() -> UInt64 {
        state ^= state &<< 13
        state ^= state &>> 7
        state ^= state &<< 17
        return state
    }
    mutating func nextDouble() -> Double { Double(next() % 10000) / 10000.0 }
}

// MARK: - Gradient SVG Definition

private func gradientDef(_ config: GradientConfig, imageSize: CGFloat) -> String {
    let c1 = hexColor(from: config.color1)
    let c2 = hexColor(from: config.color2)

    switch config.type {
    case .linear:
        // Convert CSS-style angle to SVG gradient coordinates
        let angleRad = config.angle * .pi / 180
        let dx = sin(angleRad)
        let dy = -cos(angleRad) // SVG Y is downward
        let x1 = 0.5 - dx * 0.5
        let y1 = 0.5 - dy * 0.5
        let x2 = 0.5 + dx * 0.5
        let y2 = 0.5 + dy * 0.5
        return """
        <defs>
        <linearGradient id="qr-gradient" x1="\(fmt(x1))" y1="\(fmt(y1))" x2="\(fmt(x2))" y2="\(fmt(y2))">
        <stop offset="0%" stop-color="\(c1)"/>
        <stop offset="100%" stop-color="\(c2)"/>
        </linearGradient>
        </defs>
        """

    case .radial:
        return """
        <defs>
        <radialGradient id="qr-gradient" cx="50%" cy="50%" r="50%">
        <stop offset="0%" stop-color="\(c1)"/>
        <stop offset="100%" stop-color="\(c2)"/>
        </radialGradient>
        </defs>
        """
    }
}

// MARK: - Formatting

private func hexColor(from cgColor: CGColor) -> String {
    guard let components = cgColor.components, components.count >= 3 else {
        return "#000000"
    }
    let r = Int(components[0] * 255)
    let g = Int(components[1] * 255)
    let b = Int(components[2] * 255)
    return String(format: "#%02x%02x%02x", r, g, b)
}

/// Format a CGFloat for SVG output — avoids unnecessary decimals.
private func fmt(_ value: CGFloat) -> String {
    if value == value.rounded() {
        return "\(Int(value))"
    }
    return String(format: "%.2f", value)
}
