#if os(iOS)
import SwiftUI

/// Turns one layout into another, element by element. Elements with the same
/// `matchedID` on both sides travel, resize and restyle; the rest fade.
///
///     KiteMorph(isOpen: $isOpen, travel: 500) {
///         MiniPlayer()     // Text(title).matchedID("title")
///     } to: {
///         FullPlayer()     // Text(title).font(.largeTitle).matchedID("title")
///     }
///
/// Give every visible element an ID, also those that exist on one side only.
public struct KiteMorph<From: View, To: View>: View {
    private enum Source {
        case value(Double)
        case binding(Binding<Bool>, travel: CGFloat?, motion: Kite, haptics: Bool)
    }

    private let source: Source
    private let from: From
    private let to: To
    @StateObject private var progress: KiteProgress
    @GestureState private var isTouching = false

    /// Follows any progress you provide, such as one from `normalized`.
    public init(progress: Double, @ViewBuilder from: () -> From, @ViewBuilder to: () -> To) {
        source = .value(progress)
        self.from = from()
        self.to = to()
        _progress = StateObject(wrappedValue: KiteProgress())
    }

    /// Opens and closes by itself.
    /// - Parameter travel: Points the finger moves up to open completely. `nil` turns dragging off.
    public init(
        isOpen: Binding<Bool>,
        travel: CGFloat? = nil,
        motion: Kite = .rise,
        haptics: Bool = false,
        @ViewBuilder from: () -> From,
        @ViewBuilder to: () -> To
    ) {
        source = .binding(isOpen, travel: travel, motion: motion, haptics: haptics)
        self.from = from()
        self.to = to()
        _progress = StateObject(wrappedValue: KiteProgress(isOpen: isOpen.wrappedValue, motion: motion))
    }

    public var body: some View {
        switch source {
        case .value(let value):
            MorphBody(progress: value, from: from, to: to)
        case .binding(let isOpen, let travel, let motion, let haptics):
            MorphBody(progress: progress.value, from: from, to: to)
                .gesture(drag(isOpen, travel ?? 1), including: travel == nil ? .subviews : .all)
                .onChange(of: isOpen.wrappedValue) { open in
                    progress.motion = motion
                    progress.haptics = haptics
                    progress.open(open)
                }
                .onChange(of: isTouching) { touching in
                    if !touching { end(isOpen, velocity: 0) }
                }
                .onAppear { progress.haptics = haptics }
        }
    }

    private func drag(_ isOpen: Binding<Bool>, _ travel: CGFloat) -> some Gesture {
        DragGesture(coordinateSpace: .global)
            .updating($isTouching) { _, touching, _ in touching = true }
            .onChanged { value in
                progress.beginDrag()
                progress.drag(by: -value.translation.height / travel)
            }
            .onEnded { value in
                let velocity: CGFloat
                if #available(iOS 17, *) {
                    velocity = value.velocity.height
                } else {
                    velocity = (value.predictedEndTranslation.height - value.translation.height) * 4
                }
                end(isOpen, velocity: -velocity / travel)
            }
    }

    private func end(_ isOpen: Binding<Bool>, velocity: Double) {
        guard progress.isDragging else { return }
        progress.endDrag(velocity: velocity)
        if isOpen.wrappedValue != progress.isOpen { isOpen.wrappedValue = progress.isOpen }
    }
}

extension View {
    /// Pairs this view with the one that has the same ID on the other side of a `KiteMorph`.
    /// It is scaled as a whole, which suits text, icons and buttons.
    public func matchedID(_ id: some Hashable, timing: KiteTiming = KiteTiming()) -> some View {
        modifier(MorphElement(id: AnyHashable(id), surface: nil, timing: timing))
    }

    /// Pairs an image or a shape. It fills its frame, and its corners, border,
    /// shadow and background colour change along the way.
    public func matchedID(
        _ id: some Hashable,
        surface: KiteSurface,
        timing: KiteTiming = KiteTiming()
    ) -> some View {
        modifier(MorphElement(id: AnyHashable(id), surface: surface, timing: timing))
    }

    /// Puts a card behind this view that changes shape and colour during a `KiteMorph`.
    public func matchedBackground(
        _ id: some Hashable,
        _ surface: KiteSurface,
        timing: KiteTiming = KiteTiming()
    ) -> some View {
        background(Color.clear.matchedID(id, surface: surface, timing: timing))
    }
}

// MARK: - Implementation

private struct MorphBody<From: View, To: View>: View, Animatable {
    var progress: Double
    let from: From
    let to: To
    @State private var elements: [MorphKey: MorphInfo] = [:]
    @Namespace private var space

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        MorphLayout(progress: progress) {
            side(from, isTo: false)
            side(to, isTo: true)
        }
        .coordinateSpace(name: space)
        .onPreferenceChange(MorphPreference.self) { elements = $0 }
    }

    private func side(_ content: some View, isTo: Bool) -> some View {
        let isActive = isTo == (progress > 0.5)
        return content
            .environment(\.morph, MorphContext(isTo: isTo, progress: progress, elements: elements, space: space))
            .allowsHitTesting(isActive)
            .accessibilityHidden(!isActive)
    }
}

/// Lays both sides out at their own size, and takes a size in between.
private struct MorphLayout: Layout {
    let progress: Double

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(proposal) }
        guard sizes.count == 2 else { return sizes.first ?? .zero }
        return CGSize(
            width: max(mix(sizes[0].width, sizes[1].width, progress), 0),
            height: max(mix(sizes[0].height, sizes[1].height, progress), 0)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for view in subviews { view.place(at: bounds.origin, proposal: proposal) }
    }
}

private struct MorphKey: Hashable {
    let id: AnyHashable
    let isTo: Bool
}

private struct MorphInfo: Equatable {
    let rect: CGRect
    let surface: KiteSurface?

    static func == (a: MorphInfo, b: MorphInfo) -> Bool {
        a.rect == b.rect && a.surface?.radius == b.surface?.radius && a.surface?.color == b.surface?.color
            && a.surface?.borderColor == b.surface?.borderColor && a.surface?.borderWidth == b.surface?.borderWidth
            && a.surface?.shadowColor == b.surface?.shadowColor && a.surface?.shadowRadius == b.surface?.shadowRadius
            && a.surface?.shadowY == b.surface?.shadowY
    }
}

private struct MorphPreference: PreferenceKey {
    static var defaultValue: [MorphKey: MorphInfo] { [:] }
    static func reduce(value: inout [MorphKey: MorphInfo], nextValue: () -> [MorphKey: MorphInfo]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct MorphContext {
    let isTo: Bool
    let progress: Double
    let elements: [MorphKey: MorphInfo]
    let space: Namespace.ID
}

private struct MorphContextKey: EnvironmentKey {
    static var defaultValue: MorphContext? { nil }
}

private extension EnvironmentValues {
    var morph: MorphContext? {
        get { self[MorphContextKey.self] }
        set { self[MorphContextKey.self] = newValue }
    }
}

private struct MorphElement: ViewModifier {
    let id: AnyHashable
    let surface: KiteSurface?
    let timing: KiteTiming
    @Environment(\.morph) private var morph
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if let morph {
            placed(content, morph)
                .background(GeometryReader { proxy in
                    Color.clear.preference(key: MorphPreference.self, value: [
                        MorphKey(id: id, isTo: morph.isTo):
                            MorphInfo(rect: proxy.frame(in: .named(morph.space)), surface: surface),
                    ])
                })
        } else if let surface {
            content.modifier(SurfaceModifier(surface: surface))
        } else {
            content
        }
    }

    private func ratio(_ a: CGFloat, _ b: CGFloat) -> CGFloat { b > 0 ? a / b : 1 }

    @ViewBuilder
    private func placed(_ content: Content, _ morph: MorphContext) -> some View {
        let own = morph.elements[MorphKey(id: id, isTo: morph.isTo)]
        let other = morph.elements[MorphKey(id: id, isTo: !morph.isTo)]
        let t = timing(morph.progress)

        if reduceMotion {
            content
                .modifier(SurfaceModifier(surface: surface ?? KiteSurface()))
                .opacity(morph.isTo ? min(max(t, 0), 1) : 1 - min(max(t, 0), 1))
        } else if let own, let other {
            let (a, b) = morph.isTo ? (other, own) : (own, other)
            let rect = CGRect(
                x: mix(a.rect.minX, b.rect.minX, t), y: mix(a.rect.minY, b.rect.minY, t),
                width: max(mix(a.rect.width, b.rect.width, t), 0),
                height: max(mix(a.rect.height, b.rect.height, t), 0)
            )
            if let from = a.surface, let to = b.surface {
                let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
                // Drawn once at its own size, then scaled by the GPU to fill the frame.
                // Laying it out again on every frame would redraw it every time.
                let mixed = from.mixed(with: to, t, in: traits)
                // The first side draws the card all the way. A second one on top
                // would cover the first side's content while it fades in.
                let look = morph.isTo && t < 1 ? KiteSurface(radius: mixed.radius) : mixed
                let fill = max(ratio(rect.width, own.rect.width), ratio(rect.height, own.rect.height))
                content
                    .hidden()
                    .overlay(alignment: .topLeading) {
                        content
                            .frame(width: own.rect.width, height: own.rect.height)
                            .scaleEffect(fill)
                            .frame(width: rect.width, height: rect.height)
                            .modifier(SurfaceModifier(surface: look))
                            // The first side stays solid below while the second fades in.
                            .opacity(morph.isTo ? min(max(t, 0), 1) : t >= 1 ? 0 : 1)
                            .offset(x: rect.minX - own.rect.minX, y: rect.minY - own.rect.minY)
                    }
            } else {
                let height = ratio(rect.height, own.rect.height)
                // Similar shapes stretch a little, so that the same text in two fonts
                // lines up while it cross-fades. Others keep their proportions.
                let change = ratio(ratio(b.rect.width, b.rect.height), ratio(a.rect.width, a.rect.height))
                let width = (0.6...1.6).contains(change) ? ratio(rect.width, own.rect.width) : height
                content
                    // Scales the finished picture. Without it, text is drawn again at every size.
                    .compositingGroup()
                    .scaleEffect(x: width, y: height, anchor: .topLeading)
                    .offset(x: rect.minX - own.rect.minX, y: rect.minY - own.rect.minY)
                    .opacity(morph.isTo ? normalized(t, from: 0, to: 0.7) : 1 - normalized(t, from: 0.3, to: 1))
            }
        } else {
            content
                .modifier(SurfaceModifier(surface: surface ?? KiteSurface()))
                .opacity(morph.isTo ? normalized(t, from: 0.5, to: 1) : 1 - normalized(t, from: 0, to: 0.5))
        }
    }
}

private struct SurfaceModifier: ViewModifier {
    let surface: KiteSurface

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: surface.radius, style: .continuous)
        if surface.radius == 0, surface.color == .clear, surface.borderWidth == 0, surface.shadowRadius == 0 {
            content
        } else {
            content
                .clipShape(shape)
                .background(
                    shape.fill(surface.color)
                        .shadow(color: surface.shadowColor, radius: surface.shadowRadius, y: surface.shadowY)
                )
                .overlay {
                    if surface.borderWidth > 0 {
                        shape.strokeBorder(surface.borderColor, lineWidth: surface.borderWidth)
                    }
                }
        }
    }
}
#endif
