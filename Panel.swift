import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

let green = Color(nsColor: ink(0x235e4b))
struct Landscape: NSViewRepresentable {
  let scene: Int
  func makeNSView(context: Context) -> Surface { Surface() }
  func updateNSView(_ view: Surface, context: Context) {
    view.look = Look(paper: 0, strength: 30, lamp: [], source: 0, scene: scene, frame: 0, mat: 0)
  }
}
struct Panel: View {
  @ObservedObject var e: Engine
  let tabs = ["Paper", "Lamp", "Gallery", "Rules", "Keys", "Guide"]
  let icons = ["square.stack", "lamp.desk", "photo", "slider.horizontal.3", "keyboard", "book"]
  var body: some View {
    VStack(spacing: 0) {
      HStack {
        Image(systemName: "leaf.fill").font(.title2).foregroundStyle(green)
        Text("Paperleaf").font(.system(size: 24, weight: .semibold, design: .serif))
        Spacer()
        Text(e.status).font(.callout.weight(.medium)).foregroundStyle(green)
        Toggle("Effect", isOn: $e.o.enabled).labelsHidden().help("Enable the overlay")
      }.padding(.horizontal, 20).padding(.vertical, 14)
      HStack(spacing: 3) {
        ForEach(tabs.indices, id: \.self) { i in
          Button {
            e.page = i
          } label: {
            VStack(spacing: 5) {
              Image(systemName: icons[i]).font(.system(size: 16)).frame(height: 19)
              Text(tabs[i]).font(.system(size: 11, weight: .medium))
            }.frame(maxWidth: .infinity).padding(.vertical, 8)
              .background(e.page == i ? green : Color.clear, in: RoundedRectangle(cornerRadius: 10))
              .foregroundStyle(e.page == i ? .white : green)
          }.buttonStyle(.plain)
        }
      }.padding(.horizontal, 14).padding(.bottom, 10)
      Divider()
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          switch e.page {
          case 0: paper
          case 1: lamp
          case 2: gallery
          case 3: rules
          case 4: hotkeys
          default: guide
          }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
      }.id(e.page)
      Divider()
      HStack {
        if e.o.until > Date() {
          Button("Resume") { e.snooze(0) }
        } else {
          Menu("Snooze") {
            ForEach([1, 5, 10, 15, 30, 60], id: \.self) { m in
              Button("\(m) minutes") { e.snooze(m) }
            }
          }.frame(width: 98).disabled(!e.o.enabled)
        }
        if e.status == "Active" {
          Button {
            e.o.until = Date().addingTimeInterval(20)
            NSApp.keyWindow?.orderOut(nil)
          } label: {
            Label("Clear 20s", systemImage: "camera")
          }
          .help(
            "Hide the panel and overlay for 20 seconds, then use your usual screenshot shortcut.")
        }
        Spacer()
        Button("Hide") { NSApp.keyWindow?.orderOut(nil) }.keyboardShortcut(.cancelAction)
        Button("Quit") { NSApp.terminate(nil) }.keyboardShortcut("q")
      }.padding(14)
    }.frame(width: 414, height: 620).background(Color(nsColor: ink(0xf7f5ed)))
      .toggleStyle(.switch).controlSize(.small).tint(green).preferredColorScheme(.light)
  }
  func title(_ s: String) -> some View {
    Text(s).font(.system(size: 19, weight: .semibold, design: .serif)).foregroundStyle(green)
  }
  func note(_ s: String) -> some View {
    Text(s).font(.system(size: 12)).lineSpacing(3).foregroundStyle(.secondary).fixedSize(
      horizontal: false, vertical: true)
  }
  func pick(_ name: String, _ b: Binding<Int>, _ options: [String]) -> some View {
    Picker(name, selection: b) {
      ForEach(options.indices, id: \.self) { i in Text(options[i]).tag(i) }
    }
  }
  func slider(_ label: String, _ b: Binding<Int>, max: Int = 100) -> some View {
    VStack(spacing: 3) {
      HStack {
        Text(label).fontWeight(.medium)
        Spacer()
        Text("\(b.wrappedValue)%").monospacedDigit()
      }
      Slider(
        value: Binding(
          get: { Double(b.wrappedValue) }, set: { b.wrappedValue = Int($0.rounded()) }),
        in: 0...Double(max)
      ).accessibilityLabel(label)
    }
  }
  func clock(_ label: String, _ b: Binding<Int>) -> some View {
    DatePicker(
      label,
      selection: Binding(
        get: {
          Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(b.wrappedValue * 60))
        },
        set: { d in
          b.wrappedValue =
            Calendar.current.component(.hour, from: d) * 60
            + Calendar.current.component(.minute, from: d)
        }), displayedComponents: .hourAndMinute)
  }
  var paper: some View {
    Group {
      HStack {
        title(papers[e.index])
        Text(e.dark == 0 ? "LIGHT" : "DARK").font(.caption.bold()).foregroundStyle(.secondary)
        Spacer()
        Button(e.o.pins.contains(e.index) ? "Unpin" : "Pin favorite") {
          let k = e.index
          if e.o.pins.contains(k) { e.o.pins.removeAll { $0 == k } } else { e.o.pins.append(k) }
        }.disabled(e.o.pins.count >= 4 && !e.o.pins.contains(e.index))
      }
      Picker(
        "Shadows", selection: Binding(get: { e.o.pureBlack ?? false }, set: { e.o.pureBlack = $0 })
      ) {
        Text("Balanced").tag(false)
        Text("Pure black").tag(true)
      }.pickerStyle(.segmented).help("Applies to both light and dark profiles")
      slider("Grain intensity", $e.o.intensity[e.slot])
      slider(
        "Extra dimming",
        Binding(
          get: { e.o.dimming(e.dark) },
          set: { amount in
            if e.dark == 0 { e.o.lightDim = amount } else { e.o.darkDim = amount }
          }), max: 20)
      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10
      ) {
        ForEach(e.o.pins + papers.indices.filter { !e.o.pins.contains($0) }, id: \.self) { i in
          Button {
            e.o.selected[e.dark] = i
          } label: {
            ZStack(alignment: .bottomLeading) {
              Image(nsImage: Grain.tiles[i]).resizable(resizingMode: .tile).opacity(0.54)
              HStack {
                Text(papers[i]).fontWeight(.medium)
                Spacer()
                if e.o.pins.contains(i) { Image(systemName: "pin.fill").font(.caption) }
              }.padding(7).background(e.index == i ? green : Color.white.opacity(0.83))
                .foregroundStyle(e.index == i ? .white : green)
            }.frame(height: 54).clipShape(RoundedRectangle(cornerRadius: 10))
              .overlay(
                RoundedRectangle(cornerRadius: 10).stroke(
                  e.index == i ? green : Color.black.opacity(0.12), lineWidth: e.index == i ? 2 : 1)
              )
          }.buttonStyle(.plain)
        }
      }
      pick(
        "Profile", $e.o.mode,
        ["Follow macOS", "Light", "Dark", "Day and night", "Screen brightness"])
      if e.o.mode == 4 {
        note(
          "Every 3 seconds Paperleaf reads a tiny image of each enabled display to estimate brightness. Images stay in memory and are discarded. Controls edit the primary display’s profile."
        )
        if !CGPreflightScreenCaptureAccess() || e.samplingError {
          note(
            "Using macOS appearance until capture is available. You may need to reopen Paperleaf.")
          Button("Request Screen Recording access") { _ = CGRequestScreenCaptureAccess() }
        }
      } else {
        note(
          (e.o.pureBlack ?? false)
            ? "Black stays solid. Grain is strongest on bright areas. Turn off Lamp to keep black pure."
            : "Balanced keeps a faint texture in shadows. Extra dimming changes the shade independently."
        )
      }
    }
  }
  var lamp: some View {
    Group {
      HStack {
        title("Desk lamp")
        Spacer()
        Toggle("Lamp", isOn: $e.o.lamp).labelsHidden()
      }
      note(
        "Add a pool of light and shade the edges. The lamp changes colors, so turn it off for photo work."
      )
      LazyVGrid(columns: [GridItem(), GridItem(), GridItem()]) {
        ForEach(moods.indices, id: \.self) { i in
          Button {
            e.o.light = presets[i]
          } label: {
            Text(moods[i]).fontWeight(.medium).foregroundColor(.white).frame(
              maxWidth: .infinity, minHeight: 46
            )
            .background(
              LinearGradient(
                colors: [
                  Color(
                    nsColor: ink([0xbf7532, 0xb64d28, 0x4f70ac, 0x837365, 0xca755b, 0x35788b][i])),
                  .black.opacity(0.85),
                ], startPoint: .topLeading, endPoint: .bottomTrailing),
              in: RoundedRectangle(cornerRadius: 10))
          }.buttonStyle(.plain)
        }
      }
      pick("Light source", $e.o.source, ["Upper left", "Left", "Top", "Right", "Upper right"])
      slider("Warmth", $e.o.light[0])
      slider("Spread", $e.o.light[1])
      slider("Edge dimming", $e.o.light[2])
      Toggle("Only for the dark profile", isOn: $e.o.nightOnly)
    }
  }
  var gallery: some View {
    Group {
      Landscape(scene: e.o.scene).frame(height: 148).clipShape(RoundedRectangle(cornerRadius: 10))
      pick("Landscape", $e.o.scene, scenes)
      pick("Frame", $e.o.frame, ["Walnut", "Oak", "Charcoal"])
      slider("Mat width", $e.o.mat, max: 15)
      Toggle("Vary artwork across displays", isOn: $e.o.separate)
      Toggle("Show after \(e.o.idle) minutes idle", isOn: $e.o.art)
      Stepper("Idle time · \(e.o.idle) min", value: $e.o.idle, in: 1...60)
      Button("Preview for 4 seconds") {
        e.preview = true
        e.refresh()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
          e.preview = false
          e.refresh()
        }
      }.disabled(e.preview)
      note(
        "Move the pointer to end idle art. This is decorative and clicks pass through. It never locks your Mac or changes sleep settings."
      )
    }
  }
  var rules: some View {
    Group {
      title("Timing")
      HStack {
        clock("Day", $e.o.day)
        Spacer()
        clock("Night", $e.o.night)
      }
      pick("Run", $e.o.schedule, ["All day", "Night only", "Custom hours"])
      if e.o.schedule == 2 {
        HStack {
          clock("From", $e.o.start)
          Spacer()
          clock("To", $e.o.end)
        }
      }
      Toggle("Pause on battery", isOn: $e.o.battery)
      Divider()
      title("Displays")
      ForEach(e.displays, id: \.self) { s in
        let id = identity(s)
        Toggle(
          s.localizedName,
          isOn: Binding(
            get: { !e.o.disabled.contains(id) },
            set: { v in
              if v { e.o.disabled.removeAll { $0 == id } } else { e.o.disabled.append(id) }
            }))
      }
      Divider()
      title("App exceptions")
      pick(
        "When focused", $e.o.policy,
        ["Ignore list", "Pause in listed apps", "Only run in listed apps"])
      ForEach(e.o.apps.keys.sorted(), id: \.self) { id in
        HStack {
          Text(e.o.apps[id] ?? id)
          Spacer()
          Button("Remove") { e.o.apps.removeValue(forKey: id) }
        }
      }
      Button("Add applications…") {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        if panel.runModal() == .OK {
          for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier {
              e.o.apps[id] = url.deletingPathExtension().lastPathComponent
            }
          }
        }
      }
      note(
        "The frontmost app sets the rule across all displays. Add editors here for color-sensitive work."
      )
      Divider()
      title("General")
      Toggle("Fade in", isOn: $e.o.fade)
      Toggle("Play a sound on toggle", isOn: $e.o.sound)
      Toggle(
        "Launch at login",
        isOn: Binding(
          get: { e.login },
          set: { v in
            do {
              if v {
                try SMAppService.mainApp.register()
              } else {
                try SMAppService.mainApp.unregister()
              }
              e.login = SMAppService.mainApp.status == .enabled
              e.message = v && !e.login ? "Allow Paperleaf in System Settings → Login Items." : ""
            } catch { e.message = error.localizedDescription }
          }))
      if !e.message.isEmpty { note(e.message) }
    }
  }
  var hotkeys: some View {
    Group {
      title("Global shortcuts")
      Toggle("Use keyboard shortcuts", isOn: $e.o.shortcuts)
      ForEach(actions.indices, id: \.self) { i in
        HStack {
          Text(actions[i])
          Spacer()
          Text("⌥  ⌘")
          Picker("", selection: $e.o.bindings[i]) { ForEach(letters, id: \.self) { Text($0) } }
            .labelsHidden().frame(width: 64)
        }
      }
      if !e.conflicts.isEmpty {
        Text("Unavailable shortcuts — " + e.conflicts.joined(separator: ", ")).foregroundStyle(.red)
      }
      note("Choose a different letter for each action. Shortcuts work while other apps are active.")
    }
  }
  var guide: some View {
    Group {
      title("What the paper does")
      note(
        "Balanced uses soft fibers with a small amount of reflected light simulated in shadows. Pure black only darkens pixels, so grain disappears on black. Shadows applies to both profiles. Lamp can add light in either mode."
      )
      title("Comfort and limits")
      note(
        "Some people prefer softer contrast. Software cannot block room reflections, restore blinking or prevent eye disease. A physical film works differently. Take regular breaks, blink and position lights away from the screen."
      )
      Link(
        "Computer vision guidance · University of Iowa",
        destination: URL(string: "https://uihc.org/health-topics/computer-vision-syndrome")!)
      title("Privacy and color")
      note(
        "Paperleaf stores settings on this Mac. It has no analytics or account. Only the optional brightness profile samples pixels. The overlay passes clicks through and can appear in screenshots and screen sharing. Click Clear 20s before a screenshot, or Snooze for longer."
      )
      note(
        "Hide keeps the effect running. Click the menu-bar leaf to reopen. Right-click it to toggle the effect. Quit removes all layers."
      )
    }
  }
}
