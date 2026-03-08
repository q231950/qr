public struct TerminalRenderer {
    public init() {}

    public func render(_ qrCode: QRCode) -> String {
        let modules = qrCode.modules
        let quietZone = qrCode.options.quietZone

        guard !modules.isEmpty else { return "" }

        let size = modules.count
        var lines: [String] = []

        // Top quiet zone
        let fullWidth = size + quietZone * 2
        let emptyLine = String(repeating: "  ", count: fullWidth)
        for _ in 0..<quietZone {
            lines.append(emptyLine)
        }

        // QR rows — process two rows at a time using half-block characters
        // Upper half block: ▀ (top dark, bottom light)
        // Lower half block: ▄ (top light, bottom dark)
        // Full block: █ (both dark)
        // Space: " " (both light)
        var y = 0
        while y < size {
            var line = String(repeating: "  ", count: quietZone)
            for x in 0..<size {
                let topDark = modules[y][x]
                let bottomDark = (y + 1 < size) ? modules[y + 1][x] : false

                switch (topDark, bottomDark) {
                case (true, true): line += "██"
                case (true, false): line += "▀▀"
                case (false, true): line += "▄▄"
                case (false, false): line += "  "
                }
            }
            line += String(repeating: "  ", count: quietZone)
            lines.append(line)
            y += 2
        }

        // Bottom quiet zone
        for _ in 0..<(quietZone / 2) {
            lines.append(emptyLine)
        }

        return lines.joined(separator: "\n")
    }
}
