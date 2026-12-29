# Fake Cover Tweak - Instagram #2 behind a Notes screen

A lightweight, self-contained iOS tweak that hides a sideloaded second Instagram ("IG #2") behind a fake iOS Notes screen. IG #2 is a copy of Instagram signed with a DIFFERENT bundle ID, so it can live next to the real App Store Instagram.

When IG #2 launches, it shows a normal-looking Notes screen. Triple-tap the "Notes" title, or press and hold the top-right corner of the navigation bar for 1.2 seconds, to reveal Instagram. Shake the phone or leave the app and the Notes cover comes back.

I cannot download Instagram for you or sign with your certificate. You supply a decrypted IPA and sign the finished file with FlareStore/SideStore.

## How the cover works

- `FakeCover.dylib` is injected into the Instagram executable and loaded from `@executable_path/FakeCover.dylib` before signing.
- The cover is its own overlay `UIWindow` at a level just below the status bar. It sits above Instagram's windows, so Instagram modals or screen swaps cannot hide it, while the real status bar stays visible above the cover, like in Notes.
- The window's root is a `UINavigationController` whose root is `FakeNotesViewController`.
- On launch (after ~0.25 s) the cover appears. It comes back immediately when the app resigns active (app switcher, home, lock, Control Center) or enters the background, so the app-switcher preview shows Notes. Shaking the phone also brings the cover back.
- A triple-tap on the "Notes" title, or a 1.2 s hold in the right-hand 90 pt of the navigation bar, hides the cover and reveals Instagram. There is no lock screen, PIN pad, or hint that something is hidden.
- The dylib is plain `arm64`, uses only UIKit and the Objective-C runtime, and does **not** link CydiaSubstrate or any other jailbreak hooking library, because those do not exist on a normal sideloaded iPhone. Logos is used only for the `%ctor` entry point.

## 1. Build the dylib

Requires macOS with Xcode (or Linux with a Theos toolchain) and [Theos](https://theos.dev). On macOS:

```sh
brew install ldid xz
git clone --recursive https://github.com/theos/theos.git ~/theos
export THEOS=~/theos
cd fake-cover-tweak
make package
```

Outputs:

- `fake-cover-tweak/.theos/obj/FakeCover.dylib` - the plain arm64 dylib to inject.
- `fake-cover-tweak/packages/com.n3mostudio.fakecover_1.0.0_iphoneos-arm64.deb` - only a build artifact; you do not install this. It exists because `make package` verifies the full Theos stage and packaging path.

Makefile settings that matter:

| Setting | Value | Why |
| --- | --- | --- |
| `TARGET` | `iphone:clang:latest:15.0` | iOS 15+ SDK, deployment target 15.0 |
| `ARCHS` | `arm64` | Matches sideloaded App Store Instagram binaries; plain arm64, no arm64e slice |
| `THEOS_PACKAGE_SCHEME` | not set | No rootless `/var/jb` prefix; the dylib is a plain sideload-injected dylib |
| `FakeCover_CFLAGS` | `-fobjc-arc -Wall` | The fake Notes UI is ARC |

`make package` needs `FakeCover.plist` (filter, for Theos staging) and `control` (package metadata). Both are in this folder. Prefer not to build by hand? The GitHub Actions `build-tweak` job builds the same way and uploads the dylib as the `FakeCover-dylib` artifact.

`inject.sh` needs either `optool` or `insert_dylib` installed (`brew install optool`, or build [Tyilo/insert_dylib](https://github.com/Tyilo/insert_dylib)).

## 2. Get a second Instagram that does not overwrite your real one

A second copy only coexists if its bundle ID differs.

- Real IG (App Store): original bundle ID, untouched.
- IG #2: sign the IPA with a bundle ID such as `com.yourname.ig2`.
- Use a display name like "Notes" and a Notes-style icon if your signer lets you.

If your signer has a "custom bundle ID" field, use it there. Otherwise edit Info.plist **before** signing (this must be a decrypted IPA; an encrypted App Store IPA will not run after re-signing, even with the tweak injected):

```sh
plutil -replace CFBundleIdentifier -string com.yourname.ig2 Payload/Instagram.app/Info.plist
plutil -replace CFBundleDisplayName -string Notes Payload/Instagram.app/Info.plist
```

On Windows, use a plist editor or PlistBuddy on a Mac. Do this BEFORE signing. Never edit after signing, it breaks the signature.

## 3. Inject into the IPA BEFORE signing

```sh
cd fake-cover-tweak
bash inject.sh Instagram.ipa .theos/obj/FakeCover.dylib
```

(Or `chmod +x inject.sh` once and run `./inject.sh Instagram.ipa .theos/obj/FakeCover.dylib`.)

This unpacks the IPA, copies `FakeCover.dylib` into `Payload/Instagram.app/`, adds an `LC_LOAD_DYLIB` entry for `@executable_path/FakeCover.dylib` to the Instagram executable (with `optool` or `insert_dylib`), and writes `Instagram2-modded.ipa`.

## 4. Sign and install

Upload `Instagram2-modded.ipa` to FlareStore (or SideStore) and sign it with bundle ID `com.yourname.ig2`. Signing has to be the LAST step. Install it next to your real Instagram.

## 5. Test

- Open IG #2: the Notes screen should appear, not Instagram.
- Triple-tap the "Notes" title, or hold the top-right corner of the navigation bar for 1.2 s: Instagram appears.
- Shake the phone: the Notes cover comes back.
- Swipe up to the app switcher: the preview should show Notes, not Instagram.
- Open the app again: the Notes cover is still there until you unlock it again.
- Turn OFF lock-screen notifications for IG #2 in Settings so previews do not leak.
- Test on an alt account first.

## Limits to know

- If your signer will not let you change the bundle ID, IG #2 cannot sit next to real IG; fix the bundle ID first.
- FlareStore and Instagram updates require re-running inject + re-sign with a fresh decrypted IPA. Do not update the modded app in place.
- Modified Instagram can trip tamper checks or trigger account challenges. Use an alt account first.
- Location spoofing is not part of this project.
- The long-press unlock only reacts in the right-hand 90 pt of the navigation bar, so normal Notes-like taps near the title never reveal the app.
- CI cannot launch a signed Instagram IPA, inject, or sign. It only compiles the dylib and tests the Notes UI in a simulator host app; see below.

## Simulator UI tests (what CI runs)

`simulator-host/` contains a minimal ObjC host app (`FakeNotesHost`) that compiles `FakeNotesViewController.h/.m` from this folder, wraps it in a `UINavigationController`, and sets `onUnlock` to change an accessible status label from `LOCKED` to `UNLOCKED`. An XCUITest target checks that:

1. The Notes screen appears with the title, "Today", "Previous 7 Days", "Groceries", "Homework", the Folders button, and the LOCKED status.
2. A triple-tap on the Notes title unlocks it (status becomes `UNLOCKED`).
3. A 1.5 s press in the top-right corner of the navigation bar unlocks it.

Run locally on a Mac:

```sh
brew install xcodegen
cd simulator-host
xcodegen generate
xcodebuild test -project FakeNotesHost.xcodeproj -scheme FakeNotesHost \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

GitHub Actions (`.github/workflows/ci.yml`) runs this on `macos-latest`, picks an available iPhone simulator from `xcrun simctl list devices available`, and uploads the `.xcresult` bundle and screenshots.

## Files

- `Tweak.x` - `%ctor` entry point, overlay cover window, launch/resign/background observers, runtime shake hook
- `FakeNotesViewController.h/.m` - fake Notes UI with the triple-tap title and corner-hold gestures
- `FakeCover.plist` - Theos tweak filter (target bundle `com.burbn.instagram`)
- `control` - package metadata used by `make package`
- `Makefile` - Theos build settings
- `inject.sh` - copies the dylib into the IPA and injects `LC_LOAD_DYLIB`
