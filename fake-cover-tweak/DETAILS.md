# FakeCover build settings, files, and simulator UI tests

Companion to [README.md](README.md).

## Makefile settings that matter

| Setting | Value | Why |
| --- | --- | --- |
| `TARGET` | `iphone:clang:latest:17.0` | Deployment target 17.0; the SwiftUI cover uses SwiftData and Observation |
| `ARCHS` | `arm64` | Matches sideloaded App Store Instagram binaries; no arm64e slice |
| `FINALPACKAGE` | `1` | Release build, so the dylib is always `.theos/obj/FakeCover.dylib` (not `obj/debug/`) |
| `FakeCover_FILES` | `Tweak.x` + `NotesUI/*.swift` | Logos sources plus the shared SwiftUI UI |
| `FakeCover_SWIFT_VERSION` | `5` | Swift 5 language mode for the SwiftUI sources |
| `FakeCover_FRAMEWORKS` | `UIKit SwiftUI SwiftData` | Frameworks used by the cover |
| `THEOS_PACKAGE_SCHEME` | not set | No rootless `/var/jb` prefix; plain sideload-injected dylib |

`make package` also needs `FakeCover.plist` (tweak filter, for Theos staging) and `control` (package metadata). Both are in this folder. The GitHub Actions `build-tweak` job builds the same way and fails if `.theos/obj/FakeCover.dylib` is missing, is not arm64, has a rootless install name, links CydiaSubstrate or ElleKit, or if `bash -n inject.sh` fails.

## Files

- `Tweak.x` - `%ctor` entry point, overlay cover window, bridge call to the SwiftUI cover, launch/resign/background observers, runtime shake hook
- `NotesUI/` - shared SwiftUI UI (also compiled by the simulator host): design tokens, SwiftData models, Keychain trigger store, SecretGestureEngine, Notes list, editor, Folders + Settings, SwiftData container and ObjC bridge
- `FakeCover.plist` - Theos tweak filter (target bundle `com.burbn.instagram`)
- `control` - package metadata used by `make package`
- `Makefile` - Theos build settings
- `inject.sh` - copies the dylib into the IPA and injects `LC_LOAD_DYLIB`
- `DETAILS.md` - this file

## Simulator UI tests (what CI runs)

`simulator-host/` contains a SwiftUI host app (`FakeNotesHost`) that compiles the same `../fake-cover-tweak/NotesUI` sources and shows `NotesCoverView`. On unlock it swaps to a black placeholder with an `UNLOCKED` status label. The XCUITests (`FakeNotesHostUITests`, `FakeNotesHostUnlockUITests`) check:

1. The glass Notes list: title, compose button, Folders / ellipsis, all four filter chips, seeded notes (Groceries, Homework) and Checklist filtering.
2. Compose: open a note, type a title, add a checklist item, open the formatting popover (• List / ☑ Check), go back, find the new note in the list, reopen and delete it.
3. Folders sheet, Settings tab with the secret trigger controls, drill into the School folder (title becomes "School", "Folders" back button, only School notes), and back to Notes.
4. Triple-tap the "Notes" title unlocks (status becomes `UNLOCKED`).
5. A 1.5 s press on the top-right compose button unlocks.
6. Typing the secret phrase (`lumen`, passed to the host via launch environment `FAKE_NOTES_TEST_PHRASE`) in the editor unlocks.

Screenshots are attached to the tests as `01-notes-list`, `02-notes-filter-checklists`, `03-note-editor-empty`, `04-note-editor-with-checklist`, `05-formatting-popover`, `06-notes-list-after-compose`, `07-notes-list-after-delete`, `08-folders-sheet`, `09-settings-secret-trigger`, `10-folder-school`, `11-cover-before-triple-tap`, `12-unlocked-by-triple-tap`, `13-cover-before-corner-hold`, `14-unlocked-by-corner-hold`, `15-editor-before-secret-phrase`, `16-unlocked-by-secret-phrase`.

Run locally on a Mac:

```sh
brew install xcodegen
cd simulator-host
xcodegen generate
xcodebuild test -project FakeNotesHost.xcodeproj -scheme FakeNotesHost \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

GitHub Actions (`.github/workflows/ci.yml`) runs this on `macos-latest` (Xcode 26), picks an available iPhone simulator from `xcrun simctl list devices available`, and uploads `FakeNotesUITests-xcresult` and `FakeNotesUITests-screenshots`, plus `FakeCover-dylib` and `FakeCover-deb` from the build job.

The account can run only one macOS job at a time, and a job that waits 15 minutes in the queue is cancelled. `test-notes-ui` therefore declares `needs: build-tweak` (with `if: ${{ !cancelled() }}`): the dylib build gets the runner first, and the UI tests start only after the build job ends. The tests still run when the build fails, but not when the whole run is cancelled.
