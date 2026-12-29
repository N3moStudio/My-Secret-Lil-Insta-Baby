import SwiftUI
import PhotosUI
import UIKit

extension NoteEditorView {
    // MARK: Photo strip
    var photoStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(note.photoFilenames, id: \.self) { name in
                    if let image = NotePhotoStore.load(name) {
                        ZStack(alignment: .topTrailing) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 150, height: 190)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            Button {
                                removePhoto(name)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(.white, Color.black.opacity(0.55))
                                    .padding(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                PhotosPicker(selection: $photoItem, matching: .images) {
                    VStack(spacing: 6) {
                        Image(systemName: "photo").font(.system(size: 22))
                        Text("Add Photo").font(.system(size: 13))
                    }
                    .frame(width: 150, height: 190)
                    .foregroundStyle(.secondary)
                    .background(Color(uiColor: .secondarySystemFill), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .accessibilityIdentifier("editor.addPhoto")
            }
        }
        .padding(.top, 8)
    }

    func removePhoto(_ name: String) {
        note.photoFilenames.removeAll { $0 == name }
        NotePhotoStore.remove(name)
        note.updatedAt = Date()
    }

    // MARK: Floating bottom glass toolbar + formatting popover
    var editorToolbar: some View {
        HStack(spacing: 4) {
            editorTool("checklist", id: "editor.tool.checklist") {
                note.checklist.append(ChecklistEntry(text: ""))
            }
            PhotosPicker(selection: $photoItem, matching: .images) {
                Image(systemName: "photo")
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("editor.tool.photo")
            editorTool("camera", id: "editor.tool.camera") {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    showCamera = true
                }
            }
            editorTool("textformat.size", id: "editor.tool.format") {
                withAnimation(GlassMotion.standard) { showFormatting.toggle() }
            }
            Button(role: .destructive) {
                deleteNote()
            } label: {
                Image(systemName: "trash")
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityIdentifier("editor.tool.delete")
        }
        .font(.system(size: 19))
        .foregroundStyle(Color.accentColor)
        .padding(.horizontal, 8)
        .frame(height: 54)
        .glassSurface(AnyShape(.capsule), strong: true)
        .padding(.horizontal, 14)
        .padding(.bottom, 18)
        .overlay(alignment: .topTrailing) {
            if showFormatting {
                formattingPopover
                    .padding(.trailing, 30)
                    .offset(y: -64)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.92, anchor: .bottomTrailing).combined(with: .opacity),
                        removal: .scale(scale: 0.92, anchor: .bottomTrailing).combined(with: .opacity)
                    ))
            }
        }
    }

    var formattingPopover: some View {
        HStack(spacing: 4) {
            Button("Bold") { showFormatting = false }
            Button("Heading") { showFormatting = false }
            Button("• List") {
                note.bodyText += note.bodyText.isEmpty ? "• " : "\n• "
                showFormatting = false
            }
            Button("☑ Check") {
                note.checklist.append(ChecklistEntry(text: ""))
                showFormatting = false
            }
        }
        .font(.system(size: 15, weight: .semibold))
        .buttonStyle(GlassPressStyle())
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .glassSurface(AnyShape(.rect(cornerRadius: 14, style: .continuous)), strong: true)
    }

    func editorTool(_ symbol: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(GlassPressStyle())
        .accessibilityIdentifier(id)
    }
}

/// Camera button presentation. Unavailable in the Simulator, so the toolbar
/// button is a no-op there; on a real iPhone it opens the camera.
struct CameraPicker: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    let onDismiss: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, onDismiss: onDismiss)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onImage: (UIImage) -> Void
        let onDismiss: () -> Void

        init(onImage: @escaping (UIImage) -> Void, onDismiss: @escaping () -> Void) {
            self.onImage = onImage
            self.onDismiss = onDismiss
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { onImage(image) }
            onDismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onDismiss()
        }
    }
}
