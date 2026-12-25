import AppKit

for size in [16, 32, 128, 256, 512] {
  for scale in 1...2 {
    let n = size * scale
    let r = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    let c = NSGraphicsContext.current!.cgContext
    c.scaleBy(x: Double(n) / 1024, y: Double(n) / 1024)
    let tile = NSBezierPath(
      roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 190, yRadius: 190)
    NSGradient(
      starting: NSColor(srgbRed: 0.06, green: 0.23, blue: 0.19, alpha: 1),
      ending: NSColor(srgbRed: 0.25, green: 0.54, blue: 0.38, alpha: 1))!.draw(in: tile, angle: 90)
    for i in 0...2 {
      let p = NSBezierPath()
      let h = CGFloat(i * 76)
      p.move(to: NSPoint(x: 275, y: 235 + h))
      p.curve(
        to: NSPoint(x: 755, y: 635 + h), controlPoint1: NSPoint(x: 655, y: 185 + h),
        controlPoint2: NSPoint(x: 790, y: 410 + h))
      p.curve(
        to: NSPoint(x: 275, y: 235 + h), controlPoint1: NSPoint(x: 600, y: 500 + h),
        controlPoint2: NSPoint(x: 300, y: 640 + h))
      NSColor(srgbRed: 1, green: 0.95, blue: 0.79, alpha: [0.38, 0.65, 1][i]).setFill()
      p.fill()
    }
    let data = r.representation(using: .png, properties: [:])!
    try! data.write(
      to: URL(fileURLWithPath: "Paperleaf.iconset/icon_\(size)x\(size)\(scale==2 ? "@2x":"").png"))
  }
}
