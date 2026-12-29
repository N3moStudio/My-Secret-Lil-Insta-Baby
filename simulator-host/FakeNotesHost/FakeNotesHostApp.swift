import SwiftUI

@main
struct FakeNotesHostApp: App {
    var body: some Scene {
        WindowGroup {
            HostRootView()
        }
    }
}

/// Simulator-only host for the shared Notes cover UI.
/// Locked = the real FakeCover Notes UI from fake-cover-tweak/NotesUI.
/// Unlocked = a black screen with an UNLOCKED status label that stands in for
/// the Instagram feed the injected dylib reveals when the cover is dismissed.
struct HostRootView: View {
    @State private var unlocked = false

    private var testPhrase: String? {
        let value = ProcessInfo.processInfo.environment["FAKE_NOTES_TEST_PHRASE"]
        return (value?.isEmpty ?? true) ? nil : value
    }

    var body: some View {
        ZStack {
            if unlocked {
                Color.black.ignoresSafeArea()
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.green)
                    Text("UNLOCKED")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("unlock.status")
                    Text("The cover is dismissed here. Inside the injected Instagram IPA, the real feed shows instead.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                }
            } else {
                NotesCoverView(onUnlock: { unlocked = true }, phrase: testPhrase)
            }
        }
    }
}
