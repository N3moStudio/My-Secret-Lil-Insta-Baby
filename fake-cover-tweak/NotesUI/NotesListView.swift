import SwiftUI
import SwiftData
import UIKit

enum NoteFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case pinned = "Pinned"
    case photos = "Photos"
    case checklist = "Checklists"
    var id: String { rawValue }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let text: String
}

/// The Notes list: large title, floating glass compose button and search
/// capsule, filter chips, PINNED / NOTES sections, swipe actions and the
/// floating bottom glass toolbar. Also hosts the note editor and the
/// Folders + Settings sheet.
struct NotesListView: View {
    @Environment(\.modelContext) var modelContext
    @Environment(SecretGestureEngine.self) var engine
    @Query(sort: \NoteItem.updatedAt, order: .reverse) var notes: [NoteItem]

    @State var searchText = ""
    @State var filter: NoteFilter = .all
    @State var activeFolder = "All"
    @State var editingNote: NoteItem?
    @State var showingFolders = false
    @State var folderSheetTab = 0
    @State var shareItem: ShareItem?
    @State var didLongPressCompose = false

    var visibleNotes: [NoteItem] {
        notes.filter { note in
            if activeFolder != "All" && note.folderName != activeFolder { return false }
            if filter == .pinned && !note.isPinned { return false }
            if filter == .photos && note.photoFilenames.isEmpty { return false }
            if filter == .checklist && note.checklist.isEmpty { return false }
            if !searchText.isEmpty {
                let hay = (note.title + " " + note.bodyText + " " + note.checklist.map(\.text).joined(separator: " ")).lowercased()
                if !hay.contains(searchText.lowercased()) { return false }
            }
            return true
        }
        .sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned { return lhs.isPinned }
            return lhs.updatedAt > rhs.updatedAt
        }
    }

    var pinnedNotes: [NoteItem] { visibleNotes.filter(\.isPinned) }
    var regularNotes: [NoteItem] { visibleNotes.filter { !$0.isPinned } }

    var body: some View {
        ZStack {
            if let note = editingNote {
                NoteEditorView(note: note, onClose: { editingNote = nil })
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                    .zIndex(1)
            } else {
                listScreen
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
            }
        }
        .animation(GlassMotion.standard, value: editingNote == nil)
        .sheet(isPresented: $showingFolders) {
            FoldersSettingsView(activeFolder: $activeFolder, initialTab: folderSheetTab)
                .presentationDetents([.large])
                .presentationCornerRadius(36)
                .presentationBackground(Color(uiColor: .systemGroupedBackground))
        }
    }

    var listScreen: some View {
        ZStack(alignment: .bottom) {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            List {
                headerRow
                searchRow
                filterRow
                if visibleNotes.isEmpty {
                    emptyRow
                } else {
                    if !pinnedNotes.isEmpty {
                        sectionLabel("PINNED")
                        ForEach(pinnedNotes) { note in noteRow(note) }
                    }
                    if !regularNotes.isEmpty {
                        sectionLabel("NOTES")
                        ForEach(regularNotes) { note in noteRow(note) }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, 1)
            // Room under the last row so it can scroll clear of the floating toolbar.
            .contentMargins(.bottom, 96, for: .scrollContent)
            .sheet(item: $shareItem) { item in
                ActivityShareView(items: [item.text])
            }
            bottomToolbar
        }
    }
}
