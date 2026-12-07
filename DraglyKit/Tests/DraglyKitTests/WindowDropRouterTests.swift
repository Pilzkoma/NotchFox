import AppKit
import Testing
@testable import DraglyKit

/// The router decides at drag time which target is under the pointer, so a target that moved after it was
/// registered must still receive drops at its new place (the shelf stopped accepting drops after display changes).
@MainActor
struct WindowDropRouterTests {
    private let files: [NSPasteboard.PasteboardType] = [.fileURL]

    private func window() -> NSWindow {
        NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
                 styleMask: [.borderless], backing: .buffered, defer: true)
    }

    private func anchor(_ frame: NSRect, in window: NSWindow) -> DropAnchorView {
        let anchor = DropAnchorView(frame: frame)
        anchor.types = [.fileURL]
        window.contentView?.addSubview(anchor)
        return anchor
    }

    private func windowPoint(_ local: NSPoint, in anchor: DropAnchorView) -> NSPoint {
        anchor.convert(local, to: nil)
    }

    @Test func routerSitsAboveTheContentViewNotInsideIt() throws {
        let window = window()
        _ = anchor(NSRect(x: 0, y: 0, width: 100, height: 100), in: window)
        let router = WindowDropRouter.router(for: window)
        #expect(router.superview !== window.contentView)
        #expect(router.superview?.subviews.last === router)
    }

    @Test func picksTheTargetUnderThePointer() {
        let window = window()
        let left = anchor(NSRect(x: 0, y: 0, width: 100, height: 100), in: window)
        let right = anchor(NSRect(x: 200, y: 0, width: 100, height: 100), in: window)
        let router = WindowDropRouter.router(for: window)
        #expect(router.target(at: windowPoint(NSPoint(x: 50, y: 50), in: left), pasteboardTypes: files) === left)
        #expect(router.target(at: windowPoint(NSPoint(x: 50, y: 50), in: right), pasteboardTypes: files) === right)
        #expect(router.target(at: NSPoint(x: 150, y: 50), pasteboardTypes: files) == nil)
    }

    @Test func followsATargetThatMovedAfterRegistering() {
        let window = window()
        let target = anchor(NSRect(x: 0, y: 0, width: 100, height: 100), in: window)
        let router = WindowDropRouter.router(for: window)
        target.setFrameOrigin(NSPoint(x: 250, y: 0))
        #expect(router.target(at: NSPoint(x: 50, y: 50), pasteboardTypes: files) == nil)
        #expect(router.target(at: windowPoint(NSPoint(x: 50, y: 50), in: target), pasteboardTypes: files) === target)
    }

    @Test func ignoresHiddenRemovedAndMismatchedTargets() {
        let window = window()
        let target = anchor(NSRect(x: 0, y: 0, width: 100, height: 100), in: window)
        let router = WindowDropRouter.router(for: window)
        let point = windowPoint(NSPoint(x: 50, y: 50), in: target)
        #expect(router.target(at: point, pasteboardTypes: [.string]) == nil)
        target.isHidden = true
        #expect(router.target(at: point, pasteboardTypes: files) == nil)
        target.isHidden = false
        target.removeFromSuperview()
        #expect(router.target(at: point, pasteboardTypes: files) == nil)
    }
}
