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
    for i in papers.indices {
      let color = pixel(i, 32)
      print(papers[i], color)
      precondition(abs(color.alphaComponent - 0.1088) < 0.01)
      precondition(abs(color.redComponent - color.blueComponent) < 0.01)
    }
    precondition(pixel(0, 0).alphaComponent == 0)
    precondition(pixel(0, 32, presets[0]).alphaComponent > 0.15)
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
    precondition(e.index == 1 && e.o.intensity[e.slot] == 37)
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
