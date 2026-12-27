#if os(iOS)
import SwiftUI

/// Settings for the light that sweeps over loading content.
public struct ShimmerStyle: Sendable, Adjustable {
    /// Seconds for one sweep.
    public var duration = 1.4
    /// Opacity of the content outside the light.
    public var dimmed = 0.4
    /// Width of the light compared to the content.
    public var width = 0.6

    public init() {}
    public static let standard = ShimmerStyle()
}

extension View {
    /// Sweeps a light over this view while `isActive`.
    ///
    ///     Text("Thinking...").shimmer()
    public func shimmer(_ isActive: Bool = true, style: ShimmerStyle = .standard) -> some View {
        modifier(ShimmerModifier(isActive: isActive, style: style))
    }
}

private struct ShimmerModifier: ViewModifier {
    let isActive: Bool
    let style: ShimmerStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.mask {
            if isActive, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1 / 60)) { timeline in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    let duration = max(style.duration, 0.1)
                    let phase = time.truncatingRemainder(dividingBy: duration) / duration
                    // From just outside one edge to just outside the other.
                    let start = -style.width + (1 + style.width) * phase
                    LinearGradient(
                        colors: [.black.opacity(style.dimmed), .black, .black.opacity(style.dimmed)],
                        startPoint: UnitPoint(x: start, y: 0.5),
                        endPoint: UnitPoint(x: start + style.width, y: 0.5)
                    )
                }
            } else {
                Color.black
            }
        }
    }
}
#endif
