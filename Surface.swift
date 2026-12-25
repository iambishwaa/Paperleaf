import AppKit

let papers = ["Pulp", "Linen", "Rice", "Canvas", "Frost", "Felt", "Laid", "Bark", "Dune"]
let moods = ["Honey", "Ember", "Moonlight", "Gallery", "Peach", "Glacier"]
let presets = [
  [78, 70, 26], [97, 48, 50], [24, 85, 35], [51, 45, 44], [85, 96, 18], [5, 65, 24],
]
let scenes = ["Tea hills", "Blue hour", "Terracotta", "Pine fog", "Plum dusk"]
let palettes = [
  [0xf7dda8, 0xfff5ca, 0xb2b176, 0x748e67, 0x406655, 0x183f38],
  [0x869ab9, 0xffefd3, 0x687b99, 0x465975, 0x26395a, 0x13203b],
  [0xf0bb92, 0xffe1a1, 0xe09468, 0xb85a42, 0x873c37, 0x4b2930],
  [0xd4e1d6, 0xfbf9e8, 0xa8beb3, 0x70968b, 0x396b68, 0x163c42],
  [0xd49f9e, 0xffdfbf, 0xae7783, 0x845873, 0x513d60, 0x302745],
]
func ink(_ n: Int) -> NSColor {
  NSColor(
    srgbRed: Double(n >> 16) / 255, green: Double(n >> 8 & 255) / 255, blue: Double(n & 255) / 255,
    alpha: 1)
}

enum Grain {
  static let tiles = papers.indices.map { make($0) }
  static func make(_ i: Int) -> NSImage {
    let n = 512
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: n * 4,
      bitsPerPixel: 32)!
    var seed = UInt64(i + 1)
    func noise() -> Double {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1
      return Double(seed >> 32) / 4_294_967_296 - 0.5
    }
    let g = (0..<n * n).map { _ in noise() }
    func field(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> Double {
      let a = x / w
      let b = y / h
      let u = Double(x % w) / Double(w)
      let v = Double(y % h) / Double(h)
      func val(_ p: Int, _ q: Int) -> Double { g[(p % (n / w)) + n * (q % (n / h))] }
      return (val(a, b) * (1 - u) + val(a + 1, b) * u) * (1 - v)
        + (val(a, b + 1) * (1 - u) + val(a + 1, b + 1) * u) * v
    }
    for y in 0..<n {
      for x in 0..<n {
        let f = noise()
        let a = Double(x) * Double.pi / 256
        let b = Double(y) * Double.pi / 256
        var z = f * 85
        switch i {
        case 0: z = f * 134 + field(x, y, 4, 4) * 48
        case 1: z += 38 * sin(a * 128) + 31 * cos(b * 128) + field(x, y, 1, 32) * 64
        case 2: z += field(x, y, 32, 2) * 87 + field(x, y, 8, 8) * 46
        case 3: z += sin(a * 64) * cos(b * 64) * 88 + field(x, y, 2, 16) * 66
        case 4: z = f * 64 + field(x, y, 2, 2) * 31
        case 5: z += field(x, y, 4, 4) * 122 + field(x, y, 16, 16) * 65
        case 6: z += sin(b * 64) * 40 + (x % 64 < 2 ? -54 : 0) + field(x, y, 64, 1) * 65
        case 7: z += field(x + (Int(5 * sin(b * 4)) + 8), y, 4, 64) * 126 + field(x, y, 1, 16) * 75
        default: z += 40 * sin(b * 16 + 3 * sin(a * 4) + sin(a * 9)) + field(x, y, 8, 2) * 71
        }
        let p = rep.bitmapData! + 4 * (y * n + x)
        let c = UInt8(clamping: Int(134 + z))
        p[0] = c
        p[1] = c
        p[2] = c
        p[3] = 255
      }
    }
    rep.size = NSSize(width: 256, height: 256)
    let img = NSImage(size: rep.size)
    img.addRepresentation(rep)
    return img
  }
}
struct Look: Equatable {
  var paper: Int, strength: Int, lamp: [Int], source: Int, scene: Int, frame: Int, mat: Int
}
class Surface: NSView {
  var look: Look! { didSet { needsDisplay = true } }
  override func draw(_ dirtyRect: NSRect) {
    guard let l = look else { return }
    let c = NSGraphicsContext.current!.cgContext
    c.clear(bounds)
    if l.scene >= 0 {
      ink([0x423127, 0xd5ae7c, 0x1c2225][l.frame]).setFill()
      bounds.fill()
      let m = bounds.width * 0.012
      let board = bounds.insetBy(dx: m, dy: m)
      ink(0xfaf4e6).setFill()
      board.fill()
      let d = bounds.width * Double(l.mat) / 100
      let rect = board.insetBy(dx: d, dy: d)
      c.saveGState()
      c.clip(to: rect)
      let colors = palettes[l.scene]
      let w = rect.width
      let h = rect.height
      c.translateBy(x: rect.minX, y: rect.minY)
      ink(colors[0]).setFill()
      CGRect(x: 0, y: 0, width: w, height: h).fill()
      ink(colors[1]).setFill()
      c.fillEllipse(in: CGRect(x: w * 0.64, y: h * 0.51, width: h * 0.28, height: h * 0.28))
      for k in 0..<4 {
        let path = NSBezierPath()
        path.move(to: .zero)
        for j in 0...800 {
          let t = Double(j) / 800
          let phase = Double(k * 7 + l.scene * 3)
          var y = 0.52 - Double(k) * 0.118
          y += 0.098 * sin(t * 6 + phase) + 0.045 * cos(t * 17 + phase)
          y += 0.012 * sin(t * 63 + phase) + 0.003 * cos(t * 543)
          path.line(to: CGPoint(x: t * w, y: y * h))
        }
        path.line(to: CGPoint(x: w, y: 0))
        path.close()
        ink(colors[k + 2]).setFill()
        path.fill()
      }
      c.restoreGState()
    }
    c.saveGState()
    c.setAlpha(l.scene >= 0 ? 0.115 : Double(l.strength) * 0.0034)
    NSColor(patternImage: Grain.tiles[l.paper]).setFill()
    bounds.fill()
    c.restoreGState()
    if !l.lamp.isEmpty && l.scene < 0 {
      let t = Double(l.lamp[0]) / 100
      let tint = NSColor(srgbRed: 0.42 + t * 0.58, green: 0.72, blue: 1 - 0.72 * t, alpha: 0.14)
      let shade = NSColor.black.withAlphaComponent(Double(l.lamp[2]) / 160)
      let gradient = NSGradient(starting: tint, ending: shade)!
      let x = [0.15, 0.0, 0.5, 1, 0.85][l.source]
      let y = [0.92, 0.5, 1, 0.5, 0.92][l.source]
      let pt = CGPoint(x: x * bounds.width, y: y * bounds.height)
      let radius = bounds.width * (0.35 + Double(l.lamp[1]) / 100)
      gradient.draw(
        fromCenter: pt, radius: 0, toCenter: pt, radius: radius, options: .drawsAfterEndingLocation)
    }
  }
}
class Sheet: NSWindow {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  init(_ screen: NSScreen) {
    super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: true)
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    ignoresMouseEvents = true
    level = .statusBar
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    contentView = Surface(frame: NSRect(origin: .zero, size: screen.frame.size))
    setFrame(screen.frame, display: false)
  }
}
