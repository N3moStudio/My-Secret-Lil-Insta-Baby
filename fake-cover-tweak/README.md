# Fake Cover Tweak - Instagram #2 behind a Notes screen

A lightweight, self-contained iOS tweak that hides a sideloaded second Instagram ("IG #2") behind a functional Apple Notes lookalike built in SwiftUI with Liquid Glass. IG #2 is a copy of Instagram signed with a DIFFERENT bundle ID, so it can live next to the real App Store Instagram.

When IG #2 launches it shows the Notes cover. Triple-tap "Notes" or hold the top-right compose button for 1.2 s to reveal Instagram. Shake the phone or leave the app and the cover comes back.

I cannot download Instagram or sign with your certificate. You supply a decrypted IPA and sign the finished file with FlareStore/SideStore.

Build settings, the file list, and the simulator UI test details are in [DETAILS.md](DETAILS.md).

## Reality check: which path this uses

- A standalone sideloaded Notes app only stores settings and deep-links to `instagram://`; it cannot change Instagram's launch screen.
- This project uses the injected path: `FakeCover.dylib` draws the Notes UI inside Instagram at launch, above Instagram's windows, and hides it to reveal the real, already-running Instagram. That means a modified, re-signed IPA, not a jailbreak tweak.
- No private APIs, jailbreak hooking libraries, background stealth, credential capture, or data exfiltration. Everything stays on the device. Rebuild and re-sign whenever Instagram updates.

## How the cover works

- `FakeCover.dylib` loads from `@executable_path/FakeCover.dylib` inside the Instagram executable.
- The cover is its own overlay `UIWindow` just below the status bar: above Instagram's windows, with the real status bar visible like in Notes.
- Its root is a `UIHostingController` showing `NotesCoverView`, the SwiftUI UI compiled from `NotesUI/` (same sources as the simulator host). `Tweak.x` creates it through the generated `FakeCover-Swift.h` method `+[FakeCoverNotesBridge makeCoverViewControllerWithOnUnlock:]`.
- The cover appears ~0.25 s after launch (with retries) and returns immediately when the app resigns active or enters the background (app-switcher preview shows Notes), on shake (runtime override of `-[UIViewController motionEnded:withEvent:]`), or if another window becomes key while the cover is up.
- Unlock: triple-tap the "Notes" title, or hold the top-right compose button 1.2 s. Both need no typing and always work. Optional secret trigger in Folders > Settings (off by default): an unlock phrase of 3+ characters typed in the title or body of an open note, with mode Phrase only / Phrase + gesture / Gesture only, a silent confirmation gesture (tap date, double-tap title, long-press date, 5-tap header; it fires only when it matches the chosen gesture), Contains or Exact note, case-sensitive toggle, erase phrase on unlock, and one light haptic. Every path calls `onUnlock`, which hides the cover window and gives key status back to Instagram.
- Trigger settings: phrase in the iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`); options and created folders in App Group `group.com.n3mostudio.fakecover` when that entitlement exists, else app defaults. Nothing in the notes UI hints at a trigger. Settings is only reachable inside the Folders sheet; the bottom "…" button opens the Folders tab, not Settings.
- Notes data is real: SwiftData store `FakeCoverNotes` (in-memory fallback), photos in `Documents/NotePhotos`, five sample notes seeded once.
- Platform: iOS 17+ (SwiftData, Observation). iOS 26 uses native Liquid Glass (`.glassEffect`); iOS 17-25 uses `.ultraThinMaterial` with a bright top edge. Plain arm64 dylib, no CydiaSubstrate; Logos is used only for `%ctor`.

## 1. Build the dylib

Requires macOS with Xcode 26 (iOS 26 SDK; Theos builds its Swift support tools with Xcode's Swift compiler) and [Theos](https://theos.dev):

```sh
brew install ldid xz
git clone --recursive https://github.com/theos/theos.git ~/theos
export THEOS=~/theos
cd fake-cover-tweak
make package
```

- `.theos/obj/FakeCover.dylib` - the plain arm64 dylib to inject.
- `packages/com.n3mostudio.fakecover_1.0.0_iphoneos-arm64.deb` - build artifact only (`make package` verifies the full Theos stage and packaging path); do not install it.

`inject.sh` needs `optool` or `insert_dylib` (`brew install optool`, or build [Tyilo/insert_dylib](https://github.com/Tyilo/insert_dylib)).

## 2. Second Instagram that does not overwrite your real one

A second copy only coexists if its bundle ID differs.

- Real IG (App Store): original bundle ID, untouched.
- IG #2: sign the IPA with a bundle ID such as `com.yourname.ig2`, display name "Notes", and a Notes-style icon if your signer lets you.

If your signer has a "custom bundle ID" field, use it. Otherwise edit Info.plist **before** signing (must be a decrypted IPA; an encrypted App Store IPA will not run after re-signing, even with the tweak injected):

```sh
plutil -replace CFBundleIdentifier -string com.yourname.ig2 Payload/Instagram.app/Info.plist
plutil -replace CFBundleDisplayName -string Notes Payload/Instagram.app/Info.plist
```

On Windows use a plist editor. Never edit after signing; it breaks the signature.

## 3. Inject before signing

```sh
cd fake-cover-tweak
bash inject.sh Instagram.ipa .theos/obj/FakeCover.dylib
```

This unpacks the IPA, copies `FakeCover.dylib` into `Payload/Instagram.app/`, adds an `LC_LOAD_DYLIB` entry for `@executable_path/FakeCover.dylib` to the Instagram executable, and writes `Instagram2-modded.ipa`.

## 4. Sign and install

Upload `Instagram2-modded.ipa` to FlareStore (or SideStore) and sign it with bundle ID `com.yourname.ig2`. Signing has to be the LAST step. Install next to your real Instagram. The iPhone needs iOS 17 or newer.

## 5. Test

- Open IG #2: the Notes list appears with sample notes, search capsule, filter chips and floating bottom toolbar.
- Open a note, edit text, toggle a checklist item, add a photo, create a note, swipe a row (Delete / Share / Pin), open Folders, create a folder, open Settings.
- Folders > Settings (tap Settings inside the Folders sheet): set an unlock phrase of at least 3 characters (for example `lumen`), choose trigger mode, match rule and gesture, then type the phrase in an open note to unlock. Triple-tap or hold works with or without a phrase.
- Triple-tap "Notes", or hold the top-right compose button 1.2 s: Instagram appears.
- Shake: the cover comes back. Swipe up to the app switcher: the preview shows Notes. Reopen: the cover is there until you unlock again.
- Turn OFF lock-screen notifications for IG #2 so previews do not leak. Test on an alt account first.

## Limits

- If your signer will not change the bundle ID, IG #2 cannot sit next to real IG.
- FlareStore and Instagram updates require re-running inject + re-sign with a fresh decrypted IPA. Do not update the modded app in place.
- Modified Instagram can trip tamper checks or account challenges. Use an alt account first.
- Location spoofing is not part of this project.
- The phrase and gesture trigger only reacts inside the Notes cover; title triple-tap and corner-hold always work, so you cannot get locked out.
- CI cannot launch a signed Instagram IPA, inject, or sign. It compiles the dylib and tests the shared Notes UI and every unlock path in a simulator host app.
