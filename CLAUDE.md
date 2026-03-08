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

## Package Structure

- `Sources/qr/` — CLI entry point (`QRCommand.swift`)
- `Sources/QRKit/` — library: `QRGenerator`, `QROptions`, `QRKit` facade
- `Sources/QRKit/Renderers/` — Terminal, PNG, SVG, Pasteboard renderers
- `Tests/QRKitTests/` — unit tests using Swift Testing

## Output Formats

- Terminal ASCII (default, always shown unless `--no-terminal`)
- PNG file (`-o` / `--output`)
- SVG file (`--svg`)
- Clipboard (`--copy`)

## Key Options

- `--scale` — pixel scale factor for image output
- `--foreground` / `--background` — hex colors
- `--quiet-zone` — border padding in modules
- `--logo` — center logo overlay (auto-sets H error correction)
- `--correction` — error correction level (L/M/Q/H)
