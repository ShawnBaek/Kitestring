#if os(iOS)
import SwiftUI

extension View {
    /// Shows this view step by step as the surrounding `zoomCover`, `KiteDrawer`, `KiteSheet` or
    /// `scrollProgress` goes from 0 to 1. It follows the finger, forwards and backwards.
    ///
    ///     MenuRow().showWithProgress(.rise, timing: .step(index))   // rows arrive one by one
    ///
    /// - Parameters:
    ///   - kite: How the view looks at 0.
    ///   - timing: The part of the way in which it changes.
    public func showWithProgress(_ kite: Kite = .fade, timing: KiteTiming = KiteTiming(from: 0.4)) -> some View {
        modifier(Follower(kite: kite, timing: timing, reversed: false))
    }

    /// Hides this view step by step as the progress around it goes from 0 to 1. The opposite of `showWithProgress`.
    ///
    ///     SearchBar().hideWithProgress(.fade)    // only while the sheet is lowered
    public func hideWithProgress(_ kite: Kite = .fade, timing: KiteTiming = KiteTiming(from: 0.4)) -> some View {
        modifier(Follower(kite: kite, timing: timing, reversed: true))
    }
}

struct ContainerProgressKey: EnvironmentKey {
    static var defaultValue: Double { 1 }
}

extension EnvironmentValues {
    /// Progress of the surrounding `zoomCover`, `KiteDrawer` or `KiteSheet`: 0 closed, 1 open.
    public package(set) var kiteProgress: Double {
        get { self[ContainerProgressKey.self] }
        set { self[ContainerProgressKey.self] = newValue }
    }
}

private struct Follower: ViewModifier {
    let kite: Kite
    let timing: KiteTiming
    let reversed: Bool
    @Environment(\.kiteProgress) private var progress
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let along = timing(progress)
        let t = reversed ? 1 - along : along
        let away = reduceMotion ? Kite.fade : kite
        content
            .scaleEffect(mix(away.scale, 1, t))
            .offset(x: mix(away.offsetX, 0, t), y: mix(away.offsetY, 0, t))
            .opacity(min(max(mix(away.opacity, 1, t), 0), 1))
            .allowsHitTesting(t > 0.5)
            .accessibilityHidden(t < 0.5)
    }
}
#endif
