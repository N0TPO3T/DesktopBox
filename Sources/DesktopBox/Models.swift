import Foundation

struct DesktopLayout: Codable {
    var zones: [Zone]
}

struct Zone: Codable, Identifiable {
    var id: UUID
    var title: String
    var frame: ZoneFrame
    var folders: [FolderShortcut]
}

struct ZoneFrame: Codable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double
}

struct FolderShortcut: Codable, Identifiable, Equatable {
    var id: UUID
    var path: String
}
