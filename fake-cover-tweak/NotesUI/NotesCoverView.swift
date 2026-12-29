import SwiftUI
import SwiftData
import UIKit

/// SwiftData container + one-time sample notes, so the first launch already
/// looks and behaves like a used Notes app. The store is named separately from
/// default.store so it can never collide with the host app's own data.
enum NotesStore {
    @MainActor
    static func makeContainer() -> ModelContainer {
        let schema = Schema([NoteItem.self])
        let configuration = ModelConfiguration("FakeCoverNotes", schema: schema)
        do {
            return try ModelContainer(for: NoteItem.self, configurations: configuration)
        } catch {
            let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // In-memory storage touches no disk, so this cannot fail for storage reasons.
            return try! ModelContainer(for: NoteItem.self, configurations: memory)
        }
    }

    @MainActor
    static func seedIfNeeded(container: ModelContainer) {
        let key = "FakeCover.didSeedSampleNotes"
        let defaults = TriggerStore.sharedDefaults
        guard !defaults.bool(forKey: key) else { return }
        let context = container.mainContext
        let existing = (try? context.fetchCount(FetchDescriptor<NoteItem>())) ?? 0
        if existing == 0 {
            for note in sampleNotes() {
                context.insert(note)
            }
            try? context.save()
        }
        defaults.set(true, forKey: key)
    }

    private static func sampleNotes() -> [NoteItem] {
        let now = Date()

        let groceries = NoteItem(title: "Groceries", bodyText: "Don't forget the market list.", folderName: "Notes", isPinned: true, checklist: [
            ChecklistEntry(text: "Milk"),
            ChecklistEntry(text: "Eggs"),
            ChecklistEntry(text: "Sourdough"),
            ChecklistEntry(text: "Coffee beans")
        ])
        groceries.updatedAt = now.addingTimeInterval(-600)

        let homework = NoteItem(title: "Homework", bodyText: "Read chapters 4–6 and finish the problem set before Friday.", folderName: "School", checklist: [
            ChecklistEntry(text: "Chapter 4 notes", isDone: true),
            ChecklistEntry(text: "Problem set 3", isDone: false)
        ])
        homework.updatedAt = now.addingTimeInterval(-3600)

        let weekend = NoteItem(title: "Weekend plans", bodyText: "Hike the coastal trail on Saturday.\nBrunch with Maya on Sunday.", folderName: "Notes")
        weekend.updatedAt = now.addingTimeInterval(-7200)

        let recipes = NoteItem(title: "Recipes", bodyText: "Lemon ricotta pancakes\nOvernight oats with berries", folderName: "Personal")
        recipes.updatedAt = now.addingTimeInterval(-86400)

        let reading = NoteItem(title: "Reading list", bodyText: "The Creative Act\nTomorrow, and Tomorrow, and Tomorrow", folderName: "School")
        reading.updatedAt = now.addingTimeInterval(-172800)

        return [groceries, homework, weekend, recipes, reading]
    }
}

/// The SwiftUI Notes cover. The injected FakeCover.dylib (through
/// FakeCoverNotesBridge) and the simulator host app both show this exact view.
/// onUnlock fires once; the dylib hides the cover window to reveal Instagram,
/// while the host app shows an UNLOCKED placeholder.
@MainActor
public struct NotesCoverView: View {
    @State private var engine: SecretGestureEngine
    @State private var container: ModelContainer
    private let onUnlock: () -> Void

    public init(onUnlock: @escaping () -> Void, phrase: String? = nil) {
        _engine = State(initialValue: SecretGestureEngine(phrase: phrase))
        _container = State(initialValue: NotesStore.makeContainer())
        self.onUnlock = onUnlock
    }

    public var body: some View {
        NotesListView()
            .environment(engine)
            .modelContainer(container)
            .onAppear {
                engine.onUnlock = onUnlock
                NotesStore.seedIfNeeded(container: container)
            }
    }
}

/// Objective-C entry point used by Tweak.x.
@objc(FakeCoverNotesBridge)
public final class FakeCoverNotesBridge: NSObject {
    @MainActor
    @objc(makeCoverViewControllerWithOnUnlock:)
    public static func makeCoverViewController(onUnlock: @escaping () -> Void) -> UIViewController {
        let hosting = UIHostingController(rootView: NotesCoverView(onUnlock: onUnlock))
        hosting.view.backgroundColor = .systemBackground
        return hosting
    }
}
