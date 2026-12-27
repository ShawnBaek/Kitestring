#if os(iOS)
import SwiftUI

/// A shadow, such as the one under a sheet.
public struct KiteShadow: Adjustable {
    public var color: Color
    public var radius: CGFloat
    public var x: CGFloat
    public var y: CGFloat

    public init(_ color: Color, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) {
        self.color = color
        self.radius = radius
        self.x = x
        self.y = y
    }

    public static var none: KiteShadow { KiteShadow(.clear, radius: 0) }
}

/// The small bar at the top of a sheet. To draw your own, use `.hidden` and put it in the sheet's content.
public struct KiteHandle: Adjustable {
    public var color: AnyShapeStyle
    public var size: CGSize
    /// Space above it.
    public var top: CGFloat
    /// Read by VoiceOver, which can raise and lower the sheet here.
    public var label = "Sheet height"

    public init(_ color: some ShapeStyle, size: CGSize = CGSize(width: 38, height: 5), top: CGFloat = 6) {
        self.color = AnyShapeStyle(color)
        self.size = size
        self.top = top
    }

    public static var standard: KiteHandle { KiteHandle(.primary.opacity(0.25)) }
    /// Nothing to see. VoiceOver still finds it.
    public static var hidden: KiteHandle { KiteHandle(.clear) }
}

/// The look of a `KiteDrawer` and a `KiteDrawerController`.
///
///     .standard.with(\.edge, .trailing).with(\.radius, 24)
public struct KiteDrawerStyle: Adjustable {
    /// The side the menu is on.
    public var edge: HorizontalEdge = .leading
    /// How far the page moves aside, and how wide the menu is.
    public var width: CGFloat = 310
    /// Corners of the page while the menu is open.
    public var radius: CGFloat = 48
    /// Size of the page while the menu is open. 1 keeps it as it is.
    public var pageScale: CGFloat = 1
    /// How far the menu moves along with the page, as a part of its width.
    public var menuShift: CGFloat = 0.2
    /// Behind the menu, up to the edges of the screen.
    public var background = AnyShapeStyle(.clear)
    /// Behind the page.
    public var pageBackground = AnyShapeStyle(.background)
    /// Covers the page while the menu is open.
    public var veil = AnyShapeStyle(.black.opacity(0.4))
    public var shadow = KiteShadow(.black.opacity(0.25), radius: 20)
    /// A tap on the page closes the menu.
    public var closesOnTap = true

    public init() {}
    public static var standard: KiteDrawerStyle { KiteDrawerStyle() }
}

/// The look of a `KiteSheet` and a `KiteSheetController`.
///
///     .standard.with(\.background, .ultraThinMaterial).with(\.handle, .standard)
public struct KiteSheetStyle: Adjustable {
    /// The top corners.
    public var radius: CGFloat = 28
    public var background = AnyShapeStyle(.background)
    public var borderColor: Color = .clear
    public var borderWidth: CGFloat = 0
    public var shadow = KiteShadow(.black.opacity(0.16), radius: 18)
    /// Covers what is behind while the sheet is raised.
    public var veil = AnyShapeStyle(.clear)
    public var handle = KiteHandle.hidden

    public init() {}
    public static var standard: KiteSheetStyle { KiteSheetStyle() }
}

/// The look of a `KiteFloatingSheet` and a `KiteFloatingSheetController`.
///
///     .standard.with(\.margin, 0).with(\.raisedBackground, .black)
public struct KiteFloatingSheetStyle: Adjustable {
    /// Space around the card at the lowest stop.
    public var margin: CGFloat = 12
    public var radius: CGFloat = 36
    /// While it floats.
    public var background = AnyShapeStyle(.regularMaterial)
    /// Fades in over `background` on the way to the highest stop.
    public var raisedBackground = AnyShapeStyle(.background)
    public var borderColor: Color = .clear
    public var borderWidth: CGFloat = 0
    public var shadow = KiteShadow(.black.opacity(0.18), radius: 16, y: 4)
    /// Covers what is behind on the way to the highest stop.
    public var veil = AnyShapeStyle(.black.opacity(0.22))
    public var handle = KiteHandle.standard

    public init() {}
    public static var standard: KiteFloatingSheetStyle { KiteFloatingSheetStyle() }
}

extension Adjustable {
    /// A copy with a color, a gradient or a material changed.
    public func with(_ setting: WritableKeyPath<Self, AnyShapeStyle>, _ value: some ShapeStyle) -> Self {
        var copy = self
        copy[keyPath: setting] = AnyShapeStyle(value)
        return copy
    }
}

extension View {
    func shadow(_ shadow: KiteShadow, opacity: Double = 1) -> some View {
        self.shadow(color: shadow.color.opacity(opacity), radius: shadow.radius, x: shadow.x, y: shadow.y)
    }
}

/// The bar that is seen, and what VoiceOver uses to change the height.
struct SheetHandle: View {
    let style: KiteHandle
    let index: Int
    let count: Int
    let move: (Int) -> Void

    var body: some View {
        Capsule().fill(style.color)
            .frame(width: style.size.width, height: style.size.height)
            .padding(.top, style.top)
            .frame(minWidth: 80, minHeight: 16, alignment: .top)
            .allowsHitTesting(false)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: style.label))
            .accessibilityValue("\(index + 1) of \(count)")
            .accessibilityAdjustableAction { direction in
                let next = index + (direction == .increment ? 1 : -1)
                if (0..<count).contains(next) { move(next) }
            }
    }
}
#endif
