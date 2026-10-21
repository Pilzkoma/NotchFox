import Foundation
import Testing
@testable import DraglyKit

struct TabSwipeTrackerTests {
    @Test func fingersMovingLeftSwitchToTheNextTabOnce() {
        var tracker = TabSwipeTracker(threshold: 50)
        tracker.begin()
        var switches: [TabSwipeTracker.Direction] = []
        for _ in 0..<10 {
            if let direction = tracker.update(fingerDeltaX: -10, deltaY: 0, canGo: { _ in true }) {
                switches.append(direction)
            }
        }
        #expect(switches == [.next])
    }

    @Test func fingersMovingRightSwitchToThePreviousTab() {
        var tracker = TabSwipeTracker(threshold: 50)
        tracker.begin()
        let direction = tracker.update(fingerDeltaX: 60, deltaY: 0, canGo: { _ in true })
        #expect(direction == .previous)
    }

    @Test func onlyRubberBandsWhenThereIsNoTabInThatDirection() {
        var tracker = TabSwipeTracker(threshold: 50)
        tracker.begin()
        let direction = tracker.update(fingerDeltaX: -200, deltaY: 0, canGo: { $0 == .previous })
        #expect(direction == nil)
        #expect(tracker.offset < 0)
        #expect(abs(tracker.offset) < 50)
    }

    @Test func ignoresMostlyVerticalGestures() {
        var tracker = TabSwipeTracker(threshold: 50)
        tracker.begin()
        let direction = tracker.update(fingerDeltaX: -60, deltaY: 120, canGo: { _ in true })
        #expect(direction == nil)
        #expect(tracker.offset == 0)
    }

    @Test func endingResetsTheOffset() {
        var tracker = TabSwipeTracker(threshold: 50)
        tracker.begin()
        _ = tracker.update(fingerDeltaX: -30, deltaY: 0, canGo: { _ in true })
        #expect(tracker.offset != 0)
        tracker.end()
        #expect(tracker.offset == 0)
    }
}
