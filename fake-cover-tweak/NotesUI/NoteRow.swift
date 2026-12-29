import SwiftUI
import UIKit

/// One note row: title, relative date, snippet, checklist / photo indicators
/// and a photo thumbnail when the note has one.
struct NoteRow: View {
    let note: NoteItem

    private var snippet: String {
        let body = note.bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !body.isEmpty { return body.replacingOccurrences(of: "\n", with: " ") }
        let items = note.checklist
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if !items.isEmpty { return items.joined(separator: " · ") }
        return "No additional text"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(note.title.isEmpty ? "New Note" : note.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(note.title.isEmpty ? .tertiary : .primary)
                        .lineLimit(1)
                    if note.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                }
                HStack(spacing: 5) {
                    Text(note.updatedAt.formatted(.relative(presentation: .named)))
                    Text("·")
                    Text(snippet).lineLimit(1)
                    Spacer(minLength: 0)
                    if !note.checklist.isEmpty { Image(systemName: "checklist") }
                    if !note.photoFilenames.isEmpty { Image(systemName: "photo") }
                }
                .font(.notesSmall)
                .foregroundStyle(.secondary)
            }
            if let first = note.photoFilenames.first, let image = NotePhotoStore.load(first) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// Photo attachments live in Documents/NotePhotos, local to the app.
enum NotePhotoStore {
    static var directory: URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("NotePhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        return url
    }

    static func save(_ data: Data) -> String {
        let name = UUID().uuidString + ".jpg"
        try? data.write(to: directory.appendingPathComponent(name))
        return name
    }

    static func load(_ name: String) -> UIImage? {
        UIImage(contentsOfFile: directory.appendingPathComponent(name).path)
    }

    static func remove(_ name: String) {
        try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
    }
}

/// Share sheet used by the swipe action.
struct ActivityShareView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
