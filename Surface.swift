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
  // One sample per backing pixel. Keep the preview and gallery in grayscale.
  private static let masks = NSCache<NSNumber, NSImage>()
  static func mask(_ paper: Int, scale: Int, pureBlack: Bool) -> NSImage {
    let key = NSNumber(value: (scale * papers.count + paper) * 2 + (pureBlack ? 1 : 0))
    if let cached = masks.object(forKey: key) { return cached }
    let image = make(paper, maskScale: scale, pureBlack: pureBlack)
    masks.countLimit = 6
    masks.setObject(image, forKey: key)
    return image
  }
  static func make(_ i: Int, maskScale: Int? = nil, pureBlack: Bool = false) -> NSImage {
    // Define the paper in points. Each display samples the same continuous
    // surface, including the shape of each fibre, at its own backing scale.
    let period = 256
    let scale = maskScale ?? 2
    let n = period * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: n * 4,
      bitsPerPixel: 32)!
    var seed = UInt64(i + 1)
    let random = (0..<(period * period)).map { _ -> Double in
      seed = seed &* 6_364_136_223_846_793_005 &+ 1
      return Double(seed >> 32) / 2_147_483_648 - 1
    }
    // Smooth interpolation and periodic boundaries avoid isolated sparkles
    // and visible edges. Each octave uses a different part of the field.
    func field(_ x: Double, _ y: Double, _ w: Int, _ h: Int, _ salt: Int) -> Double {
      let fx = x / Double(w)
      let fy = y / Double(h)
      let a = Int(floor(fx))
      let b = Int(floor(fy))
      let dx = fx - floor(fx)
      let dy = fy - floor(fy)
      let u = dx * dx * (3 - 2 * dx)
      let v = dy * dy * (3 - 2 * dy)
      func val(_ x: Int, _ y: Int) -> Double {
        let col = (x & (period / w - 1)) + salt * 97
        let row = (y & (period / h - 1)) + salt * 61
        return random[(col & 255) + (row & 255) * period]
      }
      let top = val(a, b) * (1 - u) + val(a + 1, b) * u
      let bottom = val(a, b + 1) * (1 - u) + val(a + 1, b + 1) * u
      return top * (1 - v) + bottom * v
    }
    let phase = Double.pi * 2 / Double(period)
    let pixels = rep.bitmapData!
    for y in 0..<n {
      for x in 0..<n {
        let px = (Double(x) + 0.5) / Double(scale)
        let py = (Double(y) + 0.5) / Double(scale)
        let warp = field(px, py, 8, 8, 1)
        let a = px + 1.4 * field(px, py, 16, 16, 2)
        let b = py + 1.1 * warp
        // Shear local axes in opposite directions to break up the square
        // interpolation grid. Integer shears wrap at the tile boundary.
        let fine = field(a + b, b, 2, 2, 3)
        let slant = field(a, b - a, 2, 2, 9)
        let body = field(a, b - a, 4, 4, 4)
        let strand = field(a, b + sin(a * phase * 4), 8, 1, 5)
        let cross = field(a + sin(b * phase * 5), b, 1, 8, 6)
        let z: Double
        switch i {
        case 0:
          z = 0.29 * fine + 0.26 * slant + 0.32 * strand + 0.13 * cross + 0.20 * body + 0.12 * warp
        case 1: z = 0.48 * strand + 0.50 * cross + 0.18 * fine + 0.17 * warp
        case 2: z = 0.64 * field(a, b, 16, 2, 7) + 0.25 * fine + 0.18 * cross
        case 3:
          let weave = sin(a * phase * 56) * cos(b * phase * 56)
          z = 0.45 * weave + 0.32 * strand + 0.31 * cross + 0.22 * fine
        case 4: z = 0.36 * body + 0.25 * fine + 0.14 * warp
        case 5: z = 0.5 * body + 0.34 * fine + 0.30 * warp + 0.2 * cross
        case 6: z = 0.25 * sin(py * phase * 32) + 0.49 * strand + 0.25 * fine + 0.17 * body
        case 7: z = 0.56 * field(a, b, 2, 16, 8) + 0.32 * cross + 0.25 * fine
        default:
          z =
            0.21 * sin(b * phase * 12 + 2 * sin(a * phase * 3)) + 0.42 * body + 0.37 * strand + 0.19
            * fine
        }
        let p = pixels + 4 * (y * n + x)
        let relief = tanh(z * 1.65)
        if maskScale != nil {
          // Opacity controls the white point. A much smaller, bounded
          // neutral reflection models the raised fibres in dark areas.
          let lift = pureBlack ? 0.0 : max(0, 0.040 + 0.076 * relief)
          let opacity = 0.38 - 0.115 * relief
          let value = UInt8((255 * lift).rounded())
          p[0] = value
          p[1] = value
          p[2] = value
          p[3] = UInt8((255 * opacity).rounded())
        } else {
          let value = UInt8(150 + 88 * relief)
          p[0] = value
          p[1] = value
          p[2] = value
          p[3] = 255
        }
      }
    }
    rep.size = NSSize(width: n / scale, height: n / scale)
    let img = NSImage(size: rep.size)
    img.addRepresentation(rep)
    return img
  }
}
struct Look: Equatable {
  var paper: Int, strength: Int, lamp: [Int], source: Int, scene: Int, frame: Int, mat: Int
  var dim = 0
  var pureBlack = false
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
    if l.scene >= 0 {
      c.setAlpha(0.115)
      NSColor(patternImage: Grain.tiles[l.paper]).setFill()
      bounds.fill()
    } else {
      if l.dim > 0 {
        c.setFillColor(gray: 0, alpha: Double(l.dim) / 100)
        c.fill(bounds)
      }
      if l.strength > 0 {
        let scale = min(2, max(1, Int(hypot(c.ctm.a, c.ctm.b).rounded())))
        let tile = Grain.mask(l.paper, scale: scale, pureBlack: l.pureBlack)
        c.interpolationQuality = .none
        // Leave room for small changes at reading intensities.
        let x = Double(l.strength) / 100
        c.setAlpha(0.34 * x / (0.74 + 0.26 * x))
        NSColor(patternImage: tile).setFill()
        bounds.fill()
      }
    }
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
