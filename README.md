# qr

A command line tool to generate QR codes for macOS, written in Swift.

## Install

```bash
git clone https://github.com/yourusername/qr.git
cd qr
swift build -c release
cp .build/release/qr /usr/local/bin/qr
```

## Usage

```
qr <string> [options]
```

### Generate a QR code in the terminal

```bash
qr "https://example.com"
```

### Save as PNG

```bash
qr "https://example.com" -o code.png
```

### Save as SVG

```bash
qr "https://example.com" --svg code.svg
```

### Copy to clipboard

```bash
qr "https://example.com" --copy
```

### Custom colors

```bash
qr "https://example.com" --foreground "#1a1a2e" --background "#e2e2e2"
```

### Custom scale

The default scale is 10. Increase it for larger images:

```bash
qr "https://example.com" -o large.png --scale 20
```

### Add a logo

Overlay a logo in the center of the QR code. Error correction is automatically set to H (30%) to ensure the code remains scannable:

```bash
qr "https://example.com" -o branded.png --logo logo.png
```

### Set error correction level

Available levels: L (7%), M (15%, default), Q (25%), H (30%):

```bash
qr "https://example.com" --correction H
```

### Adjust quiet zone

The quiet zone is the border around the QR code, measured in modules. Default is 4:

```bash
qr "https://example.com" --quiet-zone 2
```

### Combine options

```bash
qr "Hello, World!" -o hello.png --svg hello.svg --copy --scale 15 --foreground "#000000" --background "#ffffff" --quiet-zone 6
```

### Suppress terminal output

When saving to a file, you may want to skip the terminal rendering:

```bash
qr "https://example.com" -o code.png --no-terminal
```

## Options

| Option | Description | Default |
|---|---|---|
| `-o`, `--output <path>` | Save as PNG | — |
| `--svg <path>` | Save as SVG | — |
| `--scale <n>` | Pixel scale factor | 10 |
| `--foreground <hex>` | Foreground color | #000000 |
| `--background <hex>` | Background color | #ffffff |
| `--quiet-zone <n>` | Border padding in modules | 4 |
| `--logo <path>` | Center logo image | — |
| `--correction <level>` | Error correction: L, M, Q, H | M |
| `--copy` | Copy image to clipboard | — |
| `--no-terminal` | Suppress terminal output | — |
| `--version` | Show version | — |
| `-h`, `--help` | Show help | — |

## Using QRKit as a library

The `QRKit` library can be used independently in your own Swift projects:

```swift
import QRKit

// Generate a QR code
let qrCode = try QRKit.generate(from: "https://example.com")

// Print to terminal
print(QRKit.renderTerminal(qrCode))

// Save as PNG
try QRKit.renderPNG(qrCode, to: URL(fileURLWithPath: "code.png"))

// Save as SVG
try QRKit.renderSVG(qrCode, to: URL(fileURLWithPath: "code.svg"))

// Get PNG data
let pngData = try QRKit.renderPNGData(qrCode)

// Get SVG string
let svgString = QRKit.renderSVGString(qrCode)

// Copy to clipboard
try QRKit.copyToPasteboard(qrCode)
```

With custom options:

```swift
let options = QROptions(
    correctionLevel: .H,
    scale: 20,
    foregroundColor: CGColor(red: 0, green: 0, blue: 0, alpha: 1),
    backgroundColor: CGColor(red: 1, green: 1, blue: 1, alpha: 1),
    quietZone: 6,
    logoURL: URL(fileURLWithPath: "logo.png")
)

let qrCode = try QRKit.generate(from: "https://example.com", options: options)
```

## Requirements

- macOS 26 (Tahoe)
- Swift 6.2

## License

MIT
