import Carbon
import IOKit.ps
import ScreenCaptureKit
import ServiceManagement
import SwiftUI

let actions = [
  "Toggle effect", "Show controls", "Next paper", "Desk lamp", "Snooze 5 min", "Stronger", "Softer",
]
let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ").map(String.init)
let keys: [UInt32] = [
  0, 11, 8, 2, 14, 3, 5, 4, 34, 38, 40, 37, 46, 45, 31, 35, 12, 15, 1, 17, 32, 9, 13, 7, 16, 6,
]
struct Options: Codable {
  var enabled = true, battery = false, lamp = false, nightOnly = false, art = false,
    separate = false, shortcuts = false, fade = true, sound = false
  var mode = 0, day = 420, night = 1140, schedule = 0, start = 540, end = 1020, policy = 0
  var selected = [0, 4], intensity = Array(repeating: 24, count: 18), pins = [0, 1, 2, 4]
  var disabled = [String](), apps = [String: String]()
  var light = presets[0], source = 0, idle = 5, scene = 0, frame = 0, mat = 5
  // Optional for preferences stored by 1.0.
  var lightDim: Int?, darkDim: Int?
  var pureBlack: Bool?
  func dimming(_ profile: Int) -> Int { (profile == 0 ? lightDim : darkDim) ?? 0 }
  var until = Date.distantPast
  var bindings = ["P", "I", "T", "O", "S", "K", "J"]
}
func between(_ now: Int, _ start: Int, _ end: Int) -> Bool {
  start < end ? now >= start && now < end : now >= start || now < end
}
func number(_ s: NSScreen) -> UInt32 {
  (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! NSNumber).uint32Value
}
func identity(_ s: NSScreen) -> String {
  if let id = CGDisplayCreateUUIDFromDisplayID(number(s)) {
    return CFUUIDCreateString(nil, id.takeRetainedValue()) as String
  }
  return String(number(s))
}
func onBattery() -> Bool {
  guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
    let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue()
  else { return false }
  return type as String == "Battery Power"
}
final class Engine: ObservableObject {
  @Published var o: Options {
    didSet {
      UserDefaults.standard.set(try? JSONEncoder().encode(o), forKey: "settings")
      if oldValue.shortcuts != o.shortcuts || oldValue.bindings != o.bindings { register() }
      if o.sound && oldValue.enabled != o.enabled { NSSound(named: "Tink")?.play() }
      refresh()
    }
  }
  @Published var status = ""
  @Published var dark = 0
  @Published var displays = [NSScreen]()
  @Published var conflicts = [String]()
  @Published var preview = false
  @Published var page = 0
  @Published var login = SMAppService.mainApp.status == .enabled
  @Published var message = ""
  @Published var samplingError = false
  var windows = [String: Sheet](), brightness = [UInt32: Int]()
  var hotkeys = [EventHotKeyRef]()
  var show: (() -> Void)?
  var battery = false, ticking = 0, busy = false
  var index: Int { o.selected[dark] }
  var slot: Int { dark * 9 + index }
  init() {
    o =
      UserDefaults.standard.data(forKey: "settings").flatMap {
        try? JSONDecoder().decode(Options.self, from: $0)
      } ?? Options()
    var type = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, ptr in
        var id = EventHotKeyID()
        guard
          GetEventParameter(
            event, UInt32(kEventParamDirectObject), UInt32(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr, id.signature == 0x504c_4546,
          let ptr
        else { return OSStatus(eventNotHandledErr) }
        Unmanaged<Engine>.fromOpaque(ptr).takeUnretainedValue().action(Int(id.id))
        return noErr
      }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), nil)
    register()
    battery = onBattery()
    reset()
    NotificationCenter.default.addObserver(
      forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.reset() }
    for name in [
      NSWorkspace.didActivateApplicationNotification, NSWorkspace.didWakeNotification,
      NSWorkspace.activeSpaceDidChangeNotification,
    ] {
      NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) {
        [weak self] _ in self?.refresh()
      }
    }
    let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
      guard let self else { return }
      self.ticking += 1
      if self.o.battery { self.battery = onBattery() }
      self.refresh()
      if self.o.mode == 4 && self.ticking % 3 == 0 && self.status == "Active" { self.sample() }
    }
    RunLoop.main.add(timer, forMode: .common)
  }
  func register() {
    for h in hotkeys { UnregisterEventHotKey(h) }
    hotkeys = []
    conflicts = []
    guard o.shortcuts else { return }
    for (i, l) in o.bindings.enumerated() {
      var h: EventHotKeyRef?
      let id = EventHotKeyID(signature: 0x504c_4546, id: UInt32(i))
      if RegisterEventHotKey(
        keys[letters.firstIndex(of: l)!], UInt32(cmdKey | optionKey), id,
        GetApplicationEventTarget(), 0, &h) == noErr, let h
      {
        hotkeys.append(h)
      } else {
        conflicts.append(actions[i])
      }
    }
  }
  func action(_ i: Int) {
    switch i {
    case 0: toggle()
    case 1: show?()
    case 2: o.selected[dark] = (index + 1) % 9
    case 3: o.lamp.toggle()
    case 4: snooze(o.until > Date() ? 0 : 5)
    case 5, 6: o.intensity[slot] = min(100, max(0, o.intensity[slot] + (i == 5 ? 5 : -5)))
    default: break
    }
  }
  func toggle() { if o.until > Date() { snooze(0) } else { o.enabled.toggle() } }
  func snooze(_ mins: Int) { o.until = Date().addingTimeInterval(Double(mins * 60)) }
  func reset() {
    windows.values.forEach { $0.close() }
    windows = [:]
    displays = NSScreen.screens
    for s in displays { windows[identity(s)] = Sheet(s) }
    refresh()
  }
  func refresh() {
    let now = Date()
    let cal = Calendar.current
    let time = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
    let evening = !between(time, o.day, o.night)
    let system = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    let base = [system, false, true, evening, system][o.mode] ? 1 : 0
    func profile(_ s: NSScreen) -> Int { o.mode == 4 ? brightness[number(s)] ?? base : base }
    let current = displays.first.map(profile) ?? base
    if dark != current { dark = current }
    let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
    let listed = o.apps[front] != nil
    var state = "Active"
    if !o.enabled {
      state = "Off"
    } else if o.until > now {
      let left = o.until.timeIntervalSince(now)
      state = left < 60 ? "Paused · \(Int(ceil(left)))s" : "Snoozed · \(Int(ceil(left/60))) min"
    } else if o.battery && battery {
      state = "On battery"
    } else if (o.schedule == 1 && !evening) || (o.schedule == 2 && !between(time, o.start, o.end)) {
      state = "Outside schedule"
    } else if (o.policy == 1 && listed) || (o.policy == 2 && !listed) {
      state = "Paused by app rule"
    } else if displays.allSatisfy({ o.disabled.contains(identity($0)) }) {
      state = "No display selected"
    }
    let idle = CGEventSource.secondsSinceLastEventType(
      .combinedSessionState, eventType: CGEventType(rawValue: UInt32.max)!)
    let gallery = preview || (o.art && idle >= Double(o.idle * 60) && state == "Active")
    if gallery { state = "Gallery" }
    if status != state { status = state }
    for (i, s) in displays.enumerated() {
      let id = identity(s)
      guard let w = windows[id], let v = w.contentView as? Surface else { continue }
      if (state != "Active" && !gallery) || o.disabled.contains(id) {
        if w.isVisible { w.orderOut(nil) }
        continue
      }
      let p = profile(s)
      let k = o.selected[p]
      let l = Look(
        paper: k, strength: o.intensity[p * 9 + k],
        lamp: o.lamp && (!o.nightOnly || p == 1) ? o.light : [], source: o.source,
        scene: gallery ? (o.scene + (o.separate ? i : 0)) % scenes.count : -1, frame: o.frame,
        mat: o.mat, dim: o.dimming(p), pureBlack: o.pureBlack ?? false)
      if l != v.look { v.look = l }
      if !w.isVisible {
        let animate = o.fade && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        w.alphaValue = animate ? 0 : 1
        w.orderFrontRegardless()
        if animate { w.animator().alphaValue = 1 }
      }
    }
  }
  func sample() {
    guard !busy else { return }
    guard CGPreflightScreenCaptureAccess() else {
      if !samplingError { samplingError = true }
      return
    }
    busy = true
    Task { @MainActor in
      defer { busy = false }
      do {
        let share = try await SCShareableContent.excludingDesktopWindows(
          false, onScreenWindowsOnly: true)
        let own = share.applications.filter { $0.processID == getpid() }
        for d in share.displays where self.o.mode == 4 && self.status == "Active" {
          guard
            self.displays.contains(where: {
              number($0) == d.displayID && !self.o.disabled.contains(identity($0))
            })
          else { continue }
          let filter = SCContentFilter(display: d, excludingApplications: own, exceptingWindows: [])
          let config = SCStreamConfiguration()
          config.width = 32
          config.height = 32
          config.showsCursor = false
          let img = try await SCScreenshotManager.captureImage(
            contentFilter: filter, configuration: config)
          let ctx = CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
          ctx.interpolationQuality = .high
          ctx.draw(img, in: CGRect(x: 0, y: 0, width: 1, height: 1))
          let rgb = ctx.data!.assumingMemoryBound(to: UInt8.self)
          let mean = (Int(rgb[0]) + 2 * Int(rgb[1]) + Int(rgb[2])) / 4
          if mean < 110 || mean > 145 { self.brightness[d.displayID] = mean < 110 ? 1 : 0 }
        }
        if self.samplingError { self.samplingError = false }
        self.refresh()
      } catch { self.samplingError = true }
    }
  }
}
