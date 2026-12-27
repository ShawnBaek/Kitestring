#if os(iOS)
import SwiftUI

extension View {
    /// Moves this view along with the `kiteZoom`, `KiteDrawer` or `KiteSheet` around it.
    ///
    ///     MenuRow().kiteFollows(.rise, timing: .step(index))   // rows arrive one by one
    ///
    /// - Parameters:
    ///   - kite: How the view looks while the container is closed.
    ///   - reversed: Shows the view while the container is closed instead.
    public func kiteFollows(
        _ kite: Kite = .fade,
        timing: KiteTiming = KiteTiming(from: 0.4),
        reversed: Bool = false
    ) -> some View {
        modifier(Follower(kite: kite, timing: timing, reversed: reversed))
    }
}

struct ContainerProgressKey: EnvironmentKey {
    static var defaultValue: Double { 1 }
}

extension EnvironmentValues {
    /// Progress of the surrounding `kiteZoom`, `KiteDrawer` or `KiteSheet`: 0 closed, 1 open.
    public internal(set) var kiteProgress: Double {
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
