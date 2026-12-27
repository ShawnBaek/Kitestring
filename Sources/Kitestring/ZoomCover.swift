#if os(iOS)
import SwiftUI

/// What happens to the screen behind an open `zoomCover`.
public struct KiteBackdrop: Adjustable, Equatable {
    public var blur: Double
    /// Covers the screen behind with a colour. Use its opacity to set the strength.
    public var veil: Color
    public var scale: Double

    public init(blur: Double = 0, veil: Color = .black.opacity(0.2), scale: Double = 1) {
        self.blur = blur
        self.veil = veil
        self.scale = scale
    }

    /// Goes out of focus.
    public static let blurred = KiteBackdrop(blur: 14, veil: Color(uiColor: .systemBackground).opacity(0.35))
    /// Turns darker.
    public static let dimmed = KiteBackdrop(veil: .black.opacity(0.35))
    /// Fades to the background colour, white or black in dark mode, as if only the opened item were left.
    public static let cleared = KiteBackdrop(veil: Color(uiColor: .systemBackground))
}

extension View {
    /// Marks the picture or card a page grows out of. See `zoomCover`.
    public func zoomSource(_ id: some Hashable, radius: CGFloat = 0) -> some View {
        ZoomSourceView(id: AnyHashable(id), radius: radius, content: self)
    }

    /// Opens a page out of the view marked with `zoomSource`, and returns it there.
    /// The page can be pulled down to close, also halfway through the motion.
    ///
    ///     Grid { photo in
    ///         Thumbnail(photo).zoomSource(photo.id, radius: 12)
    ///             .onTapGesture { selected = photo }
    ///     }
    ///     .zoomCover(item: $selected) { photo in PhotoPage(photo) }
    ///
    /// Apply it to the view that fills the screen. The top of the page should look
    /// like the source. Use `showWithProgress` for the parts of the page that arrive later.
    ///
    /// The first page an app opens takes longer than the next ones. Pass any item as `preparing`,
    /// such as the first of the list, to lay its page out once, unseen, while the app is idle.
    /// `onAppear` and `task` do not run for it, but the page's `init` and `body` do.
    public func zoomCover<Item: Identifiable, Page: View>(
        item: Binding<Item?>,
        preparing sample: Item? = nil,
        motion: Kite = .rise,
        backdrop: KiteBackdrop = .blurred,
        radius: CGFloat = 48,
        haptics: Bool = false,
        @ViewBuilder page: @escaping (Item) -> Page
    ) -> some View {
        modifier(ZoomModifier(
            item: item, sample: sample, motion: motion, backdrop: backdrop, radius: radius, haptics: haptics, page: page
        ))
    }
}

// MARK: - Source

private struct ZoomSource {
    let anchor: Anchor<CGRect>
    let radius: CGFloat
    let view: AnyView
}

private struct ZoomSourceKey: PreferenceKey {
    static var defaultValue: [AnyHashable: ZoomSource] { [:] }
    static func reduce(value: inout [AnyHashable: ZoomSource], nextValue: () -> [AnyHashable: ZoomSource]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct ZoomedIDKey: EnvironmentKey {
    static var defaultValue: AnyHashable? { nil }
}

private extension EnvironmentValues {
    var zoomedID: AnyHashable? {
        get { self[ZoomedIDKey.self] }
        set { self[ZoomedIDKey.self] = newValue }
    }
}

/// A view rather than a modifier, because only the plain view can be drawn a second time above the page.
private struct ZoomSourceView<Content: View>: View {
    let id: AnyHashable
    let radius: CGFloat
    let content: Content
    @Environment(\.zoomedID) private var zoomedID

    var body: some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            // Its place stays empty while the page is out.
            .opacity(zoomedID == id ? 0 : 1)
            .anchorPreference(key: ZoomSourceKey.self, value: .bounds) {
                [id: ZoomSource(anchor: $0, radius: radius, view: AnyView(content))]
            }
    }
}

// MARK: - Motion

/// Three springs: how far the page is open, and how far the finger has moved it.
@MainActor
final class ZoomEngine: ObservableObject {
    @Published private(set) var progress = 0.0
    @Published private(set) var offset = CGSize.zero
    private(set) var isDragging = false
    var motion = Kite.rise
    var onClosed: (() -> Void)?

    private var open = Spring(0)
    private var x = Spring(0)
    private var y = Spring(0)
    private var start = CGSize.zero
    private var ticker: Ticker?
    /// Frames to wait before moving. Building a page is the slowest part of opening it,
    /// so it happens while the picture still rests in its place, where nobody can see it.
    private var warmup: Int?

    var isHeadingOpen: Bool { open.target == 1 }

    /// Holds the motion until `pageIsReady`.
    func waitForPage() { warmup = .max }

    func pageIsReady() {
        if warmup == .max { warmup = 2 }
    }

    func head(open isOpen: Bool, animated: Bool = true) {
        isDragging = false
        open.target = isOpen ? 1 : 0
        for spring in [\ZoomEngine.open, \.x, \.y] {
            self[keyPath: spring].duration = motion.duration
            self[keyPath: spring].bounce = motion.bounce
        }
        guard animated else {
            warmup = nil
            open.finish()
            return publish()
        }
        if ticker == nil { ticker = Ticker { [weak self] in self?.advance(by: $0) } }
    }

    /// Stands still at this point.
    func pose(at value: Double) {
        open.value = value
        publish()
    }

    func beginDrag() {
        ticker = nil
        warmup = nil
        isDragging = true
        open.velocity = 0
        start = offset
    }

    func drag(by translation: CGPoint) {
        guard isDragging else { return }
        // The page is heavy: it follows, but a little behind the finger.
        x.value = start.width + translation.x * 0.7
        let raw = start.height + translation.y * 0.85
        y.value = raw < 0 ? raw * 0.2 : raw
        publish()
    }

    func release(velocity: CGPoint, open isOpen: Bool) {
        x.velocity = velocity.x * 0.7
        y.velocity = velocity.y * 0.85
        head(open: isOpen)
    }

    func advance(by time: Double) {
        if let left = warmup, open.target == 1 {
            guard left != .max else { return }
            warmup = left > 1 ? left - 1 : nil
            // Too small to see, but it makes the page do its first update now.
            open.value = max(open.value, 0.0005)
            return publish()
        }
        open.advance(by: time)
        x.advance(by: time)
        y.advance(by: time)
        let settled = [open.settle(within: 0.0005), x.settle(within: 0.1), y.settle(within: 0.1)]
        if settled.allSatisfy({ $0 }) { ticker = nil }
        publish()
        if ticker == nil, open.target == 0 { onClosed?() }
    }

    private func publish() {
        if progress != open.value { progress = open.value }
        let next = CGSize(width: x.value, height: y.value)
        if offset != next { offset = next }
    }
}

// MARK: - Stage

private struct ZoomModifier<Item: Identifiable, Page: View>: ViewModifier {
    @Binding var item: Item?
    let sample: Item?
    let motion: Kite
    let backdrop: KiteBackdrop
    let radius: CGFloat
    let haptics: Bool
    let page: (Item) -> Page

    /// Stays until the page is back in its place.
    @State private var shown: Item?
    // Held without observing it: only the small views below redraw on each frame.
    @State private var engine = ZoomEngine()

    func body(content: Content) -> some View {
        content
            .environment(\.zoomedID, shown.map { AnyHashable($0.id) })
            .modifier(Backdrop(engine: engine, look: backdrop))
            .accessibilityHidden(shown != nil)
            .overlayPreferenceValue(ZoomSourceKey.self) { sources in
                GeometryReader { proxy in
                    if let shown {
                        let insets = proxy.safeAreaInsets
                        let source = sources[AnyHashable(shown.id)]
                        ZoomStage(
                            engine: engine,
                            source: source,
                            start: source.map { proxy[$0.anchor].offsetBy(dx: insets.leading, dy: insets.top) },
                            size: CGSize(
                                width: proxy.size.width + insets.leading + insets.trailing,
                                height: proxy.size.height + insets.top + insets.bottom
                            ),
                            insets: insets,
                            radius: radius,
                            close: { item = nil },
                            reopen: { if item == nil { item = shown } },
                            page: page(shown)
                        )
                        .id(shown.id)
                        .ignoresSafeArea()
                    }
                }
            }
            .background {
                if let sample { Warmer { shown == nil ? stage(for: sample) : nil } }
            }
            .onChange(of: item.map { AnyHashable($0.id) }) { id in
                if haptics { motion.haptic?.play() }
                engine.motion = motion
                if let id {
                    if shown.map({ AnyHashable($0.id) }) != id { engine.waitForPage() }
                    shown = item
                }
                if !engine.isDragging { engine.head(open: id != nil) }
            }
            .onAppear {
                WarmUp.numbers()
                if haptics { motion.haptic?.prepare() }
                engine.motion = motion
                engine.onClosed = { shown = nil }
                if let item, shown == nil {
                    shown = item
                    engine.head(open: true, animated: false)
                }
            }
    }

    /// A stage of its own, halfway open, so that every part of the page is laid out.
    private func stage(for sample: Item) -> some View {
        let engine = ZoomEngine()
        engine.motion = motion
        engine.pose(at: 0.6)
        let size = CGSize(width: 393, height: 852)
        return ZoomStage(
            engine: engine, source: nil, start: nil, size: size, insets: EdgeInsets(), radius: radius,
            close: {}, reopen: {}, page: page(sample)
        )
    }
}

private struct Backdrop: ViewModifier {
    @ObservedObject var engine: ZoomEngine
    let look: KiteBackdrop
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        // Pulling the page away already shows a little of what is behind it.
        let amount = min(max(engine.progress, 0), 1) * (1 - 0.5 * normalized(engine.offset.height, from: 0, to: 360))
        content
            .scaleEffect(reduceMotion ? 1 : mix(1, look.scale, amount))
            .blur(radius: look.blur * amount)
            .overlay { look.veil.opacity(amount).ignoresSafeArea().allowsHitTesting(false) }
            .allowsHitTesting(engine.progress == 0)
    }
}

/// Moves only what is drawn. The page keeps the layout and safe area it has at rest;
/// otherwise its content would jump whenever it leaves the top of the screen.
private struct Move: GeometryEffect {
    var scale: CGFloat
    var pivot: CGFloat = 0
    var offset = CGSize.zero

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale,
            tx: offset.width + pivot * (1 - scale), ty: offset.height
        ))
    }
}

private struct ZoomStage<Page: View>: View {
    @ObservedObject var engine: ZoomEngine
    let source: ZoomSource?
    let start: CGRect?
    let size: CGSize
    let insets: EdgeInsets
    let radius: CGFloat
    let close: () -> Void
    let reopen: () -> Void
    let page: Page
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let p = engine.progress
        let full = CGRect(origin: .zero, size: size)
        let from = start ?? full.insetBy(dx: size.width * 0.06, dy: size.height * 0.06)
        let t = reduceMotion ? 1 : p
        let rect = CGRect(
            x: mix(from.minX, 0, t), y: mix(from.minY, 0, t),
            width: max(mix(from.width, size.width, t), 1), height: max(mix(from.height, size.height, t), 1)
        )
        // Square at rest, round as soon as it leaves the edges of the screen.
        let away = max(1 - p, engine.offset.height / 400)
        let corner = mix(source?.radius ?? radius, radius, t) * normalized(away, from: 0, to: 0.08)
        let shape = RoundedRectangle(cornerRadius: max(corner, 0), style: .continuous)

        ZStack(alignment: .topLeading) {
            page
                .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: insets.top) }
                .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: insets.bottom) }
                .frame(width: size.width, height: size.height)
                .environment(\.kiteProgress, p)
                // Laid out once at full size and scaled by the GPU.
                .modifier(Move(scale: rect.width / size.width).ignoredByLayout())
                .frame(width: rect.width, height: rect.height, alignment: .topLeading)
            if let source, !reduceMotion, p < 0.5 {
                source.view
                    .frame(width: from.width, height: from.height)
                    .scaleEffect(rect.width / max(from.width, 1), anchor: .topLeading)
                    .frame(width: rect.width, height: rect.height, alignment: .topLeading)
                    .opacity(1 - normalized(p, from: 0.05, to: 0.45))
                    .allowsHitTesting(false)
            }
        }
        .clipShape(shape)
        .background(shape.fill(.background).shadow(color: .black.opacity(0.22 * normalized(away, from: 0, to: 0.1) * normalized(p, from: 0, to: 0.3)), radius: 24, y: 10))
        .contentShape(shape)
        .opacity(reduceMotion || start == nil ? min(max(p, 0), 1) : 1)
        .modifier(Move(
            scale: 1 - 0.16 * normalized(engine.offset.height, from: 0, to: size.height * 0.7),
            pivot: rect.width / 2,
            offset: CGSize(width: rect.minX + engine.offset.width, height: rect.minY + engine.offset.height)
        ).ignoredByLayout())
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .background(KitePan(
            canBegin: { _, velocity in
                // Any direction catches a moving page; an open one is pulled down.
                engine.progress < 0.98 || (velocity.y > 0 && velocity.y > abs(velocity.x))
            },
            began: engine.beginDrag,
            moved: engine.drag,
            ended: { velocity in
                let landing = engine.offset.height + velocity.y * 0.15
                let isOpen = landing < 110 && (engine.progress > 0.5 || velocity.y < 0)
                engine.release(velocity: velocity, open: isOpen)
                isOpen ? reopen() : close()
            }
        ))
        .onAppear(perform: engine.pageIsReady)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
    }
}
#endif
