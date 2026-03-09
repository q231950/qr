import CoreGraphics
import CoreImage
import Foundation

public struct QROptions: Sendable {
    public enum CorrectionLevel: String, Sendable, CaseIterable {
        case L, M, Q, H
    }

    public var correctionLevel: CorrectionLevel
    public var scale: CGFloat
    public var foregroundColor: CGColor
    public var backgroundColor: CGColor
    public var quietZone: Int
    public var logoURL: URL?
    public var style: QRStyle
    public var verify: Bool

    public init(
        correctionLevel: CorrectionLevel = .M,
        scale: CGFloat = 10,
        foregroundColor: CGColor = CGColor(red: 0, green: 0, blue: 0, alpha: 1),
        backgroundColor: CGColor = CGColor(red: 1, green: 1, blue: 1, alpha: 1),
        quietZone: Int = 4,
        logoURL: URL? = nil,
        style: QRStyle = QRStyle(),
        verify: Bool = false
    ) {
        self.correctionLevel = correctionLevel
        self.scale = scale
        self.foregroundColor = foregroundColor
        self.backgroundColor = backgroundColor
        self.quietZone = max(4, quietZone)
        self.logoURL = logoURL
        self.style = style
        self.verify = verify
    }

    var effectiveCorrectionLevel: CorrectionLevel {
        logoURL != nil ? .H : correctionLevel
    }
}
