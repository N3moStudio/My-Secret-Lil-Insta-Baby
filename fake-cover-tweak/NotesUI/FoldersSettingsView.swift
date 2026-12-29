import SwiftUI
import SwiftData
import UIKit

/// Folders + Settings sheet. Folders are plain rows with counts and chevrons
/// (no colored badges). Settings holds the invisible secret trigger: unlock
/// phrase (Keychain), trigger mode, confirmation gesture, match rule and
/// privacy options. Tapping a folder closes the sheet and drills into it.
struct FoldersSettingsView: View {
    @Binding var activeFolder: String
    @Environment(\.modelContext) var modelContext
    @Environment(\.dismiss) var dismiss
    @Environment(SecretGestureEngine.self) var engine
    @Query(sort: \NoteItem.updatedAt, order: .reverse) var notes: [NoteItem]

    @State var tab: Int
    @State var phraseDraft = ""
    @State var newFolderName = ""
    @State var extraFolders: [String] = FolderStore.load()

    init(activeFolder: Binding<String>, initialTab: Int = 0) {
        self._activeFolder = activeFolder
        self._tab = State(initialValue: initialTab)
    }

    var folders: [String] {
        var names = Set(notes.map(\.folderName))
        names.formUnion(extraFolders)
        names.remove("All")
        return names.sorted()
    }

    func count(in folder: String) -> Int {
        notes.filter { $0.folderName == folder }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Picker("View", selection: $tab) {
                    Text("Folders").tag(0)
                    Text("Settings").tag(1)
                }
                .pickerStyle(.segmented)
                if tab == 0 { foldersTab } else { settingsTab }
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .onAppear { phraseDraft = engine.phrase }
    }

    var foldersTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Folders")
                .font(.notesLargeTitle)
                .tracking(-0.68)
            VStack(spacing: 0) {
                folderRow(name: "All", title: "All Notes", systemImage: "tray.full", count: notes.count)
                ForEach(folders, id: \.self) { folder in
                    Divider().padding(.leading, 46)
                    folderRow(name: folder, title: folder, systemImage: "folder", count: count(in: folder))
                }
                Divider().padding(.leading, 46)
                HStack(spacing: 12) {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 22)
                    TextField("New Folder", text: $newFolderName)
                        .font(.notesBody)
                        .submitLabel(.done)
                        .onSubmit(createFolder)
                        .accessibilityIdentifier("folders.newFolderField")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
            }
            .glassSurface(AnyShape(.rect(cornerRadius: 18, style: .continuous)))
        }
    }

    func folderRow(name: String, title: String, systemImage: String, count: Int) -> some View {
        Button {
            activeFolder = name
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .foregroundStyle(Color.secondary)
                    .frame(width: 22)
                Text(title)
                    .font(.notesBody)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(count)")
                    .font(.notesBody)
                    .foregroundStyle(.secondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(GlassPressStyle())
        .accessibilityIdentifier("folder.row.\(name)")
    }

    func createFolder() {
        let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != "All" else { return }
        FolderStore.add(name)
        extraFolders = FolderStore.load()
        newFolderName = ""
        activeFolder = name
        dismiss()
    }
}
