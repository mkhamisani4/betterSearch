// an alternative to the mac finder, search for any file within your desktop, documents, downloads

import AppKit
import Darwin
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    private enum Theme {
        static let backgroundTop = Color(red: 0.09, green: 0.09, blue: 0.11)
        static let backgroundBottom = Color(red: 0.03, green: 0.03, blue: 0.05)
        static let panel = Color.white.opacity(0.07)
        static let panelBorder = Color.white.opacity(0.08)
        static let row = Color.white.opacity(0.05)
        static let rowHover = Color.white.opacity(0.10)
        static let rowBorder = Color.white.opacity(0.06)
        static let accent = Color(red: 0.57, green: 0.44, blue: 0.95)
        static let accentSoft = Color(red: 0.82, green: 0.78, blue: 1.00)
        static let textPrimary = Color.white
        static let textSecondary = Color.white.opacity(0.68)
    }

    private enum SortMode: String, CaseIterable, Identifiable {
        case alphabetical = "Alphabetical"
        case chronological = "Chronological"

        var id: Self { self }
    }

    @State private var query = ""
    @State private var results: [SearchResult] = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?
    @State private var statusMessage = "Search Desktop, Documents, and Downloads by file name."
    @State private var sortMode: SortMode = .alphabetical
    @State private var hoveredResultID: SearchResult.ID?
    @FocusState private var isSearchFieldFocused: Bool

    private var sortedResults: [SearchResult] {
        // keep the display sorting local so search can stay focused on matching
        switch sortMode {
        case .alphabetical:
            return results.sorted {
                $0.url.lastPathComponent.localizedCaseInsensitiveCompare($1.url.lastPathComponent) == .orderedAscending
            }
        case .chronological:
            return results.sorted {
                let leftDate = $0.modifiedDate ?? .distantPast
                let rightDate = $1.modifiedDate ?? .distantPast

                if leftDate == rightDate {
                    return $0.url.lastPathComponent.localizedCaseInsensitiveCompare($1.url.lastPathComponent) == .orderedAscending
                }

                return leftDate > rightDate
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("BetterSearch")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.textPrimary)
            }

            HStack(spacing: 8) {
                TextField("Search documents, notes, PDFs, folders...", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(performSearch)
                    .padding(.horizontal, 2)
                    .focused($isSearchFieldFocused)

                Button(action: performSearch) {
                    Label("Search", systemImage: "magnifyingglass")
                        .labelStyle(.iconOnly)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSearching)
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Theme.panelBorder, lineWidth: 1)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        isSearchFieldFocused ? Theme.accent.opacity(0.9) : Color.clear,
                        lineWidth: 1.2
                    )
                    // this glow just visual
                    .allowsHitTesting(false)
            )
            .shadow(color: Theme.accent.opacity(isSearchFieldFocused ? 0.28 : 0.14), radius: 16, y: 8)

            HStack(spacing: 8) {
                Label("Desktop, Documents, Downloads", systemImage: "folder")
                    .font(.caption)
                    .foregroundStyle(Theme.accentSoft)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Theme.accent.opacity(0.18))
                    )

                Spacer()

                Picker("Sort", selection: $sortMode) {
                    ForEach(SortMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }

            HStack(spacing: 6) {
                if isSearching {
                    ProgressView()
                        .controlSize(.small)
                        .tint(Theme.accentSoft)
                }

                Text(statusMessage)
                    .lineLimit(1)
                    .foregroundStyle(Theme.textSecondary)
            }
            .font(.caption)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(sortedResults) { result in
                        HStack(spacing: 10) {
                            Image(systemName: result.iconName)
                                .foregroundStyle(Theme.accentSoft)
                                .frame(width: 18, height: 18)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Theme.accent.opacity(0.16))
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.displayName)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .lineLimit(1)
                                    .foregroundStyle(Theme.textPrimary)

                                Text(result.url.path(percentEncoded: false))
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            if let modifiedDate = result.modifiedDate {
                                Text(modifiedDate, format: .dateTime.year().month().day())
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 86, alignment: .trailing)
                            }

                            Button {
                                NSWorkspace.shared.activateFileViewerSelecting([result.url])
                            } label: {
                                Label("Finder", systemImage: "folder")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .help("See this file in Finder")

                            Button {
                                openInPreview(result.url)
                            } label: {
                                Label("Preview", systemImage: "eye")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .help("Open this file in Preview")
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(hoveredResultID == result.id ? Theme.rowHover : Theme.row)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(
                                            hoveredResultID == result.id ? Theme.accent.opacity(0.35) : Theme.rowBorder,
                                            lineWidth: 1
                                        )
                                )
                        )
                        .padding(.vertical, 4)
                        .scaleEffect(hoveredResultID == result.id ? 0.992 : 1)
                        .animation(.easeOut(duration: 0.14), value: hoveredResultID == result.id)
                        // tiny hover response so the list feels lessflat
                        .onHover { isHovering in
                            hoveredResultID = isHovering ? result.id : nil
                        }
                    }
                }
                .padding(2)
            }
            .frame(height: 320)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.accent.opacity(0.15),
                                Theme.panel
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Theme.panelBorder, lineWidth: 1)
                            .allowsHitTesting(false)
                    )
            }
            .overlay {
                if results.isEmpty, !isSearching {
                    ContentUnavailableView(
                        "No Results",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text("Try another file.")
                    )
                }
            }

            Divider()

            HStack {
                Button("Quit BetterSearch") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")

                Spacer()

                Text("\(results.count) matches")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(14)
        .frame(width: 520)
        .background(
            LinearGradient(
                colors: [
                    Theme.backgroundTop,
                    Theme.backgroundBottom
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(Theme.accent.opacity(0.14))
                .frame(width: 180, height: 180)
                .blur(radius: 40)
                .offset(x: 44, y: -52)
                .allowsHitTesting(false)
        }
        .onAppear {
            isSearchFieldFocused = true
        }
    }

    private func performSearch() {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            results = []
            statusMessage = "Enter something to search."
            return
        }

        searchTask?.cancel()
        isSearching = true
        statusMessage = "Searching Desktop, Documents, and Downloads..."

        searchTask = Task {
            let matches = await FileSearchService.search(for: trimmedQuery)

            guard !Task.isCancelled else { return }

            await MainActor.run {
                results = matches
                isSearching = false
                let resultLabel = matches.count == 1 ? "result" : "results"
                statusMessage = "Found \(matches.count) \(resultLabel) in Desktop, Documents, and Downloads."
            }
        }
    }

    private func openInPreview(_ url: URL) {
        // force preview specifically instead of whatever the default app is
        guard let previewURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Preview") else {
            NSWorkspace.shared.open(url)
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([url], withApplicationAt: previewURL, configuration: configuration)
    }
}

private struct SearchResult: Identifiable {
    let url: URL
    let modifiedDate: Date?
    let isDirectory: Bool

    var id: String { url.path }
    var displayName: String { url.lastPathComponent }

    var iconName: String {
        if isDirectory {
            return "folder"
        }

        guard let fileType = UTType(filenameExtension: url.pathExtension) else {
            return "doc"
        }

        if fileType.conforms(to: .pdf) {
            return "doc.richtext"
        }

        if fileType.conforms(to: .image) {
            return "photo"
        }

        if fileType.conforms(to: .plainText) || fileType.conforms(to: .text) {
            return "doc.text"
        }

        if fileType.conforms(to: .spreadsheet) {
            return "tablecells"
        }

        return "doc"
    }
}

private enum FileSearchService {
    nonisolated static func search(for query: String) async -> [SearchResult] {
        await Task.detached(priority: .userInitiated) {
            searchSynchronously(for: query)
        }.value
    }

    nonisolated static func searchSynchronously(for query: String) -> [SearchResult] {
        let normalizedQuery = query.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        let resourceKeys: Set<URLResourceKey> = [.isDirectoryKey, .contentModificationDateKey, .isHiddenKey]
        var matches: [SearchResult] = []

        // loop the three main user folders instead of walking the whole disk
        for root in searchRoots() {
            guard let enumerator = FileManager.default.enumerator(
                at: root,
                includingPropertiesForKeys: Array(resourceKeys),
                options: [.skipsPackageDescendants, .skipsHiddenFiles]
            ) else {
                continue
            }

            for case let url as URL in enumerator {
                if Task.isCancelled {
                    return []
                }

                guard let values = try? url.resourceValues(forKeys: resourceKeys),
                      values.isHidden != true else {
                    continue
                }

                let name = url.lastPathComponent.folding(
                    options: [.caseInsensitive, .diacriticInsensitive],
                    locale: .current
                )

                if name.contains(normalizedQuery) {
                    matches.append(
                        SearchResult(
                            url: url,
                            modifiedDate: values.contentModificationDate,
                            isDirectory: values.isDirectory ?? false
                        )
                    )
                }
            }
        }

        return matches
    }

    nonisolated static func searchRoots() -> [URL] {
        let manager = FileManager.default
        let containerFragment = "/Library/Containers/"

        let folderURLs = [
            manager.urls(for: .desktopDirectory, in: .userDomainMask).first,
            manager.urls(for: .documentDirectory, in: .userDomainMask).first,
            manager.urls(for: .downloadsDirectory, in: .userDomainMask).first
        ]
        .compactMap { $0 }
        .filter { !$0.path.contains(containerFragment) }

        if !folderURLs.isEmpty {
            return folderURLs
        }

        // this is the fallback
        guard let passwordEntry = getpwuid(getuid()),
              let homeDirectoryPointer = passwordEntry.pointee.pw_dir else {
            return []
        }

        let realHomeDirectory = URL(fileURLWithPath: String(cString: homeDirectoryPointer), isDirectory: true)

        return ["Desktop", "Documents", "Downloads"].map {
            realHomeDirectory.appendingPathComponent($0, isDirectory: true)
        }
    }
}

#Preview {
    ContentView()
}
