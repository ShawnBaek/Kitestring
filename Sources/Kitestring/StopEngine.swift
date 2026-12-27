#if os(iOS)
import SwiftUI

/// Moves between several resting heights, following a finger or a spring.
/// One spring for the height, in points, so a finger's speed carries over as it is.
@MainActor
package final class StopEngine: ObservableObject {
    /// Nothing until the size of the screen is known.
    @Published package private(set) var height: CGFloat?
    package private(set) var isDragging = false
    package var motion = Kite.rise
    package var haptics = false

    private var heights: [CGFloat] = []
    private var target = 0
    private var spring = Spring(0)
    private var start = 0.0
    private var ticker: Ticker?

    package init() {}

    /// 0 at the first stop, 1 at the last, and evenly spread in between.
    package static func progress(of height: CGFloat, in heights: [CGFloat]) -> Double {
        guard heights.count > 1 else { return 1 }
        let next = heights.dropFirst().dropLast().firstIndex { height < $0 } ?? heights.count - 1
        let (low, high) = (heights[next - 1], heights[next])
        return (Double(next - 1) + Double((height - low) / max(high - low, 1))) / Double(heights.count - 1)
    }

    /// Without motion: for the first appearance and for rotation.
    package func place(heights: [CGFloat], at index: Int) {
        self.heights = heights
        target = index
        ticker = nil
        isDragging = false
        spring.target = Double(heights[index])
        spring.finish()
        publish()
    }

    package func head(to index: Int) {
        guard !isDragging, heights.indices.contains(index), index != target else { return }
        if haptics { motion.haptic?.play() }
        go(to: index)
    }

    package func beginDrag() {
        isDragging = true
        ticker = nil
        spring.velocity = 0
        start = spring.value
        if haptics { Haptic.rigid.prepare() }
    }

    package func drag(by change: CGFloat) {
        guard isDragging, let low = heights.first.map(Double.init), let high = heights.last.map(Double.init) else { return }
        let raw = start + Double(change)
        let next = raw < low ? low + (raw - low) * 0.2 : raw > high ? high + (raw - high) * 0.2 : raw
        if haptics, nearest(to: next) != nearest(to: spring.value) { Haptic.rigid.play() }
        spring.value = next
        publish()
    }

    /// Lands on the stop the throw would reach. Returns its index.
    package func endDrag(velocity: CGFloat) -> Int {
        isDragging = false
        spring.velocity = Double(velocity)
        let index = nearest(to: spring.value + Double(velocity) * 0.15)
        go(to: index)
        return index
    }

    package func advance(by time: Double) {
        spring.advance(by: time)
        if spring.settle(within: 0.1) { ticker = nil }
        publish()
    }

    private func go(to index: Int) {
        target = index
        spring.target = Double(heights[index])
        spring.duration = motion.duration
        spring.bounce = motion.bounce
        if ticker == nil { ticker = Ticker { [weak self] in self?.advance(by: $0) } }
    }

    private func nearest(to value: Double) -> Int {
        heights.indices.min { abs(Double(heights[$0]) - value) < abs(Double(heights[$1]) - value) } ?? 0
    }

    private func publish() {
        let next = CGFloat(spring.value)
        if height != next { height = next }
    }
}
#endif
