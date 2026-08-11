import AppKit
import Foundation

@MainActor
final class LayoutStore: ObservableObject {
    @Published private(set) var layout: DesktopLayout
    @Published private(set) var isEditing = false

    private let fileURL: URL

    init() {
        let applicationSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]
        fileURL = applicationSupport
            .appendingPathComponent("DesktopBox", isDirectory: true)
            .appendingPathComponent("layout.json")

        if let data = try? Data(contentsOf: fileURL),
           let savedLayout = try? JSONDecoder().decode(DesktopLayout.self, from: data),
           !savedLayout.zones.isEmpty {
            layout = savedLayout
        } else {
            layout = Self.defaultLayout()
            if !FileManager.default.fileExists(atPath: fileURL.path) {
                save()
            }
        }
    }

    func addFolder(_ url: URL, to zoneID: UUID) {
        guard let zoneIndex = layout.zones.firstIndex(where: { $0.id == zoneID }) else { return }

        let path = url.standardizedFileURL.path
        guard !layout.zones[zoneIndex].folders.contains(where: { $0.path == path }) else { return }

        layout.zones[zoneIndex].folders.append(FolderShortcut(id: UUID(), path: path))
        save()
    }

    func removeFolder(_ folderID: UUID, from zoneID: UUID) {
        guard let zoneIndex = layout.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        layout.zones[zoneIndex].folders.removeAll(where: { $0.id == folderID })
        save()
    }

    func addZone() -> Zone {
        let previousFrame = layout.zones.last?.frame ?? Self.defaultLayout().zones[0].frame
        let zone = Zone(
            id: UUID(),
            title: "New Zone",
            frame: ZoneFrame(
                x: previousFrame.x + 32,
                y: previousFrame.y - 32,
                width: previousFrame.width,
                height: previousFrame.height
            ),
            folders: []
        )
        layout.zones.append(zone)
        isEditing = true
        save()
        return zone
    }

    func deleteZone(_ zoneID: UUID) -> Bool {
        guard layout.zones.count > 1 else { return false }
        layout.zones.removeAll(where: { $0.id == zoneID })
        save()
        return true
    }

    func renameZone(_ zoneID: UUID, to title: String) {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty,
              let zoneIndex = layout.zones.firstIndex(where: { $0.id == zoneID }),
              layout.zones[zoneIndex].title != title else { return }
        layout.zones[zoneIndex].title = title
        save()
    }

    func toggleEditing() {
        isEditing.toggle()
    }

    func updateFrame(_ frame: ZoneFrame, for zoneID: UUID) {
        guard let zoneIndex = layout.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        layout.zones[zoneIndex].frame = frame
        save()
    }

    private func save() {
        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(layout) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func defaultLayout() -> DesktopLayout {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width = 420.0
        let height = 280.0

        return DesktopLayout(zones: [
            Zone(
                id: UUID(),
                title: "My Folders",
                frame: ZoneFrame(
                    x: screenFrame.minX + 80,
                    y: screenFrame.maxY - height - 80,
                    width: width,
                    height: height
                ),
                folders: []
            )
        ])
    }
}
