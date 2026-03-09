# QR Code CLI Tool

A command line tool to generate QR codes for macOS written in Swift.

## Build & Test

- Build: `swift build`
- Test: `swift test`
- Run: `swift run qr <string> [options]`

## Architecture

- Swift Package with two targets:
  - `qr` — executable (CLI using ArgumentParser)
  - `QRKit` — library (all QR generation and rendering logic)
- QR generation via CoreImage `CIQRCodeGenerator`
- Platform: macOS 26 (Tahoe), Swift 6.2

### Data Pipeline

`CIQRCodeGenerator` → `extractModules()` (1px-per-module via `CIContext.createCGImage`) → `QRCode.modules: [[Bool]]`

The data pipeline is fully separate from rendering. No rendering concerns leak into matrix extraction.

### Rendering Architecture

- `QRStyle` — value type aggregating all visual parameters (module style, finder style, gradient, logo options, etc.)
- `QROptions` — wraps correction level, scale, colors, quiet zone, logo URL, and `QRStyle`
- `modulePath()` — returns a `CGPath` for a single module given its style, rect, and neighbors. Used for both direct fill and gradient path accumulation.
- `ModuleNeighbors` — struct with four Bool properties (top/bottom/left/right) for neighbor-aware styles
- `isFinderPatternRegion(row:col:matrixSize:)` — identifies the three 8×8 corner finder pattern regions
- `drawQRContent(into:qrCode:imageSize:)` — shared render path used by PNG, PDF, and pasteboard renderers
- Adaptive drawer composition: every module is routed through `isFinderPatternRegion`, delegating to data vs finder drawers automatically

### Gradient Rendering

All dark module shapes are accumulated into a `CGMutablePath`. The context clips to this path, then draws a `CGGradient`. Finder patterns can be excluded from the gradient and drawn with a solid `--finder-color` instead.

### Logo Compositing

1. Error correction auto-upgrades to H when logo is present
2. Logo rect sized as `qrSize * logoSize` (side-length fraction, default 0.20)
3. White halo drawn as rounded rect behind logo (configurable via `--logo-halo-size`, `--logo-corner-radius`)
4. Logo clipped to rounded rect
5. Optional decodability verification via `CIDetector` (`--verify` flag)

## Package Structure

- `Sources/qr/` — CLI entry point (`QRCommand.swift`)
- `Sources/QRKit/` — library core:
  - `QRGenerator.swift` — `QRGenerator`, `QRCode`, `QRGeneratorError`
  - `QROptions.swift` — `QROptions` (correction, scale, colors, quiet zone, style)
  - `QRStyle.swift` — `QRStyle`, `ModuleStyle`, `FinderStyle`, `GradientConfig`, `GradientType`, `QRPreset`
  - `ModuleDrawers.swift` — `ModuleNeighbors`, `ModuleDrawer`/`NeighborAwareDrawer` typealiases, `modulePath()`, `isFinderPatternRegion()`, `getNeighbors()`, `drawGradient()`, `stableHash()`
  - `QRKit.swift` — public facade with static methods
- `Sources/QRKit/Renderers/` — Terminal, PNG, SVG, PDF, Pasteboard renderers
- `Tests/QRKitTests/` — unit tests using Swift Testing (41 tests)

## Output Formats

- Terminal ASCII (default, always shown unless `--no-terminal`)
- PNG file (`-o` / `--output`)
- SVG file (`--svg`)
- PDF file (`--pdf`) — vector, resolution-independent
- Clipboard (`--copy`)

## Key Options

- `--scale` — pixel scale factor for image output
- `--foreground` / `--background` — hex colors
- `--quiet-zone` — border padding in modules (minimum 4)
- `--correction` — error correction level (L/M/Q/H)

### Module Styles (`--style`)

- `square` — plain filled rect (default)
- `circle` — filled ellipse
- `rounded` — rounded rect, configurable via `--corner-radius` (default 0.3)
- `inset` — inset rect, configurable via `--inset-amount` (default 1.5pt)
- `diamond` — 45° rotated square
- `connected` — neighbor-aware per-corner rounding (radius 0.45), fluid merged appearance
- `jittered` — circles with deterministic random offset, configurable via `--jitter` (default 0.15)

### Finder Pattern Style (`--finder-style`)

- `square` — standard square modules (default)
- `rounded` — connected-style per-corner rounding for finder patterns

### Gradient (`--gradient-from`, `--gradient-to`)

- `--gradient-angle` — CSS-convention degrees (default 135°)
- `--gradient-type` — `linear` or `radial`
- `--finder-color` — solid color override for finder patterns when using gradient

### Logo (`--logo`)

- `--logo-size` — side-length fraction (default 0.20)
- `--logo-corner-radius` — clip corner radius fraction (default 0.18)
- `--logo-halo` / `--no-logo-halo` — white padding halo
- `--logo-halo-size` — halo size fraction (default 0.08)

### Presets (`--preset`)

Named style bundles: `default`, `soft`, `dots`, `flow`, `gradient`, `mono`. Individual flags override preset values.

### Verification (`--verify`)

Post-render decodability check via `CIDetector`. Exits with error if QR code is not scannable.
