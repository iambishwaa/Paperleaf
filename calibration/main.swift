import AppKit

// Visual regression sheet. Run from the project root with the production renderer.
let app = NSApplication.shared
let args = CommandLine.arguments
let paper = Int(args[2])!
let scale = Int(args[3])!
let strengths = args.dropFirst(4).compactMap(Int.init)
let w = 354
let h = 406
let size = NSSize(width: w, height: h)
let view = Surface(frame: NSRect(origin: .zero, size: size))
let image = NSBitmapImageRep(
  bitmapDataPlanes: nil, pixelsWide: w * scale * strengths.count, pixelsHigh: h * scale,
  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
  bytesPerRow: 0, bitsPerPixel: 32)!
let gc = NSGraphicsContext(bitmapImageRep: image)!
NSGraphicsContext.current = gc
let c = gc.cgContext
c.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
func fill(_ y: Int, _ ht: Int, _ color: Int) {
  ink(color).setFill()
  NSRect(x: 0, y: y, width: w, height: ht).fill()
}
func text(_ str: String, _ x: Int, _ y: Int, _ font: NSFont, _ col: Int) {
  (str as NSString).draw(
    at: NSPoint(x: x, y: y), withAttributes: [.font: font, .foregroundColor: ink(col)])
}
for (i, strength) in strengths.enumerated() {
  c.saveGState()
  c.translateBy(x: CGFloat(i * w), y: 0)
  fill(0, h, 0xffffff)
  fill(370, 36, 0xeeeeea)
  text(
    "\(papers[paper])    ·    \(strength)%    ·    \(scale)×", 16, 380, .boldSystemFont(ofSize: 13),
    0x33332c)
  fill(245, 125, 0x1d1e21)
  text("ReadingView.swift", 16, 340, .systemFont(ofSize: 13, weight: .medium), 0xdde1e6)
  for (j, line) in [
    "let title = book.title ?? \"Untitled\"", "if let page = pages.first {",
    "    reader.open(page, at: 0.5)", "}   // Restore last position",
  ].enumerated() {
    text("\(j+10)", 15, 316 - j * 19, .monospacedSystemFont(ofSize: 11, weight: .regular), 0x919397)
    text(
      line, 44, 316 - j * 19, .monospacedSystemFont(ofSize: 12, weight: .regular),
      [0x9fc3ff, 0xe3adf6, 0xeeeeee, 0x939c9d][j])
  }
  text("Morning notes", 16, 201, .systemFont(ofSize: 22, weight: .semibold), 0x18191c)
  for (j, line) in [
    "In the early morning, the light on the lake", "changed with each passing cloud. Fine lines",
    "of silver appeared between the reeds.",
  ].enumerated() {
    text(line, 16, 177 - j * 21, NSFont(name: "Georgia", size: 15)!, 0x242323)
  }
  text("Updated 9:41 AM    ·    2 min read", 16, 109, .systemFont(ofSize: 11), 0x737477)
  fill(0, 94, 0x000000)
  text("Details", 17, 56, .systemFont(ofSize: 16, weight: .medium), 0xf0f0f0)
  text("01:28  /  04:35", 17, 32, .systemFont(ofSize: 12), 0xa5a5ad)
  let art = Surface(frame: NSRect(x: 0, y: 0, width: 200, height: 94))
  art.look = Look(paper: 0, strength: 0, lamp: [], source: 0, scene: 1, frame: 0, mat: 0)
  let artRep = art.bitmapImageRepForCachingDisplay(in: art.bounds)!
  art.cacheDisplay(in: art.bounds, to: artRep)
  c.draw(artRep.cgImage!, in: CGRect(x: 154, y: 0, width: 200, height: 94))
  let tile = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: w * scale, pixelsHigh: h * scale, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
    bitsPerPixel: 32)!
  let g = NSGraphicsContext(bitmapImageRep: tile)!
  NSGraphicsContext.current = g
  g.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
  view.look = Look(
    paper: paper, strength: strength, lamp: [], source: 0, scene: -1, frame: 0, mat: 0)
  view.draw(view.bounds)
  NSGraphicsContext.current = gc
  c.draw(tile.cgImage!, in: view.bounds)
  c.restoreGState()
}
try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[1]))
