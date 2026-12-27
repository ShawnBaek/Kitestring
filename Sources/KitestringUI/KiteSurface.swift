#if os(iOS)
import SwiftUI

/// The look of a card or image frame that changes shape during a `KiteMorph`.
public struct KiteSurface: Adjustable {
    public var color: Color
    public var radius: CGFloat
    public var borderColor: Color
    public var borderWidth: CGFloat
    public var shadowColor: Color
    public var shadowRadius: CGFloat
    public var shadowY: CGFloat

    public init(
        _ color: Color = .clear,
        radius: CGFloat = 0,
        borderColor: Color = .clear,
        borderWidth: CGFloat = 0,
        shadowColor: Color = .clear,
        shadowRadius: CGFloat = 0,
        shadowY: CGFloat = 0
    ) {
        self.color = color
        self.radius = radius
        self.borderColor = borderColor
        self.borderWidth = borderWidth
        self.shadowColor = shadowColor
        self.shadowRadius = shadowRadius
        self.shadowY = shadowY
    }

    func mixed(with other: KiteSurface, _ t: Double, in traits: UITraitCollection) -> KiteSurface {
        KiteSurface(
            Color(uiColor: mix(UIColor(color), UIColor(other.color), t, in: traits)),
            radius: max(mix(radius, other.radius, t), 0),
            borderColor: Color(uiColor: mix(UIColor(borderColor), UIColor(other.borderColor), t, in: traits)),
            borderWidth: max(mix(borderWidth, other.borderWidth, t), 0),
            shadowColor: Color(uiColor: mix(UIColor(shadowColor), UIColor(other.shadowColor), t, in: traits)),
            shadowRadius: max(mix(shadowRadius, other.shadowRadius, t), 0),
            shadowY: mix(shadowY, other.shadowY, t)
        )
    }
}

func mix(_ a: UIColor, _ b: UIColor, _ t: Double, in traits: UITraitCollection) -> UIColor {
    func parts(_ color: UIColor) -> [CGFloat] {
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a]
    }
    var (from, to) = (parts(a), parts(b))
    // Fading from clear should not pass through black.
    if from[3] == 0 { from = to; from[3] = 0 }
    if to[3] == 0 { to = from; to[3] = 0 }
    let c = zip(from, to).map { mix($0, $1, min(max(t, 0), 1)) }
    return UIColor(red: c[0], green: c[1], blue: c[2], alpha: c[3])
}
#endif
