#if os(iOS)
import Combine
import UIKit

/// Progress between 0 and 1 that follows a finger or a spring, and can switch
/// between them at any moment without a jump.
@MainActor
public final class KiteProgress: ObservableObject {
    @Published public private(set) var value: Double
    /// Where the progress is heading: 0 or 1.
    public private(set) var isOpen: Bool
    public private(set) var isDragging = false
    /// Spring and haptic used to open and close.
    public var motion: Kite
    /// Played when a drag crosses the middle. Only used when haptics are turned on.
    public var crossingHaptic: Haptic? = .rigid
    public var haptics = false
    public var onChange: ((Double) -> Void)?

    private var spring: Spring
    private var start = 0.0
    private var ticker: Ticker?

    public init(isOpen: Bool = false, motion: Kite = .rise) {
        self.isOpen = isOpen
        self.motion = motion
        value = isOpen ? 1 : 0
        spring = Spring(isOpen ? 1 : 0)
    }

    public func open(_ open: Bool = true, animated: Bool = true) {
        guard !isDragging, open != isOpen || spring.target != (open ? 1 : 0) else { return }
        if haptics { motion.haptic?.play() }
        head(open, animated: animated)
    }

    public func beginDrag() {
        guard !isDragging else { return }
        isDragging = true
        ticker = nil
        spring.velocity = 0
        start = spring.value
        if haptics { crossingHaptic?.prepare() }
    }

    /// `change` is the distance since the drag began, as a fraction of the whole way.
    public func drag(by change: Double) {
        guard isDragging else { return }
        let raw = start + change
        // Follow loosely beyond both ends.
        let next = raw < 0 ? raw * 0.2 : raw > 1 ? 1 + (raw - 1) * 0.2 : raw
        if haptics, (next > 0.5) != (spring.value > 0.5) { crossingHaptic?.play() }
        spring.value = next
        publish()
    }

    /// `velocity` is in whole ways per second.
    public func endDrag(velocity: Double) {
        guard isDragging else { return }
        isDragging = false
        spring.velocity = velocity
        head(spring.value + velocity * 0.15 > 0.5, animated: true)
    }

    package func advance(by time: Double) {
        spring.advance(by: time)
        if spring.settle(within: 0.0005) { ticker = nil }
        publish()
    }

    private func head(_ open: Bool, animated: Bool) {
        isOpen = open
        spring.target = open ? 1 : 0
        spring.duration = motion.duration
        spring.bounce = motion.bounce
        if animated {
            if ticker == nil { ticker = Ticker { [weak self] in self?.advance(by: $0) } }
        } else {
            ticker = nil
            spring.finish()
            publish()
        }
    }

    private func publish() {
        if value != spring.value { value = spring.value }
        onChange?(value)
    }
}
#endif
