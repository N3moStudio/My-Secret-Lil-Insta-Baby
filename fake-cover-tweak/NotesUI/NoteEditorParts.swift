import SwiftUI
import UIKit

extension NoteEditorView {
    // MARK: Top bar (back, pin, share, invisible 5-tap header target)
    var topBar: some View {
        HStack(spacing: 10) {
            Button {
                onClose()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                    Text("Notes").font(.notesBody)
                }
                .foregroundStyle(Color.accentColor)
                .padding(.vertical, 8)
                .padding(.trailing, 6)
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityIdentifier("editor.back")

            Spacer()

            Button {
                note.isPinned.toggle()
                note.updatedAt = Date()
            } label: {
                Image(systemName: note.isPinned ? "pin.fill" : "pin")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(note.isPinned ? Color.orange : Color.secondary)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityIdentifier("editor.pin")

            ShareLink(item: shareText) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("editor.share")
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .overlay {
            // Five-tap header: a quiet, invisible confirmation target.
            Color.clear
                .frame(width: 120, height: 40)
                .contentShape(Rectangle())
                .onTapGesture { engine.register(.fiveTapHeader) }
                .accessibilityIdentifier("editor.header")
        }
    }

    // MARK: Date (tap = tapDate, long press = longPressDate)
    var dateLabel: some View {
        Text(note.updatedAt.formatted(date: .abbreviated, time: .shortened))
            .font(.notesSmall)
            .tracking(0.13)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .onTapGesture { engine.register(.tapDate) }
            .onLongPressGesture(minimumDuration: 0.65) { engine.register(.longPressDate) }
            .accessibilityIdentifier("editor.date")
    }

    // MARK: Checklist
    var checklistSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(note.checklist) { item in
                HStack(alignment: .top, spacing: 11) {
                    Button {
                        var updated = note.checklist
                        if let idx = updated.firstIndex(where: { $0.id == item.id }) {
                            updated[idx].isDone.toggle()
                            note.checklist = updated
                        }
                    } label: {
                        Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 20))
                            .foregroundStyle(item.isDone ? Color.accentColor : Color(uiColor: .tertiaryLabel))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(GlassPressStyle())
                    .accessibilityIdentifier("editor.check.\(item.id.uuidString)")
                    TextField("Item", text: bindingForChecklistItem(item.id))
                        .font(.notesBody)
                        .strikethrough(item.isDone)
                        .foregroundStyle(item.isDone ? .tertiary : .primary)
                }
            }
        }
        .padding(.vertical, 8)
    }

    func bindingForChecklistItem(_ id: UUID) -> Binding<String> {
        Binding(
            get: { note.checklist.first { $0.id == id }?.text ?? "" },
            set: { value in
                var items = note.checklist
                if let idx = items.firstIndex(where: { $0.id == id }) {
                    items[idx].text = value
                    note.checklist = items
                }
            }
        )
    }

    // MARK: Actions
    var shareText: String {
        var parts: [String] = []
        if !note.title.isEmpty { parts.append(note.title) }
        if !note.bodyText.isEmpty { parts.append(note.bodyText) }
        let items = note.checklist.map { ($0.isDone ? "☑ " : "☐ ") + $0.text }.joined(separator: "\n")
        if !items.isEmpty { parts.append(items) }
        return parts.joined(separator: "\n\n")
    }

    func deleteNote() {
        for name in note.photoFilenames { NotePhotoStore.remove(name) }
        modelContext.delete(note)
        onClose()
    }
}
