import SwiftUI
import PhotosUI
import UIKit

/// Note editor: large title, timestamp, body, editable checklists with spring
/// check circles, photo attachments via PhotosPicker, and the floating bottom
/// glass toolbar (Checklist, Photo, Camera, Format, Delete).
struct NoteEditorView: View {
    @Bindable var note: NoteItem
    @Environment(SecretGestureEngine.self) var engine
    @Environment(\.modelContext) var modelContext
    let onClose: () -> Void

    @State var photoItem: PhotosPickerItem?
    @State var showFormatting = false
    @State var showCamera = false

    private var combinedText: String { note.title + "\n" + note.bodyText }

    var body: some View {
        ZStack(alignment: .top) {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    dateLabel
                    TextField("Title", text: $note.title, axis: .vertical)
                        .font(.notesLargeTitle)
                        .tracking(-0.68)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityIdentifier("editor.title")
                        .simultaneousGesture(
                            TapGesture(count: 2).onEnded { _ in engine.register(.doubleTapTitle) }
                        )
                    TextEditor(text: $note.bodyText)
                        .font(.notesBody)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 140)
                        .accessibilityIdentifier("editor.body")
                    if !note.checklist.isEmpty {
                        checklistSection
                    }
                    Button {
                        note.checklist.append(ChecklistEntry(text: ""))
                    } label: {
                        Text("+ Add checklist item")
                            .font(.system(size: 15))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("editor.addChecklistItem")
                    photoStrip
                }
                .padding(.horizontal, 22)
                .padding(.top, 58)
                .padding(.bottom, 130)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) { editorToolbar }
            topBar
        }
        .onChange(of: combinedText) { _, newValue in
            note.updatedAt = Date()
            engine.noteTextDidChange(newValue)
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    let name = NotePhotoStore.save(data)
                    note.photoFilenames.append(name)
                    note.updatedAt = Date()
                }
                photoItem = nil
            }
        }
        .onChange(of: engine.commitCount) { _, _ in
            guard engine.configuration.erasePhraseOnUnlock else { return }
            note.title = engine.erasePhrase(from: note.title)
            note.bodyText = engine.erasePhrase(from: note.bodyText)
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker(onImage: { image in
                if let data = image.jpegData(compressionQuality: 0.9) {
                    let name = NotePhotoStore.save(data)
                    note.photoFilenames.append(name)
                    note.updatedAt = Date()
                }
            }, onDismiss: {
                showCamera = false
            })
            .ignoresSafeArea()
        }
    }
}
