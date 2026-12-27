/// How fast something moves, and how much it bounces. Named after the wind.
///
///     .rise.pace(.gust)                      // on any Kite
///     withAnimation(.breeze) { … }           // on any SwiftUI change
///     UIView.animate(pace: .breeze) { … }          // on any UIKit change
public struct Pace: Sendable, Equatable {
    /// Perceived length in seconds, as in SwiftUI's `Spring(duration:bounce:)`.
    public var duration: Double
    /// 0 settles without a bounce, values towards 1 bounce more.
    public var bounce: Double

    public init(duration: Double, bounce: Double = 0) {
        self.duration = duration
        self.bounce = bounce
    }

    /// The system's own pace for present and dismiss, measured on iOS 27.3. The default.
    public static let steady = Pace(duration: Kite.systemDuration)
    /// The pace of the system's alert and of the dimming behind it, measured on iOS 27.3.
    public static let alert = Pace(duration: 0.275)
    /// Light and quick. For small things: buttons, toggles, icons.
    public static let breeze = Pace(duration: 0.25)
    /// Quick with a small bounce. For things that ask for attention: cards, banners.
    public static let gust = Pace(duration: 0.35, bounce: 0.2)
    /// Slow and calm. For backgrounds and large, quiet changes.
    public static let drift = Pace(duration: 0.6)
    /// Swings past and back. For rare, happy moments: a like, a goal reached.
    public static let swoop = Pace(duration: 0.5, bounce: 0.35)
}

extension Pace: Adjustable {}

extension Kite {
    /// The same motion at another pace.
    public func pace(_ pace: Pace) -> Kite {
        with(\.duration, pace.duration).with(\.bounce, pace.bounce)
    }
}

#if os(iOS)
import SwiftUI

extension Animation {
    /// A spring at one of Kitestring's paces.
    public static func pace(_ pace: Pace) -> Animation {
        .spring(response: pace.duration, dampingFraction: 1 - pace.bounce)
    }

    /// The system's own pace for present and dismiss.
    public static var steady: Animation { .pace(.steady) }
    /// Light and quick. For small things: buttons, toggles, icons.
    public static var breeze: Animation { .pace(.breeze) }
    /// Quick with a small bounce. For things that ask for attention.
    public static var gust: Animation { .pace(.gust) }
    /// Slow and calm. For backgrounds and large, quiet changes.
    public static var drift: Animation { .pace(.drift) }
    /// Swings past and back. For rare, happy moments.
    public static var swoop: Animation { .pace(.swoop) }
}

extension UIView {
    /// Animates changes at one of Kitestring's paces. Can be interrupted and reversed.
    public static func animate(
        pace: Pace,
        animations: @escaping () -> Void,
        completion: (() -> Void)? = nil
    ) {
        // A unit mass on the spring that `duration` and `bounce` describe.
        let omega = 2 * Double.pi / max(pace.duration, 0.01)
        let spring = UISpringTimingParameters(
            mass: 1, stiffness: omega * omega, damping: 2 * (1 - pace.bounce) * omega, initialVelocity: .zero
        )
        let animator = UIViewPropertyAnimator(duration: 0, timingParameters: spring)
        animator.addAnimations(animations)
        if let completion { animator.addCompletion { _ in completion() } }
        animator.startAnimation()
    }
}
#endif
