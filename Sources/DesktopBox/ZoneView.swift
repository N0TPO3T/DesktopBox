import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ZoneView: View {
    @ObservedObject var store: LayoutStore
    let zoneID: UUID
    let onMove: @MainActor (CGSize, Bool) -> Void
    let onResize: @MainActor (CGSize, Bool) -> Void
    let onNewZone: @MainActor () -> Void
    let onDeleteZone: @MainActor () -> Void

    @State private var isDropTargeted = false
    @State private var draftTitle = ""

    private let columns = [GridItem(.adaptive(minimum: 88), spacing: 16)]

    private var zone: Zone? {
        store.layout.zones.first(where: { $0.id == zoneID })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                if store.isEditing {
                    TextField("Zone title", text: $draftTitle)
                        .textFieldStyle(.plain)
                        .font(.headline)
                        .onSubmit(commitTitle)
                } else {
                    Text(zone?.title ?? "My Folders")
                        .font(.headline)
                }
                Spacer()
                if store.isEditing {
                    Image(systemName: "move.3d")
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture()
                                .onChanged { onMove($0.translation, false) }
                                .onEnded { onMove($0.translation, true) }
                        )
                }
            }

            if zone?.folders.isEmpty != false {
                Spacer()
                Text("Drop folders here")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                        ForEach(zone?.folders ?? []) { folder in
                            FolderShortcutView(folder: folder) {
                                store.removeFolder(folder.id, from: zoneID)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(
                    isDropTargeted || store.isEditing ? Color.accentColor : Color.white.opacity(0.18),
                    lineWidth: isDropTargeted || store.isEditing ? 2 : 1
                )
        }
        .overlay(alignment: .bottomTrailing) {
            if store.isEditing {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture()
                            .onChanged { onResize($0.translation, false) }
                            .onEnded { onResize($0.translation, true) }
                    )
            }
        }
        .padding(1)
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted, perform: acceptDrop)
        .contextMenu {
            Button(store.isEditing ? "Done Editing" : "Edit Layout") {
                store.toggleEditing()
            }
            Button("New Zone", action: onNewZone)
            if store.isEditing {
                Divider()
                Button("Delete Zone", role: .destructive, action: onDeleteZone)
                    .disabled(store.layout.zones.count == 1)
            }
        }
        .onAppear {
            draftTitle = zone?.title ?? ""
        }
        .onChange(of: store.isEditing) { isEditing in
            if isEditing {
                draftTitle = zone?.title ?? ""
            } else {
                commitTitle()
            }
        }
    }

    private func acceptDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let url = fileURL(from: item), isDirectory(url) else { return }
            Task { @MainActor in
                store.addFolder(url, to: zoneID)
            }
        }
        return true
    }

    private func fileURL(from item: NSSecureCoding?) -> URL? {
        if let url = item as? URL {
            return url
        }
        if let data = item as? Data {
            return URL(dataRepresentation: data, relativeTo: nil)
        }
        return nil
    }

    private func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }

    private func commitTitle() {
        store.renameZone(zoneID, to: draftTitle)
        draftTitle = zone?.title ?? ""
    }
}

private struct FolderShortcutView: View {
    let folder: FolderShortcut
    let onRemove: () -> Void

    private var url: URL {
        URL(fileURLWithPath: folder.path, isDirectory: true)
    }

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: folder.path))
                .resizable()
                .interpolation(.high)
                .frame(width: 54, height: 54)

            Text(url.lastPathComponent)
                .font(.caption)
                .lineLimit(2)
                .truncationMode(.tail)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 84)
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            NSWorkspace.shared.open(url)
        }
        .contextMenu {
            Button("Remove", role: .destructive, action: onRemove)
        }
    }
}
