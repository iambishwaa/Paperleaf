import SwiftUI

final class Delegate: NSObject, NSApplicationDelegate {
  var engine: Engine!
  var window: NSWindow!
  var item: NSStatusItem!
  func applicationDidFinishLaunching(_ notification: Notification) {
    engine = Engine()
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let button = item.button!
    button.image = NSImage(systemSymbolName: "leaf.fill", accessibilityDescription: "Paperleaf")
    button.toolTip = "Paperleaf · Right-click to toggle"
    button.target = self
    button.action = #selector(click)
    button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    let host = NSHostingView(rootView: Panel(e: engine))
    host.safeAreaRegions = []
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 414, height: 620),
      styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.standardWindowButton(.closeButton)?.isHidden = true
    window.isMovableByWindowBackground = true
    window.contentView = host
    window.center()
    window.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    engine.show = { [weak self] in self?.toggle() }
    if CommandLine.arguments.contains("--test") {
      test(host)
      return
    }
    if !UserDefaults.standard.bool(forKey: "welcomed") {
      present()
      UserDefaults.standard.set(true, forKey: "welcomed")
    }
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    present()
    return true
  }
  @objc func click() {
    if NSApp.currentEvent?.type == .rightMouseUp { engine.toggle() } else { toggle() }
  }
  func toggle() {
    if window.isVisible {
      window.orderOut(nil)
    } else {
      if let bar = item.button?.window, let screen = bar.screen {
        let r = screen.visibleFrame
        let x = max(r.minX + 5, min(bar.frame.midX - 207, r.maxX - 420))
        window.setFrameTopLeftPoint(NSPoint(x: x, y: r.maxY - 6))
      }
      present()
    }
  }
  func present() {
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }
  // Exercise the real draw path without sampling the user's desktop.
  func testGrain() {
    for scale in [1, 2] {
      let n = 512
      let surface = Surface(frame: NSRect(x: 0, y: 0, width: n / scale, height: n / scale))
      let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: n * 4, bitsPerPixel: 32)!
      NSGraphicsContext.saveGraphicsState()
      let gc = NSGraphicsContext(bitmapImageRep: rep)!
      NSGraphicsContext.current = gc
      let c = gc.cgContext
      c.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
      let bytes = rep.bitmapData!
      for paper in papers.indices {
        for pure in [false, true] {
          var previous = -1.0
          for strength in [0, 11, 24, 35, 50, 80, 100] {
            surface.look = Look(
              paper: paper, strength: strength, lamp: [], source: 0, scene: -1, frame: 0,
              mat: 0, pureBlack: pure)
            surface.draw(surface.bounds)
            var total = 0
            var peak = 0
            for off in stride(from: 0, to: n * n * 4, by: 4) {
              let value = bytes[off]
              precondition(value == bytes[off + 1] && value == bytes[off + 2])
              precondition(value <= bytes[off + 3])
              peak = max(peak, Int(value))
              total += Int(bytes[off + 3])
            }
            let meanAlpha = Double(total) / Double(n * n)
            precondition(meanAlpha > previous)
            previous = meanAlpha
            if strength == 0 {
              precondition(total == 0)
              continue
            }
            if pure {
              precondition(peak == 0)
              continue
            }
            precondition(peak > 0 && peak <= 11)

            let image = c.makeImage()!
            for value in [0, 30, 64, 128, 200, 255] {
              let gray = CGFloat(value) / 255
              c.setFillColor(red: gray, green: gray, blue: gray, alpha: 1)
              c.fill(surface.bounds)
              c.draw(image, in: surface.bounds)
              var sum = 0
              var squares = 0
              var roughness = 0
              for off in stride(from: 0, to: n * n * 4, by: 4) {
                let v = Int(bytes[off])
                sum += v
                if off % (4 * n) != 0 { roughness += abs(v - Int(bytes[off - 4])) }
                if off >= 4 * n { roughness += abs(v - Int(bytes[off - 4 * n])) }
                squares += v * v
              }
              let mean = Double(sum) / Double(n * n)
              let sd = sqrt(Double(squares) / Double(n * n) - mean * mean)
              let step = Double(roughness) / Double(2 * n * (n - 1))
              if paper == 0 && [11, 24, 35].contains(strength) && [0, 30, 255].contains(value) {
                print(scale, papers[paper], strength, value, "mean", mean, "sd", sd, "step", step)
              }
              precondition(sd > 0)
              if value == 0 { precondition(mean < 6) }
              if strength == 24 {
                if value == 0 { precondition(mean < 1.6 && sd < 1.2) }
                if value == 30 { precondition(abs(mean - 30) < 1) }
                if value == 255 { precondition(sd > 0.5 && sd < 3 && step < 2.5) }
              }
            }
          }
        }
      }
      surface.look = Look(
        paper: 0, strength: 0, lamp: [], source: 0, scene: -1, frame: 0, mat: 0, dim: 20)
      surface.draw(surface.bounds)
      precondition(bytes[0] == 0 && bytes[3] == 51)
      NSGraphicsContext.restoreGraphicsState()
    }
  }
  func test(_ host: NSView) {
    let e = engine!
    precondition(Bundle.main.bundleIdentifier == "local.paperleaf.test")
    e.o = Options()
    precondition(between(30, 1200, 300) && !between(300, 1200, 300))
    precondition(
      !e.windows.isEmpty
        && e.windows.values.allSatisfy { $0.ignoresMouseEvents && $0.isVisible && !$0.canBecomeKey }
    )
    let surface = Surface(frame: NSRect(x: 0, y: 0, width: 96, height: 96))
    func pixel(_ i: Int, _ strength: Int, _ lamp: [Int] = [], _ scene: Int = -1) -> NSColor {
      surface.look = Look(
        paper: i, strength: strength, lamp: lamp, source: 0, scene: scene, frame: 0, mat: 3)
      let bitmap = surface.bitmapImageRepForCachingDisplay(in: surface.bounds)!
      surface.cacheDisplay(in: surface.bounds, to: bitmap)
      return bitmap.colorAt(x: 40, y: 40)!.usingColorSpace(.deviceRGB)!
    }
    testGrain()
    precondition(e.o.dimming(0) == 0 && e.o.dimming(1) == 0)
    e.o.darkDim = 7
    precondition(e.o.dimming(0) == 0 && e.o.dimming(1) == 7)
    precondition(pixel(0, 0).alphaComponent == 0)
    precondition(pixel(0, 32, presets[0]).alphaComponent > 0.10)
    precondition(pixel(0, 32, [], 2).alphaComponent == 1)
    e.snooze(1)
    precondition(e.windows.values.allSatisfy { !$0.isVisible })
    e.toggle()
    e.o.mode = 1
    e.action(2)
    e.action(5)
    e.o.mode = 2
    precondition(e.index == 4)
    e.o.mode = 1
    precondition(e.index == 1 && e.o.intensity[e.slot] == 29)
    e.o.disabled = e.displays.map(identity)
    precondition(e.status == "No display selected")
    e.o.disabled = []
    e.o.lamp = true
    e.preview = true
    e.refresh()
    precondition(e.status == "Gallery")
    e.preview = false
    e.o = Options()
    let saved = try! JSONDecoder().decode(
      Options.self, from: UserDefaults.standard.data(forKey: "settings")!)
    precondition(saved.selected == [0, 4])
    let out = URL(fileURLWithPath: CommandLine.arguments.last!)
    for i in 0...5 {
      e.page = i
      host.layoutSubtreeIfNeeded()
      let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
      host.cacheDisplay(in: host.bounds, to: bitmap)
      try! bitmap.representation(using: .png, properties: [:])!.write(
        to: out.appendingPathComponent("panel\(i).png"))
    }
    e.toggle()
    precondition(e.windows.values.allSatisfy { !$0.isVisible })
    print("Overlay, pause, preferences, profiles, timing, displays and panel renders passed")
    NSApp.terminate(nil)
  }
}
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
