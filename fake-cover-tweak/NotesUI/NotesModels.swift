import Foundation
import SwiftData

// MARK: - Local note data (real, usable Notes app - not a static decoy)
struct ChecklistEntry: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var text: String
    var isDone: Bool = false
}

@Model
final class NoteItem {
    var title: String
    var bodyText: String
    var createdAt: Date
    var updatedAt: Date
    var isPinned: Bool
    var folderName: String
    /// Base64-encoded JSON [ChecklistEntry] - avoids version-specific SwiftData collection quirks.
    var checklistJSON: String
    /// Photos stored locally in the app's Documents directory.
    var photoFilenames: [String]

    init(title: String = "", bodyText: String = "", folderName: String = "Notes",
         isPinned: Bool = false, checklist: [ChecklistEntry] = [], photoFilenames: [String] = []) {
        self.title = title
        self.bodyText = bodyText
        self.createdAt = Date()
        self.updatedAt = Date()
        self.isPinned = isPinned
        self.folderName = folderName
        self.checklistJSON = (try? JSONEncoder().encode(checklist).base64EncodedString()) ?? ""
        self.photoFilenames = photoFilenames
    }

    var checklist: [ChecklistEntry] {
        get {
            guard let data = Data(base64Encoded: checklistJSON),
                  let items = try? JSONDecoder().decode([ChecklistEntry].self, from: data) else { return [] }
            return items
        }
        set {
            checklistJSON = (try? JSONEncoder().encode(newValue).base64EncodedString()) ?? ""
            updatedAt = Date()
        }
    }
}

// MARK: - Configurable secret trigger settings
enum TriggerMode: String, Codable, CaseIterable, Identifiable {
    case phrase = "Phrase only"
    case phraseAndGesture = "Phrase + gesture"
    case gesture = "Gesture only"
    var id: String { rawValue }
}

enum ConfirmGesture: String, Codable, CaseIterable, Identifiable {
    case tapDate = "Tap date"
    case doubleTapTitle = "Double-tap title"
    case longPressDate = "Long-press date"
    case fiveTapHeader = "5-tap header"
    var id: String { rawValue }
}

enum MatchRule: String, Codable, CaseIterable, Identifiable {
    case contains = "Contains"
    case exact = "Exact note"
    var id: String { rawValue }
}

struct TriggerConfiguration: Codable, Sendable, Equatable {
    var mode: TriggerMode = .phrase
    var gesture: ConfirmGesture = .tapDate
    var match: MatchRule = .contains
    var isCaseSensitive: Bool = false
    var erasePhraseOnUnlock: Bool = true
    var successHaptic: Bool = true
    var returnPosition: ReturnPosition = .sameNote

    enum ReturnPosition: String, Codable, Sendable { case sameNote, list }
}
