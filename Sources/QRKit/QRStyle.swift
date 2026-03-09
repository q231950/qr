import CoreGraphics

public enum ModuleStyle: String, Sendable, CaseIterable {
    case square, circle, rounded, inset, diamond, connected, jittered
}

public enum FinderStyle: String, Sendable, CaseIterable {
    case square, rounded
}

public enum GradientType: String, Sendable, CaseIterable {
    case linear, radial
}

public struct GradientConfig: Sendable {
    public var color1: CGColor
    public var color2: CGColor
    public var angle: CGFloat
    public var type: GradientType

    public init(
        color1: CGColor,
        color2: CGColor,
        angle: CGFloat = 135,
        type: GradientType = .linear
    ) {
        self.color1 = color1
        self.color2 = color2
        self.angle = angle
        self.type = type
    }
}

public enum QRPreset: String, Sendable, CaseIterable {
    case `default`, soft, dots, flow, gradient, mono

    public func apply(to style: inout QRStyle) {
        switch self {
        case .default:
            style.moduleStyle = .square
            style.finderStyle = .square
        case .soft:
            style.moduleStyle = .rounded
            style.finderStyle = .rounded
        case .dots:
            style.moduleStyle = .circle
            style.finderStyle = .square
        case .flow:
            style.moduleStyle = .connected
            style.finderStyle = .rounded
        case .gradient:
            style.moduleStyle = .rounded
            style.finderStyle = .rounded
            if style.gradient == nil {
                style.gradient = GradientConfig(
                    color1: CGColor(red: 0, green: 0, blue: 0, alpha: 1),
                    color2: CGColor(red: 0.4, green: 0, blue: 1, alpha: 1)
                )
            }
        case .mono:
            style.moduleStyle = .inset
            style.finderStyle = .square
        }
    }
}

public struct QRStyle: Sendable {
    public var moduleStyle: ModuleStyle
    public var finderStyle: FinderStyle
    public var cornerRadius: CGFloat
    public var inset: CGFloat
    public var jitter: CGFloat
    public var gradient: GradientConfig?
    public var finderColor: CGColor?
    public var logoSize: CGFloat
    public var logoCornerRadius: CGFloat
    public var logoHalo: Bool
    public var logoHaloSize: CGFloat
    public var contentHash: Int

    public init(
        moduleStyle: ModuleStyle = .square,
        finderStyle: FinderStyle = .square,
        cornerRadius: CGFloat = 0.3,
        inset: CGFloat = 1.5,
        jitter: CGFloat = 0.15,
        gradient: GradientConfig? = nil,
        finderColor: CGColor? = nil,
        logoSize: CGFloat = 0.20,
        logoCornerRadius: CGFloat = 0.18,
        logoHalo: Bool = true,
        logoHaloSize: CGFloat = 0.08,
        contentHash: Int = 0
    ) {
        self.moduleStyle = moduleStyle
        self.finderStyle = finderStyle
        self.cornerRadius = cornerRadius
        self.inset = inset
        self.jitter = jitter
        self.gradient = gradient
        self.finderColor = finderColor
        self.logoSize = logoSize
        self.logoCornerRadius = logoCornerRadius
        self.logoHalo = logoHalo
        self.logoHaloSize = logoHaloSize
        self.contentHash = contentHash
    }

    public static let `default` = QRStyle()
}
