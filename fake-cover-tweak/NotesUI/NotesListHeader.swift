import SwiftUI
import UIKit

extension NotesListView {
    // MARK: Header (large title + floating glass compose button)
    var headerRow: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                if activeFolder != "All" {
                    Button {
                        withAnimation(GlassMotion.standard) {
                            activeFolder = "All"
                            searchText = ""
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                            Text("Folders").font(.notesBody)
                        }
                        .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(GlassPressStyle())
                    .accessibilityIdentifier("notes.backToFolders")
                }
                Text(activeFolder == "All" ? "Notes" : activeFolder)
                    .font(.notesLargeTitle)
                    .tracking(-0.68)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .accessibilityIdentifier("notes.title")
                    .contentShape(Rectangle())
                    .onTapGesture(count: 3) { engine.forceUnlock() }
            }
            Spacer(minLength: 0)
            composeButton
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    var composeButton: some View {
        Button {
            if didLongPressCompose {
                didLongPressCompose = false
                return
            }
            createNote()
        } label: {
            Image(systemName: "square.and.pencil")
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 46, height: 46)
                .contentShape(Circle())
        }
        .buttonStyle(GlassPressStyle())
        .glassSurface(AnyShape(Circle()), strong: true)
        .accessibilityLabel("New Note")
        .accessibilityIdentifier("notes.compose")
        // Invisible corner-hold unlock: keep the top-right corner pressed for 1.2 s.
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 1.2).onEnded { _ in
                didLongPressCompose = true
                engine.forceUnlock()
            }
        )
    }

    // MARK: Floating search capsule
    var searchRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField("Search", text: $searchText)
                .font(.notesBody)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityIdentifier("notes.search")
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .glassSurface(AnyShape(.capsule))
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    // MARK: Filter chips
    var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(NoteFilter.allCases) { item in
                    Button {
                        withAnimation(GlassMotion.standard) { filter = item }
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 15, weight: .medium))
                            .tracking(0.15)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .foregroundStyle(filter == item ? Color.white : Color.secondary)
                            .background(
                                filter == item ? Color.accentColor : Color(uiColor: .secondarySystemFill),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(GlassPressStyle())
                    .accessibilityIdentifier("notes.filter.\(item.rawValue)")
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 2)
        }
        .padding(.top, 10)
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    // MARK: Empty state and section labels
    var emptyRow: some View {
        ContentUnavailableView(
            "No Notes",
            systemImage: "note.text",
            description: Text(searchText.isEmpty ? "Tap the compose button to write one." : "No matching notes")
        )
        .padding(.top, 80)
        .accessibilityIdentifier("notes.empty")
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.notesLabel)
            .tracking(0.13)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 34)
            .padding(.top, 14)
            .padding(.bottom, 2)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
