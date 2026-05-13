# Brain Dumper

A native iOS app for working parents (and anyone with a noisy brain). Tap once,
spill it all out, let an LLM organize and prioritize the mess.

## What it does (v0)

- **Tap-to-talk capture.** One big button. Tap, speak freely, tap again.
  Live on-device transcription via Apple's Speech framework.
- **Claude does the triage.** The transcript goes to Claude. Claude returns:
  - a short, calm acknowledgement ("reassurance"),
  - a one-paragraph summary,
  - a list of extracted tasks tagged with category, priority, and due hint.
- **Three tabs.**
  - **Today** — top priorities, scannable cards, tap to check off.
  - **Capture** — the record button (default screen).
  - **All Tasks** — everything, grouped by category.
- **Local-only storage.** SwiftData. No backend, no sync. Sharing with a
  spouse is planned for v2.

## Build & run

Requirements:

- macOS with Xcode 15.0+
- iOS 17.0+ device or simulator
- An Anthropic API key (https://console.anthropic.com)

Steps:

1. Open `BrainDumper.xcodeproj` in Xcode.
2. Select an iOS 17+ simulator or your iPhone as the run destination.
3. Build & run (⌘R).
4. On first launch, tap the gear icon → paste your Anthropic API key.
5. Tap the big mic button on the Capture tab. Talk. Tap again. Wait a beat.
   Tasks land in **Today** and **All Tasks**.

> If the project file fails to open (hand-written `.pbxproj` files are fragile),
> the safest fallback is:
> 1. In Xcode, **File → New → Project → iOS App** (SwiftUI, SwiftData, name it
>    `BrainDumper`).
> 2. Delete the auto-generated `ContentView.swift` and `Item.swift`.
> 3. Drag the contents of the `BrainDumper/` folder from this repo into the
>    project navigator ("Copy items if needed" off).
> 4. In target settings → Info, add usage descriptions:
>    - `NSMicrophoneUsageDescription`: "Used to record your brain dumps."
>    - `NSSpeechRecognitionUsageDescription`: "Used to transcribe your dumps."
> 5. Run.

## Architecture

```
BrainDumper/
├── BrainDumperApp.swift      # @main, SwiftData ModelContainer
├── ContentView.swift          # TabView (Today / Capture / All Tasks)
├── Models/
│   └── Models.swift           # Dump + BrainTask + Priority (SwiftData)
├── Services/
│   ├── SpeechRecognizer.swift # Apple Speech framework wrapper
│   ├── ClaudeService.swift    # Anthropic API client, JSON triage prompt
│   └── DumpProcessor.swift    # Orchestrates: dump → Claude → SwiftData
├── Views/
│   ├── CaptureView.swift      # Big record button + text fallback
│   ├── TodayView.swift        # Top priorities, card layout
│   ├── TasksView.swift        # All tasks grouped by category
│   └── SettingsView.swift     # API key entry
└── Assets.xcassets
```

## Honest caveats

- This was scaffolded on Linux, so it has **not been compiled or run**.
  Expect at least one small fix when you first open it in Xcode. The
  Swift logic is straightforward; the friction (if any) will be in the
  Xcode project file.
- API key lives in `UserDefaults` for now. Move it to Keychain before
  sharing the build with anyone else (TODO).
- No backend, no sync, no auth. Adding any of those is a v2 conversation.

## Likely next steps

1. Polish the record button (haptics, waveform, background recording).
2. Move the API key to Keychain.
3. Per-task editing screen (rename, change priority, add notes).
4. Smart "Today" view that respects due dates, not just priority.
5. Push notifications for urgent tasks the user hasn't acted on.
6. Shared lists with spouse (CloudKit or a small backend).
