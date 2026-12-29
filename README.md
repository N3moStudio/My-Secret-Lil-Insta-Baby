# My-Secret-Lil-Insta-Baby

A small, self-contained iOS tweak that hides a second Instagram ("IG #2") behind a fake iOS Notes screen. IG #2 is a sideloaded copy of Instagram signed with a different bundle ID, so it can sit next to the real App Store Instagram. When IG #2 opens, it shows Notes instead of Instagram.

**Full build, inject, sign, and install steps are in [fake-cover-tweak/README.md](fake-cover-tweak/README.md).**

## What it does

- Shows a convincing iOS Notes screen on launch: Folders button, yellow compose button, search bar, Today and Previous 7 Days sections, and note cells with title, snippet, and date.
- No lock screen, PIN pad, or hint that anything is hidden.
- Triple-tap the "Notes" title, or press and hold the top-right corner of the navigation bar for 1.2 seconds, to reveal the real Instagram.
- Shake the phone or leave the app: the Notes cover comes back immediately, and the app-switcher preview shows Notes, not Instagram.
- The cover is an overlay window just below the status bar, so the real status bar stays visible like in Notes, and Instagram's own screens cannot cover or dismiss it.
- The injected `FakeCover.dylib` is plain arm64 and links no CydiaSubstrate or other third-party hooking library, so it loads on a stock, non-jailbroken iPhone signed with a development certificate.

## Repository layout

| Path | What it is |
| --- | --- |
| [fake-cover-tweak/](fake-cover-tweak/) | Theos tweak `FakeCover`: `Tweak.x`, `FakeNotesViewController.h/.m`, `Makefile`, `control`, `FakeCover.plist`, `inject.sh`, and the detailed guide |
| [simulator-host/](simulator-host/) | Minimal UIKit host app and XCUITest target that CI uses to test the Notes UI and both secret unlock gestures on an iOS Simulator |
| [.github/workflows/ci.yml](.github/workflows/ci.yml) | GitHub Actions: builds the tweak with Theos and runs the Simulator UI tests on macOS |

## Quick start

```sh
cd fake-cover-tweak
make package                                               # builds .theos/obj/FakeCover.dylib
bash inject.sh Instagram.ipa .theos/obj/FakeCover.dylib    # writes Instagram2-modded.ipa
```

Then sign `Instagram2-modded.ipa` (for example with FlareStore) using a custom bundle ID like `com.yourname.ig2` and a display name like "Notes". Signing must be the last step. See [fake-cover-tweak/README.md](fake-cover-tweak/README.md) for prerequisites (including using a decrypted IPA) and the full test checklist.

## Continuous integration

Two jobs run on `macos-latest`:

1. **build-tweak** installs Theos and `ldid`, shell-checks `inject.sh`, runs `make package` in `fake-cover-tweak/`, and fails if `.theos/obj/FakeCover.dylib` is missing, is not arm64, has a rootless install name, or links against a jailbreak hooking library. It uploads the dylib as the `FakeCover-dylib` artifact.
2. **test-notes-ui** generates `simulator-host/FakeNotesHost.xcodeproj` with XcodeGen, picks an available iPhone simulator from `xcrun simctl list devices available`, and runs the XCUITests: the cover shows the fake notes, a triple-tap on the title unlocks, and a 1.2 s hold in the top-right corner unlocks. The `.xcresult` bundle and test screenshots are uploaded as artifacts.

CI cannot download, inject, or sign Instagram. It only proves that the tweak compiles into a clean dylib and that the Notes UI and unlock gestures behave as intended.

## Notes and limits

- Never commit IPAs, certificates, provisioning profiles, Apple IDs, passwords, or tokens. `.gitignore` excludes them.
- Location spoofing is not part of this project.
- This is not affiliated with Instagram or Meta. Use it only on your own device and accounts, and test on an alt account first.
