import CoreGraphics

/// Describes how a view looks while it is away, and how it moves there and back.
///
/// Start from a preset and change what you like, or build your own:
///
///     extension Kite {
///         static let drop = Kite.rise.with(\.offsetY, -60).with(\.bounce, 0.3)
///     }
public struct Kite: Sendable, Equatable {
    /// Horizontal distance from the resting position, in points. Positive is right.
    public var offsetX: Double
    /// Vertical distance from the resting position, in points. Positive is below.
    public var offsetY: Double
    /// Scale while the view is away.
    public var scale: Double
    /// Opacity while the view is away.
    public var opacity: Double
    /// Perceived length of the spring in seconds, as in SwiftUI's `Spring(duration:bounce:)`.
    public var duration: Double
    /// 0 settles without a bounce, values towards 1 bounce more, as in SwiftUI.
    public var bounce: Double
    /// Played on arrival when appearing, and at the start when going away.
    /// Only used when haptics are turned on.
    public var haptic: Haptic?

    public init(
        offsetX: Double = 0,
        offsetY: Double = 0,
        scale: Double = 1,
        opacity: Double = 0,
        duration: Double = systemDuration,
        bounce: Double = 0,
        haptic: Haptic? = nil
    ) {
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.scale = scale
        self.opacity = opacity
        self.duration = duration
        self.bounce = bounce
        self.haptic = haptic
    }

    /// The pace of the system's own present and dismiss, measured on iOS 27.3:
    /// a critically damped spring that is 95% there after about 0.25 seconds.
    public static let systemDuration = 0.344

    /// Floats up into place at the system's pace. The default for appearing.
    public static let rise = Kite(offsetY: 24, scale: 0.98, haptic: .soft).pace(.steady)
    /// Grows in place with a small bounce.
    public static let unfurl = Kite(scale: 0.92, haptic: .soft).pace(.gust)
    /// Is drawn back at the system's pace. The default for going away.
    public static let reelIn = Kite(offsetY: 12, scale: 0.96, haptic: .light).pace(.steady)
    /// Only fades.
    public static let fade = Kite().pace(.breeze)
    /// Comes down onto the screen from a little larger, exactly as a system alert does.
    /// Its partner for going away is `.alertAway`.
    public static let alert = Kite(scale: 1.2).pace(.alert)
    /// Fades without changing size, exactly as a system alert does.
    public static let alertAway = Kite().pace(.alert)
}

/// Settings for dragging a view away.
///
///     .show(when: $isOpen, .rise, drag: .down.with(\.distance, 200))
public struct KiteDrag: Sendable, Equatable {
    public enum Direction: Sendable { case up, down, left, right }

    /// The way the view is dragged to dismiss it.
    public var direction: Direction
    /// How far the view has to travel to be dismissed, in points.
    public var distance: Double
    /// How much a flick counts: seconds of travel at the release speed added to the distance.
    public var flick: Double
    /// Movement against `direction`: 0 blocks it, 1 follows the finger.
    public var resistance: Double
    /// How the view returns when it is let go too early.
    public var release: Kite
    /// Played when the finger crosses `distance`. Only used when haptics are turned on.
    public var haptic: Haptic?

    public init(
        _ direction: Direction,
        distance: Double = 120,
        flick: Double = 0.15,
        resistance: Double = 0.3,
        release: Kite = .rise,
        haptic: Haptic? = .rigid
    ) {
        self.direction = direction
        self.distance = distance
        self.flick = flick
        self.resistance = resistance
        self.release = release
        self.haptic = haptic
    }

    public static let down = KiteDrag(.down)
    public static let up = KiteDrag(.up)
    public static let left = KiteDrag(.left)
    public static let right = KiteDrag(.right)
}

/// A tap the user can feel.
public struct Haptic: Sendable, Equatable {
    public enum Style: Sendable { case light, medium, heavy, soft, rigid, success, warning, error }

    public var style: Style
    /// 0 to 1. Ignored by `success`, `warning` and `error`.
    public var intensity: Double

    public init(_ style: Style, intensity: Double = 1) {
        self.style = style
        self.intensity = intensity
    }

    public static let light = Haptic(.light)
    public static let medium = Haptic(.medium)
    public static let heavy = Haptic(.heavy)
    public static let soft = Haptic(.soft)
    public static let rigid = Haptic(.rigid)
    public static let success = Haptic(.success)
}

/// Lets any preset be adjusted in place.
public protocol Adjustable {}

extension Adjustable {
    /// A copy with one setting changed.
    public func with<Value>(_ setting: WritableKeyPath<Self, Value>, _ value: Value) -> Self {
        var copy = self
        copy[keyPath: setting] = value
        return copy
    }
}

extension Kite: Adjustable {}
extension KiteDrag: Adjustable {}
extension Haptic: Adjustable {}
