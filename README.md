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

### Save as PDF

Vector output, resolution-independent:

```bash
qr "https://example.com" --pdf code.pdf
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

### Module styles

Control the shape of each QR module with `--style`:

```bash
# Round dots
qr "https://example.com" -o dots.png --style circle

# Rounded rectangles
qr "https://example.com" -o rounded.png --style rounded --corner-radius 0.4

# Spaced squares
qr "https://example.com" -o spaced.png --style inset --inset-amount 1.5

# Diamond shapes
qr "https://example.com" -o diamond.png --style diamond

# Fluid connected modules with per-corner rounding
qr "https://example.com" -o connected.png --style connected

# Jittered circles with randomised offsets
qr "https://example.com" -o jittered.png --style jittered --jitter 0.2
```

### Finder pattern style

The three corner finder patterns can use a different style from the data modules:

```bash
qr "https://example.com" -o mixed.png --style circle --finder-style rounded
```

### Finder pattern color

Give finder patterns a distinct color:

```bash
qr "https://example.com" -o branded.png --finder-color "#ff0000"
```

### Gradient fill

Apply a gradient across all dark modules:

```bash
# Linear gradient (default 135°, top-left to bottom-right)
qr "https://example.com" -o gradient.png --gradient-from "#000000" --gradient-to "#6600ff"

# Custom angle
qr "https://example.com" -o gradient.png --gradient-from "#ff0000" --gradient-to "#0000ff" --gradient-angle 90

# Radial gradient
qr "https://example.com" -o radial.png --gradient-from "#000000" --gradient-to "#6600ff" --gradient-type radial
```

When `--finder-color` is also set, the gradient applies only to data modules and finder patterns use the solid finder color.

### Add a logo

Overlay a logo in the center of the QR code. Error correction is automatically set to H (30%) to ensure the code remains scannable:

```bash
qr "https://example.com" -o branded.png --logo logo.png
```

Fine-tune logo appearance:

```bash
qr "https://example.com" -o branded.png --logo logo.png \
    --logo-size 0.15 \
    --logo-corner-radius 0.25 \
    --logo-halo-size 0.1
```

Disable the white halo behind the logo:

```bash
qr "https://example.com" -o branded.png --logo logo.png --no-logo-halo
```

### Verify decodability

After rendering (including logo and gradient), verify the QR code is still scannable:

```bash
qr "https://example.com" -o branded.png --logo logo.png --verify
```

If verification fails, the tool exits with an error suggesting you reduce `--logo-size` or simplify `--style`.

### Presets

Named presets bundle a coherent set of style options:

```bash
qr "https://example.com" -o soft.png --preset soft
qr "https://example.com" -o flow.png --preset flow
qr "https://example.com" -o gradient.png --preset gradient
```

Individual flags override preset values:

```bash
# Start from the "soft" preset but use circle modules
qr "https://example.com" -o custom.png --preset soft --style circle
```

| Preset | Style | Finder | Gradient | Description |
|---|---|---|---|---|
| `default` | square | square | — | Maximum compatibility |
| `soft` | rounded | rounded | — | Modern, approachable |
| `dots` | circle | square | — | Airy, minimal |
| `flow` | connected | rounded | — | Fluid, high-end feel |
| `gradient` | rounded | rounded | #000→#6600FF 135° | Bold, branded |
| `mono` | inset | square | — | Technical, spaced |

### Set error correction level

Available levels: L (7%), M (15%, default), Q (25%), H (30%):

```bash
qr "https://example.com" --correction H
```

### Adjust quiet zone

The quiet zone is the border around the QR code, measured in modules. Minimum and default is 4:

```bash
qr "https://example.com" --quiet-zone 6
```

### Combine options

```bash
qr "Hello, World!" -o hello.png --svg hello.svg --pdf hello.pdf --copy \
    --scale 15 --foreground "#1a1a2e" --background "#f0f0f0" \
    --style connected --finder-style rounded --finder-color "#ff6600" \
    --quiet-zone 6
```

### Suppress terminal output

When saving to a file, you may want to skip the terminal rendering:

```bash
qr "https://example.com" -o code.png --no-terminal
```

## Options

### Output

| Option | Description | Default |
|---|---|---|
| `-o`, `--output <path>` | Save as PNG | — |
| `--svg <path>` | Save as SVG | — |
| `--pdf <path>` | Save as PDF (vector) | — |
| `--copy` | Copy image to clipboard | — |
| `--no-terminal` | Suppress terminal output | — |

### Appearance

| Option | Description | Default |
|---|---|---|
| `--scale <n>` | Pixel scale factor | 10 |
| `--foreground <hex>` | Foreground color | #000000 |
| `--background <hex>` | Background color | #ffffff |
| `--quiet-zone <n>` | Border padding in modules (minimum 4) | 4 |

### Module Style

| Option | Description | Default |
|---|---|---|
| `--style <name>` | Module shape: `square`, `circle`, `rounded`, `inset`, `diamond`, `connected`, `jittered` | square |
| `--finder-style <name>` | Finder pattern shape: `square`, `rounded` | square |
| `--corner-radius <0.0–0.5>` | Corner radius fraction for `rounded` style | 0.3 |
| `--inset-amount <points>` | Inset in points for `inset` style | 1.5 |
| `--jitter <0.0–0.5>` | Offset magnitude for `jittered` style | 0.15 |

### Gradient

| Option | Description | Default |
|---|---|---|
| `--gradient-from <hex>` | Gradient start color | — |
| `--gradient-to <hex>` | Gradient end color | — |
| `--gradient-angle <degrees>` | Gradient direction (CSS convention) | 135 |
| `--gradient-type <type>` | `linear` or `radial` | linear |
| `--finder-color <hex>` | Separate color for finder patterns | foreground |

### Logo

| Option | Description | Default |
|---|---|---|
| `--logo <path>` | Path to logo image (PNG or JPEG) | — |
| `--logo-size <0.05–0.35>` | Logo size as fraction of QR side | 0.20 |
| `--logo-corner-radius <0.0–0.5>` | Logo clip corner radius fraction | 0.18 |
| `--logo-halo` / `--no-logo-halo` | White padding halo around logo | enabled |
| `--logo-halo-size <fraction>` | Halo size as fraction of logo size | 0.08 |

### Presets & Other

| Option | Description | Default |
|---|---|---|
| `--preset <name>` | Style preset: `default`, `soft`, `dots`, `flow`, `gradient`, `mono` | — |
| `--correction <level>` | Error correction: L, M, Q, H | M |
| `--verify` | Verify QR code is decodable after rendering | — |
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

// Save as PDF (vector)
try QRKit.renderPDF(qrCode, to: URL(fileURLWithPath: "code.pdf"))

// Get PNG data
let pngData = try QRKit.renderPNGData(qrCode)

// Get SVG string
let svgString = QRKit.renderSVGString(qrCode)

// Copy to clipboard
try QRKit.copyToPasteboard(qrCode)
```

With custom style options:

```swift
let style = QRStyle(
    moduleStyle: .connected,
    finderStyle: .rounded,
    gradient: GradientConfig(
        color1: CGColor(red: 0, green: 0, blue: 0, alpha: 1),
        color2: CGColor(red: 0.4, green: 0, blue: 1, alpha: 1)
    )
)

let options = QROptions(
    correctionLevel: .H,
    scale: 20,
    foregroundColor: CGColor(red: 0, green: 0, blue: 0, alpha: 1),
    backgroundColor: CGColor(red: 1, green: 1, blue: 1, alpha: 1),
    quietZone: 6,
    logoURL: URL(fileURLWithPath: "logo.png"),
    style: style,
    verify: true
)

let qrCode = try QRKit.generate(from: "https://example.com", options: options)
```

Using presets:

```swift
var style = QRStyle()
QRPreset.flow.apply(to: &style)
let options = QROptions(style: style)
let qrCode = try QRKit.generate(from: "https://example.com", options: options)
```

## Requirements

- macOS 26 (Tahoe)
- Swift 6.2

## License

MIT
