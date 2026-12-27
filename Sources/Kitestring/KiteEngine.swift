#if os(iOS)
import UIKit

/// Drives one view for both SwiftUI and UIKit. Every change starts from the current
/// position and velocity, so a motion can be reversed or grabbed at any moment.
@MainActor
final class KiteEngine: ObservableObject {
    struct Pose: Equatable {
        var x: Double = 0
        var y: Double = 0
        var scale: Double = 1
        var opacity: Double = 1
    }

    @Published private(set) var pose = Pose(opacity: 0)
    /// False once the view is completely gone.
    @Published private(set) var isPresent = false
    private(set) var isShown = false
    private(set) var isDragging = false

    var dismissKite = Kite.reelIn
    var dragSettings = KiteDrag.down
    var playsHaptics = false
    /// Whether a dragged view goes away from where it was let go, or to its own place.
    var leavesFromDrag = true
    var onRender: (() -> Void)?
    var onHidden: (() -> Void)?
    /// Replaced by tests.
    var play: (Haptic) -> Void = { $0.play() }

    private var x = Spring(0)
    private var y = Spring(0)
    private var scale = Spring(1)
    private var opacity = Spring(0)
    private var dragStart = 0.0
    private var isPastDistance = false
    private var arrival: (haptic: Haptic, remaining: Double)?
    private var ticker: Ticker?
    /// Seconds to stay away before appearing.
    private var wait = 0.0

    /// Puts the engine at rest without animating.
    func reset(shown: Bool) {
        ticker = nil
        arrival = nil
        wait = 0
        isDragging = false
        isShown = shown
        x = Spring(0)
        y = Spring(0)
        scale = Spring(1)
        opacity = Spring(shown ? 1 : 0)
        isPresent = shown
        publish()
    }

    func show(_ kite: Kite, after delay: Double = 0) {
        guard !isShown else { return }
        isShown = true
        let kite = kite.resolved
        if !isPresent {
            x = Spring(kite.offsetX)
            y = Spring(kite.offsetY)
            scale = Spring(kite.scale)
            opacity = Spring(kite.opacity)
            isPresent = true
            wait = delay
        }
        aim(Pose(), kite)
        // The spring is visually home at about 70% of its duration.
        arrival = kite.haptic.map { ($0, kite.duration * 0.7) }
    }

    func hide() {
        guard isShown else { return }
        isShown = false
        isDragging = false
        arrival = nil
        wait = 0
        let kite = dismissKite.resolved
        // After a drag, keep going from where the finger let go.
        let past = leavesFromDrag ? max(along, 0) : 0
        let (dx, dy) = dragSettings.isVertical
            ? (0, past * dragSettings.sign) : (past * dragSettings.sign, 0)
        aim(Pose(x: dx + kite.offsetX, y: dy + kite.offsetY, scale: kite.scale, opacity: kite.opacity), kite)
        if let haptic = kite.haptic { feel(haptic) }
    }

    func beginDrag() {
        guard isPresent, !isDragging else { return }
        isDragging = true
        // Catching a view on its way out brings it back.
        isShown = true
        arrival = nil
        aim(Pose(), dragSettings.release.resolved)
        dragStart = along
        if dragStart < 0 { dragStart = dragSettings.resistance > 0 ? dragStart / dragSettings.resistance : 0 }
        isPastDistance = along > dragSettings.distance
        self[keyPath: dragAxis].velocity = 0
    }

    func drag(x: Double, y: Double) {
        guard isDragging else { return }
        let raw = dragStart + (dragSettings.isVertical ? y : x) * dragSettings.sign
        let next = raw < 0 ? raw * dragSettings.resistance : raw
        self[keyPath: dragAxis].value = next * dragSettings.sign
        let past = next > dragSettings.distance
        if past != isPastDistance, let haptic = dragSettings.haptic { feel(haptic) }
        isPastDistance = past
        publish()
    }

    /// Lets go, passing the finger's velocity on to the spring.
    func endDrag(velocityX: Double, velocityY: Double) {
        guard isDragging else { return }
        isDragging = false
        let velocity = (dragSettings.isVertical ? velocityY : velocityX) * dragSettings.sign
        self[keyPath: dragAxis].velocity = velocity * dragSettings.sign * (along < 0 ? dragSettings.resistance : 1)
        if along + velocity * dragSettings.flick > dragSettings.distance {
            hide()
        } else {
            aim(Pose(), dragSettings.release.resolved)
        }
    }

    /// Jumps to the end of the current motion.
    func finish() {
        if ticker != nil { reset(shown: isShown) }
    }

    /// Moves time forward. Called by the display link, and directly by tests.
    func advance(by time: Double) {
        if wait > 0 {
            wait -= time
            return
        }
        let held = isDragging ? dragAxis : nil
        var settled = true
        for (spring, tolerance) in [(\KiteEngine.x, 0.1), (\.y, 0.1), (\.scale, 0.001), (\.opacity, 0.001)]
        where spring != held {
            self[keyPath: spring].advance(by: time)
            settled = self[keyPath: spring].settle(within: tolerance) && settled
        }

        if let (haptic, remaining) = arrival {
            arrival = remaining > time ? (haptic, remaining - time) : nil
            if arrival == nil { feel(haptic) }
        }

        if settled, arrival == nil { ticker = nil }
        if settled, !isShown {
            reset(shown: false)
            onHidden?()
        } else {
            publish()
        }
    }

    private var dragAxis: ReferenceWritableKeyPath<KiteEngine, Spring> { dragSettings.isVertical ? \.y : \.x }

    /// Position in the drag direction.
    private var along: Double { self[keyPath: dragAxis].value * dragSettings.sign }

    private func feel(_ haptic: Haptic) {
        if playsHaptics { play(haptic) }
    }

    private func aim(_ target: Pose, _ kite: Kite) {
        x.target = target.x
        y.target = target.y
        scale.target = target.scale
        opacity.target = target.opacity
        for spring in [\KiteEngine.x, \.y, \.scale, \.opacity] {
            self[keyPath: spring].duration = kite.duration
            self[keyPath: spring].bounce = kite.bounce
        }
        if ticker == nil {
            ticker = Ticker { [weak self] in self?.advance(by: $0) }
        }
        publish()
    }

    private func publish() {
        let next = Pose(
            x: x.value, y: y.value, scale: scale.value,
            opacity: min(max(opacity.value, 0), 1)
        )
        if next != pose { pose = next }
        onRender?()
    }
}

private extension Kite {
    /// Without movement when the user prefers reduced motion.
    @MainActor var resolved: Kite {
        guard UIAccessibility.isReduceMotionEnabled else { return self }
        return Kite(duration: min(duration, Kite.fade.duration), haptic: haptic)
    }
}

private extension KiteDrag {
    var isVertical: Bool { direction == .up || direction == .down }
    var sign: Double { direction == .down || direction == .right ? 1 : -1 }
}
#endif
