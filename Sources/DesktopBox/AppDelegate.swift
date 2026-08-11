import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var layoutStore: LayoutStore?
    private var zoneWindows: [UUID: ZoneWindow] = [:]
    private var statusItem: NSStatusItem?
    private var zonesHidden = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let store = LayoutStore()
        layoutStore = store

        for zone in store.layout.zones {
            showWindow(for: zone, store: store)
        }
        configureMenuBar()
    }

    private func showWindow(for zone: Zone, store: LayoutStore) {
        let window = ZoneWindow(frame: zone.frame)
        window.contentView = NSHostingView(rootView: ZoneView(
            store: store,
            zoneID: zone.id,
            onMove: { [weak window] translation, ended in
                guard let frame = window?.applyMove(translation: translation, ended: ended), ended else { return }
                store.updateFrame(frame, for: zone.id)
            },
            onResize: { [weak window] translation, ended in
                guard let frame = window?.applyResize(translation: translation, ended: ended), ended else { return }
                store.updateFrame(frame, for: zone.id)
            },
            onNewZone: { [weak self] in
                let newZone = store.addZone()
                self?.showWindow(for: newZone, store: store)
            },
            onDeleteZone: { [weak self] in
                guard store.deleteZone(zone.id) else { return }
                self?.zoneWindows.removeValue(forKey: zone.id)?.close()
            }
        ))
        window.orderFrontRegardless()
        zoneWindows[zone.id] = window
    }

    @MainActor private func configureMenuBar() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(
            systemSymbolName: "square.grid.2x2",
            accessibilityDescription: "DesktopBox"
        )
        statusItem.button?.toolTip = "DesktopBox"

        let menu = NSMenu()
        menu.delegate = self
        rebuildMenu(menu)

        statusItem.menu = menu
        self.statusItem = statusItem
    }

    @MainActor @objc private func createZone() {
        guard let store = layoutStore else { return }
        let zone = store.addZone()
        showWindow(for: zone, store: store)

        if zonesHidden {
            zonesHidden = false
            showAllZones()
        }
    }

    @MainActor @objc private func toggleEditing() {
        layoutStore?.toggleEditing()
    }

    @MainActor @objc private func toggleZoneVisibility() {
        if zonesHidden {
            showAllZones()
        } else {
            zoneWindows.values.forEach { $0.orderOut(nil) }
        }
        zonesHidden.toggle()
    }

    @MainActor @objc private func openFolder(_ sender: NSMenuItem) {
        guard let path = sender.representedObject as? String else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: path, isDirectory: true))
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    @MainActor func menuNeedsUpdate(_ menu: NSMenu) {
        rebuildMenu(menu)
    }

    private func showAllZones() {
        zoneWindows.values.forEach { $0.orderFrontRegardless() }
    }

    @MainActor private func rebuildMenu(_ menu: NSMenu) {
        menu.removeAllItems()

        let newZoneItem = NSMenuItem(title: "New Zone", action: #selector(createZone), keyEquivalent: "")
        newZoneItem.target = self
        menu.addItem(newZoneItem)

        let editTitle = layoutStore?.isEditing == true ? "Done Editing" : "Edit Layout"
        let editItem = NSMenuItem(title: editTitle, action: #selector(toggleEditing), keyEquivalent: "")
        editItem.target = self
        menu.addItem(editItem)

        let visibilityTitle = zonesHidden ? "Show Zones" : "Hide Zones"
        let visibilityItem = NSMenuItem(title: visibilityTitle, action: #selector(toggleZoneVisibility), keyEquivalent: "")
        visibilityItem.target = self
        menu.addItem(visibilityItem)

        menu.addItem(.separator())

        for zone in layoutStore?.layout.zones ?? [] {
            let zoneItem = NSMenuItem(title: zone.title, action: nil, keyEquivalent: "")
            let folderMenu = NSMenu(title: zone.title)

            if zone.folders.isEmpty {
                folderMenu.addItem(NSMenuItem(title: "No Folders", action: nil, keyEquivalent: ""))
            } else {
                for folder in zone.folders {
                    let url = URL(fileURLWithPath: folder.path, isDirectory: true)
                    let folderItem = NSMenuItem(
                        title: url.lastPathComponent,
                        action: #selector(openFolder(_:)),
                        keyEquivalent: ""
                    )
                    folderItem.target = self
                    folderItem.representedObject = folder.path

                    let icon = NSWorkspace.shared.icon(forFile: folder.path)
                    icon.size = NSSize(width: 16, height: 16)
                    folderItem.image = icon
                    folderMenu.addItem(folderItem)
                }
            }

            zoneItem.submenu = folderMenu
            menu.addItem(zoneItem)
        }

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
