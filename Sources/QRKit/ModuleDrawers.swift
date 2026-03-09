import CoreGraphics
import Foundation

// MARK: - Types

public struct ModuleNeighbors: Sendable {
    public var top: Bool
    public var bottom: Bool
    public var left: Bool
    public var right: Bool

    public init(top: Bool = false, bottom: Bool = false, left: Bool = false, right: Bool = false) {
        self.top = top
        self.bottom = bottom
        self.left = left
        self.right = right
    }
}

public typealias ModuleDrawer = @Sendable (_ rect: CGRect, _ context: CGContext) -> Void
public typealias NeighborAwareDrawer = @Sendable (_ rect: CGRect, _ context: CGContext, _ neighbors: ModuleNeighbors) -> Void

// MARK: - Finder Pattern Detection

public func isFinderPatternRegion(row: Int, col: Int, matrixSize: Int) -> Bool {
    let finderSize = 8
    let topLeft = row < finderSize && col < finderSize
    let topRight = row < finderSize && col >= matrixSize - finderSize
    let bottomLeft = row >= matrixSize - finderSize && col < finderSize
    return topLeft || topRight || bottomLeft
}

// MARK: - Neighbor Lookup

public func getNeighbors(modules: [[Bool]], row: Int, col: Int) -> ModuleNeighbors {
    let size = modules.count
    return ModuleNeighbors(
        top: row > 0 && modules[row - 1][col],
        bottom: row < size - 1 && modules[row + 1][col],
        left: col > 0 && modules[row][col - 1],
        right: col < size - 1 && modules[row][col + 1]
    )
}

// MARK: - Module Path Generation (CGPath)

/// Returns the CGPath for a single module given its style, rect, and neighbors.
/// Used for both direct rendering and gradient path accumulation.
///
/// Coordinate system: Quartz 2D (Y increases upward). The `rect` is already
/// in context coordinates (Y-flipped from the modules array).
/// - `neighbors.top` corresponds to the module visually above (toward maxY in Quartz).
/// - `neighbors.bottom` corresponds to the module visually below (toward minY in Quartz).
func modulePath(
    style: ModuleStyle,
    rect: CGRect,
    neighbors: ModuleNeighbors,
    row: Int,
    col: Int,
    styleOptions: QRStyle
) -> CGPath {
    switch style {
    case .square:
        return CGPath(rect: rect, transform: nil)

    case .circle:
        return CGPath(ellipseIn: rect, transform: nil)

    case .rounded:
        let r = min(rect.width, rect.height) * styleOptions.cornerRadius
        return CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)

    case .inset:
        let insetRect = rect.insetBy(dx: styleOptions.inset, dy: styleOptions.inset)
        return CGPath(rect: insetRect, transform: nil)

    case .diamond:
        return diamondPath(rect)

    case .connected:
        return connectedPath(rect, neighbors: neighbors)

    case .jittered:
        return jitteredPath(rect, row: row, col: col, contentHash: styleOptions.contentHash, jitter: styleOptions.jitter)
    }
}

/// Maps a FinderStyle to the ModuleStyle used for finder pattern modules.
func finderModuleStyle(_ finderStyle: FinderStyle) -> ModuleStyle {
    switch finderStyle {
    case .square: .square
    case .rounded: .connected
    }
}

// MARK: - Shape Helpers

private func diamondPath(_ rect: CGRect) -> CGPath {
    let path = CGMutablePath()
    let cx = rect.midX, cy = rect.midY
    let hw = rect.width / 2, hh = rect.height / 2
    path.move(to: CGPoint(x: cx, y: cy + hh))    // top in Quartz
    path.addLine(to: CGPoint(x: cx + hw, y: cy))  // right
    path.addLine(to: CGPoint(x: cx, y: cy - hh))  // bottom in Quartz
    path.addLine(to: CGPoint(x: cx - hw, y: cy))  // left
    path.closeSubpath()
    return path
}

/// Connected style: per-corner rounding based on neighbors.
/// A corner is rounded only when BOTH adjacent sides have no dark neighbor.
/// Radius = moduleSize * 0.45.
///
/// In Quartz coordinates (Y up):
/// - Top edge = maxY side (neighbors.top)
/// - Bottom edge = minY side (neighbors.bottom)
private func connectedPath(_ rect: CGRect, neighbors: ModuleNeighbors) -> CGPath {
    let radius = min(rect.width, rect.height) * 0.45
    let minX = rect.minX, minY = rect.minY
    let maxX = rect.maxX, maxY = rect.maxY

    // Quartz: top = maxY, bottom = minY
    let roundTL = !neighbors.top && !neighbors.left      // top-left = (minX, maxY)
    let roundTR = !neighbors.top && !neighbors.right     // top-right = (maxX, maxY)
    let roundBR = !neighbors.bottom && !neighbors.right  // bottom-right = (maxX, minY)
    let roundBL = !neighbors.bottom && !neighbors.left   // bottom-left = (minX, minY)

    let path = CGMutablePath()

    // Start at top-left, going clockwise in Quartz (top-left → top-right → bottom-right → bottom-left)
    // Top-left corner (minX, maxY)
    if roundTL {
        path.move(to: CGPoint(x: minX, y: maxY - radius))
    } else {
        path.move(to: CGPoint(x: minX, y: maxY))
    }

    // Top edge → top-right corner (maxX, maxY)
    if roundTR {
        path.addLine(to: CGPoint(x: maxX - radius, y: maxY))
        path.addArc(tangent1End: CGPoint(x: maxX, y: maxY),
                    tangent2End: CGPoint(x: maxX, y: maxY - radius),
                    radius: radius)
    } else {
        path.addLine(to: CGPoint(x: maxX, y: maxY))
    }

    // Right edge → bottom-right corner (maxX, minY)
    if roundBR {
        path.addLine(to: CGPoint(x: maxX, y: minY + radius))
        path.addArc(tangent1End: CGPoint(x: maxX, y: minY),
                    tangent2End: CGPoint(x: maxX - radius, y: minY),
                    radius: radius)
    } else {
        path.addLine(to: CGPoint(x: maxX, y: minY))
    }

    // Bottom edge → bottom-left corner (minX, minY)
    if roundBL {
        path.addLine(to: CGPoint(x: minX + radius, y: minY))
        path.addArc(tangent1End: CGPoint(x: minX, y: minY),
                    tangent2End: CGPoint(x: minX, y: minY + radius),
                    radius: radius)
    } else {
        path.addLine(to: CGPoint(x: minX, y: minY))
    }

    // Left edge → back to top-left
    if roundTL {
        path.addLine(to: CGPoint(x: minX, y: maxY - radius))
        path.addArc(tangent1End: CGPoint(x: minX, y: maxY),
                    tangent2End: CGPoint(x: minX + radius, y: maxY),
                    radius: radius)
    } else {
        path.addLine(to: CGPoint(x: minX, y: maxY))
    }

    path.closeSubpath()
    return path
}

/// Jittered style: circle per module with deterministic random offset.
private func jitteredPath(_ rect: CGRect, row: Int, col: Int, contentHash: Int, jitter: CGFloat) -> CGPath {
    var rng = SeededRNG(seed: UInt64(bitPattern: Int64(contentHash &+ row &* 31 &+ col &* 37)))
    let maxOffset = min(rect.width, rect.height) * jitter
    let dx = CGFloat(rng.nextDouble()) * maxOffset * 2 - maxOffset
    let dy = CGFloat(rng.nextDouble()) * maxOffset * 2 - maxOffset

    let diameter = min(rect.width, rect.height)
    let circleRect = CGRect(
        x: rect.midX - diameter / 2 + dx,
        y: rect.midY - diameter / 2 + dy,
        width: diameter,
        height: diameter
    )
    return CGPath(ellipseIn: circleRect, transform: nil)
}

// MARK: - Deterministic RNG

private struct SeededRNG {
    var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 1 : seed
    }

    mutating func next() -> UInt64 {
        state ^= state &<< 13
        state ^= state &>> 7
        state ^= state &<< 17
        return state
    }

    mutating func nextDouble() -> Double {
        Double(next() % 10000) / 10000.0
    }
}

// MARK: - Gradient Drawing

func drawGradient(_ config: GradientConfig, in context: CGContext, size: CGFloat) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let gradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [config.color1, config.color2] as CFArray,
        locations: [0, 1]
    ) else { return }

    // Convert CSS-style angle to Quartz coordinates
    // CSS: 0° = bottom→top, 90° = left→right, 135° = top-left→bottom-right
    // Quartz: Y increases upward
    let angleRad = config.angle * .pi / 180
    let dx = sin(angleRad)
    let dy = cos(angleRad) // positive cos = upward in Quartz
    let cx = size / 2, cy = size / 2
    let halfSize = size / 2

    switch config.type {
    case .linear:
        let startPoint = CGPoint(x: cx - dx * halfSize, y: cy - dy * halfSize)
        let endPoint = CGPoint(x: cx + dx * halfSize, y: cy + dy * halfSize)
        context.drawLinearGradient(gradient, start: startPoint, end: endPoint, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

    case .radial:
        let center = CGPoint(x: cx, y: cy)
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: halfSize, options: .drawsAfterEndLocation)
    }
}

// MARK: - Content Hash Helper

/// Computes a stable FNV-1a hash from a string, suitable for seeding jitter RNG.
public func stableHash(_ string: String) -> Int {
    var hash: UInt64 = 14_695_981_039_346_656_037
    for byte in string.utf8 {
        hash ^= UInt64(byte)
        hash &*= 1_099_511_628_211
    }
    return Int(bitPattern: UInt(hash))
}
