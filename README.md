<p align="center"><img src="docs/icon.png" width="96" alt="Paperleaf app icon"></p>

# Paperleaf · A paper texture for your Mac screen

Paperleaf is a free, open-source macOS menu bar app that lays a fine paper grain over your desktop. Soften bright pages while reading, add warm desk lighting at night, or keep a second display clear for photo editing. Your mouse and keyboard work normally through the overlay.

**[Download Paperleaf for Mac](https://github.com/iambishwaa/Paperleaf/releases/latest/download/Paperleaf-universal.zip)** · [Verify the download](release/VERIFY.md) · [Build from source](#build-from-source)

macOS 14 or later · Apple silicon and Intel · MIT license · No account, ads or subscription

<p align="center">
  <img src="docs/paper.png" width="32%" alt="Nine paper textures and an intensity slider set to 32 percent">
  <img src="docs/lamp.png" width="32%" alt="Desk Lamp presets and controls for warmth, spread and dimming">
  <img src="docs/gallery.png" width="32%" alt="Tea hills artwork with a walnut frame and idle timer">
</p>

## Install and try it

1. Download **Paperleaf-universal.zip** from [Releases](https://github.com/iambishwaa/Paperleaf/releases/latest). The source code archives are for building the app yourself.
2. [Check the signature](release/VERIFY.md), unzip the archive, then drag **Paperleaf.app** into Applications and open it.
3. Click the **leaf in the menu bar**. Choose **Pulp** for a fine grain or **Linen** for a visible weave. Start with **Grain intensity** around 25% and **Extra dimming** at 0%. Adjust while reading a familiar page.
4. Right-click the leaf to compare the effect on and off. **Hide** closes the controls and keeps the effect running. **Quit** removes the overlay.

> **First launch** — Paperleaf is ad-hoc signed and has no Apple notarization. macOS may block the downloaded app. If you trust the release and have verified it, follow [Apple’s guidance for opening a specific app](https://support.apple.com/en-us/102445). You can also build it locally.

## Make it fit your day

| I want to… | Where to go |
| --- | --- |
| Switch textures with light and dark mode | In **Paper**, select **Light** and choose a texture, then do the same for **Dark**. Return to **Follow macOS**. Each profile remembers the strength of each texture. |
| Keep favorite papers handy | Select a texture and choose **Pin favorite**. Four are pinned initially. Unpin one to make room. |
| Read at night | In **Lamp**, choose one of six presets. Adjust the light source, warmth, spread and edge dimming. Enable **Only for the dark profile** if desired. |
| Set my own hours | Set **Day** and **Night** in **Rules**, then select **Day and night** in **Paper**. **Rules → Run** separately controls when the effect is enabled, including overnight hours. |
| Keep colors accurate in an editor | In **Rules**, add the editor and choose **Pause in listed apps**. The frontmost app controls all enabled displays. To keep one monitor clear permanently, deselect it under **Displays**. |
| Take a screenshot or share my screen | Click **Clear 20s** while active to hide the panel and both effects, then use your normal screenshot shortcut. For longer captures choose **Snooze** for 1–60 minutes. Other captures can include the overlay. |
| Save battery or launch at login | Scroll through **Rules** to enable either option. Both start off. |
| Show art while idle | Pick a landscape, frame, mat width and idle time in **Gallery**. Move the pointer and wait for the art to clear before clicking. Clicks pass through, and the gallery does not lock your Mac. |

## Keyboard shortcuts

Enable shortcuts in **Keys**. They work across apps. Change the letter if another app already uses a combination.

| Shortcut | Action |
| --- | --- |
| ⌥ ⌘ P | Toggle the effect or resume from snooze |
| ⌥ ⌘ I | Show or hide controls |
| ⌥ ⌘ T | Cycle through all nine textures |
| ⌥ ⌘ O | Toggle Desk Lamp |
| ⌥ ⌘ S | Snooze for five minutes or resume |
| ⌥ ⌘ K / J | Increase / decrease intensity by five percentage points |

## How it works and what it can see

Paperleaf draws a transparent, click-through window on each selected display. **Balanced** uses small highlights on the grain peaks and shading in the valleys. This keeps texture visible on dark pages with a small increase in average brightness on pure black. **Pure black** only darkens pixels, so solid black stays flat. The Shadows setting applies to both profiles. The renderer samples the texture at the backing resolution of each display. Extra dimming adds a uniform 0–20% shade, saved separately for the light and dark profiles. The optional lamp adds a separate color gradient that can brighten shadows. Use Pure black with the lamp off to preserve black.

**The default profile works without Screen Recording permission.** Settings and app rules stay on your Mac. Paperleaf has no analytics or cloud service.

The optional **Screen brightness** profile uses ScreenCaptureKit to estimate whether each display is showing light or dark content. It requests Screen Recording access and samples a 32 × 32 image per enabled display every three seconds while active. Images are processed in memory and discarded. The controls edit the primary display’s active profile. Choose another profile to stop sampling.

Paperleaf is a visual preference tool. It cannot remove reflections from the glass or prevent eye disease. Reduce intensity if letters become harder to read. [University of Iowa Health Care](https://uihc.org/health-topics/computer-vision-syndrome) offers practical advice on breaks, blinking and lighting.

## Build from source

Use a Mac with current Xcode Command Line Tools. Run `xcode-select --install` if needed. There are no third-party dependencies.

```sh
git clone https://github.com/iambishwaa/Paperleaf.git
cd Paperleaf
./build.sh
open Paperleaf.app
```

- `./build.sh --universal` builds for Apple silicon and Intel.
- `./build.sh --test` briefly shows test overlays, checks drawing, input flags, schedules and preferences, and renders six panel screenshots in `previews/`. Run it in a logged-in desktop session.

Start with [Surface.swift](Surface.swift) for textures and lighting, [Engine.swift](Engine.swift) for schedules and display rules, [Panel.swift](Panel.swift) for the SwiftUI controls, and [main.swift](main.swift) for the menu bar and tests.

## Troubleshooting

- **No Dock icon?** Look for the leaf in the menu bar. Opening Paperleaf again brings back the panel.
- **No visible texture?** Read the status beside the main switch. Check the schedule, battery setting, selected displays, app rules and intensity.
- **A full-screen window looks different?** Some full-screen spaces and protected system windows may cover the overlay.
- **Removing Paperleaf?** Disable launch at login in Rules, quit, then move the app to Trash.

[Report an issue](https://github.com/iambishwaa/Paperleaf/issues/new) with your macOS version, Mac model, display setup and steps to reproduce. Review screenshots for private information before attaching them.

## Credits and license

Created by **Bishwaa Adhikarii**. Inspired by [Paperman](https://paperman.cc/), Paperleaf is an independent implementation with original textures and landscapes.

Released under the [MIT License](LICENSE).
