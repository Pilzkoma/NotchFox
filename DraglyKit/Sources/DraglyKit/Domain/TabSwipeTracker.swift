import CoreGraphics

/// Turns one two-finger trackpad swipe into at most one tab switch, plus a damped offset for live feedback.
public struct TabSwipeTracker: Sendable {
    public enum Direction: Sendable { case previous, next }

    public let threshold: CGFloat
    /// How far the content follows the fingers, damped like a rubber band.
    public private(set) var offset: CGFloat = 0

    private var travelX: CGFloat = 0
    private var travelY: CGFloat = 0
    private var didSwitch = false

    public init(threshold: CGFloat = 50) {
        self.threshold = threshold
    }

    public mutating func begin() {
        self = TabSwipeTracker(threshold: threshold)
    }

    /// - Parameter fingerDeltaX: horizontal finger movement, positive to the right.
    /// - Returns: the direction to switch, once per swipe, when the swipe passes the threshold.
    public mutating func update(
        fingerDeltaX: CGFloat, deltaY: CGFloat, canGo: (Direction) -> Bool
    ) -> Direction? {
        guard !didSwitch else { return nil }
        travelX += fingerDeltaX
        travelY += deltaY
        // Vertical swipes open and close the notch; leave them alone.
        guard abs(travelX) > abs(travelY) * 1.5 else {
            offset = 0
            return nil
        }
        // Fingers moving left reveal the next tab, like swiping between pages.
        let direction: Direction = travelX < 0 ? .next : .previous
        let available = canGo(direction)
        if available, abs(travelX) >= threshold {
            didSwitch = true
            offset = 0
            return direction
        }
        offset = Self.rubberBand(travelX, limit: available ? threshold : threshold / 3)
        return nil
    }

    public mutating func end() {
        begin()
    }

    private static func rubberBand(_ x: CGFloat, limit: CGFloat) -> CGFloat {
        let magnitude = limit * (1 - 1 / (1 + abs(x) / limit))
        return x < 0 ? -magnitude : magnitude
    }
}
