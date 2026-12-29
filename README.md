# My-Secret-Lil-Insta-Baby

A small, self-contained iOS tweak that hides a second Instagram ("IG #2") behind a functional, Liquid Glass style Apple Notes lookalike. IG #2 is a sideloaded copy of Instagram signed with a different bundle ID, so it can sit next to the real App Store Instagram. When IG #2 opens, it shows Notes instead of Instagram.

**Full build, inject, sign, and install steps are in [fake-cover-tweak/README.md](fake-cover-tweak/README.md).**

## What it does

- Shows a real, usable Notes app as the cover: large "Notes" title, floating glass compose button, glass search capsule, filter chips (All / Pinned / Photos / Checklists), PINNED and NOTES sections, swipe actions (Delete / Share / Pin), and a floating bottom glass toolbar ("Folders", note count, "...").
- Note editor: title, timestamp, body, editable checklists with check circles, photo attachments (photo library and camera), formatting popover (insert bullet line or checklist item), pin, share, delete.
- Folders + Settings sheet: plain folder rows with counts, New Folder, drill into a folder with a "Folders" back button, and the secret trigger settings. Settings is only reachable inside the Folders sheet.
- Design: Apple's Liquid Glass on iOS 26 (`.glassEffect`), with an iOS 17-25 fallback using `.ultraThinMaterial` plus a bright top-edge stroke. Light and dark mode, reduced transparency and increased contrast support, spring motion and touch-down press feedback.
- Real local data: notes are saved with SwiftData in a dedicated `FakeCoverNotes` store; the unlock phrase lives in the iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`), never in plain preferences. Five sample notes are seeded once so the first launch looks used.
- No lock screen, PIN pad, or hint on the Notes screens that anything is hidden.

## Unlock (how to reveal Instagram)

**No typing needed.** Two quick unlocks always work on the cover: triple-tap the "Notes" title, **or** press and hold the top-right compose (pencil) button for 1.2 seconds. Nothing has to be set up first.

Shake the phone or leave the app, and the Notes cover comes back immediately; the app-switcher preview shows Notes. So every time the cover returns (reopened app, or back from another app), use triple-tap or the 1.2 s hold again.

**Optional secret trigger** (off by default: until you set a phrase, typing does nothing). Open Folders > Settings and enter an unlock phrase of at least 3 characters, then type that phrase in the title or body of any open note in the editor. "Phrase only" (the default mode) unlocks as soon as the phrase appears. "Phrase + gesture" and "Gesture only" use a silent confirmation gesture instead (tap date, double-tap title, long-press date, 5-tap header; it fires only when it matches the gesture picked in Settings). Other options: Contains or Exact note, case-sensitive toggle, "Erase phrase on unlock" (removes the typed phrase from the note), success haptic. The phrase lives in the iOS Keychain, and Settings is only reachable through Folders > Settings.

The cover is an overlay window just below the status bar, so the real status bar stays visible like in Notes, and Instagram's own screens cannot cover or dismiss it. The injected `FakeCover.dylib` is plain arm64 and links no CydiaSubstrate or other third-party hooking library, so it loads on a stock, non-jailbroken iPhone signed with a development certificate.

## Repository layout

| Path | What it is |
| --- | --- |
| [fake-cover-tweak/](fake-cover-tweak/) | Theos tweak `FakeCover`: `Tweak.x`, the shared SwiftUI cover in `NotesUI/`, `Makefile`, `control`, `FakeCover.plist`, `inject.sh`, and the detailed guide |
| [fake-cover-tweak/NotesUI/](fake-cover-tweak/NotesUI/) | SwiftUI Notes UI: GlassSurface design tokens, SwiftData models, Keychain trigger store, SecretGestureEngine, list, editor, Folders + Settings, SwiftData container and ObjC bridge |
| [simulator-host/](simulator-host/) | SwiftUI simulator host app (`FakeNotesHost`) that compiles the same `NotesUI/` sources, plus XCUITests and screenshots |
| [.github/workflows/ci.yml](.github/workflows/ci.yml) | GitHub Actions: builds the tweak with Theos (Swift + Logos) and runs the simulator UI tests on macOS |

## Quick start

```sh
cd fake-cover-tweak
make package                                               # builds .theos/obj/FakeCover.dylib
bash inject.sh Instagram.ipa .theos/obj/FakeCover.dylib    # writes Instagram2-modded.ipa
```

Then sign `Instagram2-modded.ipa` (for example with FlareStore) using a custom bundle ID like `com.yourname.ig2` and a display name like "Notes". Signing must be the last step. See [fake-cover-tweak/README.md](fake-cover-tweak/README.md) for prerequisites (including a decrypted IPA and Xcode 26 for Liquid Glass) and the full test checklist.

## Continuous integration

Two jobs run on `macos-latest`, one after the other:

1. **build-tweak** installs Theos and `ldid`, shell-checks `inject.sh`, runs `make package` in `fake-cover-tweak/`, and fails if `.theos/obj/FakeCover.dylib` is missing, is not arm64, has a rootless install name, or depends on a jailbreak hooking library. It uploads the dylib as the `FakeCover-dylib` artifact and the `.deb` as `FakeCover-deb`.
2. **test-notes-ui** runs after `build-tweak` ends (`needs: build-tweak`; it still runs when the build fails, but not when the run is cancelled). The account can run only one macOS job at a time and a job queued for 15 minutes is cancelled, so serializing the jobs keeps the dylib build from being cancelled in the queue. This job generates `simulator-host/FakeNotesHost.xcodeproj` with XcodeGen, picks an available iPhone simulator from `xcrun simctl list devices available`, and runs the XCUITests: the glass Notes list with seeded notes and filters, composing and deleting a note in the editor, Folders drill-in and Settings, triple-tap title unlock, 1.2 s corner-hold unlock, and typing the secret phrase to unlock. It uploads the `.xcresult` bundle (`FakeNotesUITests-xcresult`) and named screenshots (`FakeNotesUITests-screenshots`).

CI cannot download, inject, or sign Instagram. It only proves that the tweak compiles into a clean dylib and that the shared Notes UI and every unlock path behave as intended.

## Notes and limits

- The cover UI needs iOS 17 or newer (SwiftData and Observation). Liquid Glass needs iOS 26; iOS 17-25 uses the material fallback. The host app must be built with Xcode 26 (iOS 26 SDK) because `.glassEffect` is compiled behind an availability check.
- A standalone Notes app cannot change Instagram's launch screen. Presenting this UI inside Instagram is done by the injected dylib (a modified, re-signed IPA), not by a jailbreak tweak. No private APIs, background stealth, credential capture, or data exfiltration are used.
- Never commit IPAs, certificates, provisioning profiles, Apple IDs, passwords, or tokens. `.gitignore` excludes them.
- Location spoofing is not part of this project.
- This is not affiliated with Instagram or Meta. Use it only on your own device and accounts, and test on an alt account first.
