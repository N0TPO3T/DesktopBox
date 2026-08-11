# DesktopBox

DesktopBox is a lightweight personal macOS desktop folder launcher built with SwiftUI and AppKit.

It places translucent Zones on the desktop. Drag Finder folders into a Zone to create shortcuts, then double-click a shortcut to open the original folder in Finder. DesktopBox never moves, renames, or deletes the original folders.

## Features

- Multiple movable and resizable desktop Zones
- Finder folder drag and drop
- Native folder icons and automatic grid layout
- Persistent Zone positions, sizes, titles, and shortcuts
- Menu bar controls for creating, editing, hiding, and showing Zones
- Quick folder access from the menu bar, grouped by Zone
- No Dock icon or traditional main window

## Install

The release build requires an Apple Silicon Mac running macOS 13 or later.

1. Download `DesktopBox-v0.1.0-macos-arm64.zip` from [Releases](../../releases).
2. Unzip it and move `DesktopBox.app` to `/Applications`.
3. On first launch, Control-click the app and choose **Open**. The app is ad-hoc signed but is not notarized with an Apple Developer certificate.

DesktopBox appears in the menu bar after launch. It does not start automatically at login.

## Usage

- Drag a Finder folder into a Zone to add a shortcut.
- Double-click a shortcut to open the folder.
- Right-click a shortcut and choose **Remove** to remove only the shortcut.
- Use **Edit Layout** from the menu bar to rename, move, resize, or delete Zones.
- Expand a Zone in the menu bar to open one of its folders directly.

Layout data is stored locally at:

```text
~/Library/Application Support/DesktopBox/layout.json
```

## Build from source

```bash
swift build -c release
```

The project has no third-party dependencies.
