import SwiftUI
import UIKit

extension NotesListView {
    // MARK: Note rows with swipe actions (Delete / Share / Pin)
    func noteRow(_ note: NoteItem) -> some View {
        Button {
            editingNote = note
        } label: {
            NoteRow(note: note)
        }
        .buttonStyle(GlassPressStyle())
        .listRowInsets(EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                delete(note)
            } label: {
                Label("Delete", systemImage: "trash")
            }
            Button {
                shareItem = ShareItem(text: shareString(for: note))
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .tint(.blue)
            Button {
                togglePin(note)
            } label: {
                Label(note.isPinned ? "Unpin" : "Pin", systemImage: note.isPinned ? "pin.slash" : "pin")
            }
            .tint(.orange)
        }
    }

    // MARK: Floating bottom glass toolbar (Folders, count, ellipsis)
    var bottomToolbar: some View {
        HStack {
            Button {
                folderSheetTab = 0
                showingFolders = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold))
                    Text("Folders").font(.notesBody)
                }
            }
            .accessibilityIdentifier("notes.folders")
            Spacer()
            Text("\(visibleNotes.count) \(visibleNotes.count == 1 ? "Note" : "Notes")")
                .font(.notesSmall)
                .tracking(0.13)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("notes.count")
            Spacer()
            Button {
                // Opens the Folders tab, never Settings directly: the secret
                // trigger stays two deliberate taps away (Folders > Settings).
                folderSheetTab = 0
                showingFolders = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 28, height: 28)
            }
            .accessibilityIdentifier("notes.more")
        }
        .padding(.horizontal, 18)
        .frame(height: 56)
        .glassSurface(AnyShape(.capsule), strong: true)
        .buttonStyle(GlassPressStyle())
        .padding(.horizontal, 18)
        .padding(.bottom, 22)
    }

    // MARK: Actions
    func createNote() {
        let note = NoteItem(folderName: activeFolder == "All" ? "Notes" : activeFolder)
        modelContext.insert(note)
        editingNote = note
    }

    func togglePin(_ note: NoteItem) {
        withAnimation(GlassMotion.standard) {
            note.isPinned.toggle()
            note.updatedAt = Date()
        }
    }

    func delete(_ note: NoteItem) {
        for name in note.photoFilenames { NotePhotoStore.remove(name) }
        withAnimation(GlassMotion.standard) {
            modelContext.delete(note)
        }
    }

    func shareString(for note: NoteItem) -> String {
        var parts: [String] = []
        if !note.title.isEmpty { parts.append(note.title) }
        if !note.bodyText.isEmpty { parts.append(note.bodyText) }
        let items = note.checklist.map { ($0.isDone ? "☑ " : "☐ ") + $0.text }.joined(separator: "\n")
        if !items.isEmpty { parts.append(items) }
        return parts.joined(separator: "\n\n")
    }
}
