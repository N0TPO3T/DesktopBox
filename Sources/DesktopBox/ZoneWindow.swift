import AppKit

final class ZoneWindow: NSWindow {
    private var moveStartFrame: NSRect?
    private var resizeStartFrame: NSRect?

    override var canBecomeKey: Bool { true }

    init(frame: ZoneFrame) {
        super.init(
            contentRect: NSRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        // Stay above Finder's desktop drop target so drops reach this window,
        // while remaining far below all normal application windows.
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    }

    func applyMove(translation: CGSize, ended: Bool) -> ZoneFrame {
        if moveStartFrame == nil {
            moveStartFrame = frame
        }

        let startFrame = moveStartFrame ?? frame
        var nextFrame = startFrame
        nextFrame.origin.x += translation.width
        nextFrame.origin.y -= translation.height
        setFrame(nextFrame, display: true)

        if ended {
            moveStartFrame = nil
        }
        return zoneFrame
    }

    func applyResize(translation: CGSize, ended: Bool) -> ZoneFrame {
        if resizeStartFrame == nil {
            resizeStartFrame = frame
        }

        let startFrame = resizeStartFrame ?? frame
        let width = max(260, startFrame.width + translation.width)
        let height = max(180, startFrame.height + translation.height)
        let nextFrame = NSRect(
            x: startFrame.minX,
            y: startFrame.maxY - height,
            width: width,
            height: height
        )
        setFrame(nextFrame, display: true)

        if ended {
            resizeStartFrame = nil
        }
        return zoneFrame
    }

    private var zoneFrame: ZoneFrame {
        ZoneFrame(
            x: frame.origin.x,
            y: frame.origin.y,
            width: frame.width,
            height: frame.height
        )
    }
}
