#if os(iOS)
import SwiftUI

/// A height where a `KiteFloatingSheet` rests.
public enum KiteStop: Hashable, Sendable {
    /// In points.
    case height(CGFloat)
    /// A part of the screen, from 0 to 1.
    case fraction(CGFloat)
    /// Up to the status bar.
    case full

    func resolve(screen: CGFloat, safeTop: CGFloat) -> CGFloat {
        let full = screen - safeTop - 6
        return switch self {
        case .height(let points): min(points, full)
        case .fraction(let part): min(screen * part, full)
        case .full: full
        }
    }
}

/// A card that floats over content that stays in use, and stops at several heights.
/// Low down it is a small floating bar; on its way up it widens to the edges and turns solid.
///
///     KiteFloatingSheet(stop: $stop, stops: [.height(76), .fraction(0.45), .full]) {
///         MapView()
///     } accessory: {
///         MapButtons()          // rides on the sheet, and fades above the middle
///     } sheet: {
///         Places()
///     }
///
/// Inside, `kiteProgress` is spread evenly over the stops: with three of them, the middle
/// one is always 0.5. Use it through `showWithProgress`.
public struct KiteFloatingSheet<Behind: View, Accessory: View, Sheet: View>: View {
    @Binding private var stop: KiteStop
    private let stops: [KiteStop]
    private let style: KiteFloatingSheetStyle
    private let motion: Kite
    private let haptics: Bool
    private let behind: Behind
    private let accessory: Accessory
    private let sheet: Sheet
    @StateObject private var engine = StopEngine()

    /// - Parameters:
    ///   - stops: From low to high.
    ///   - style: Colors, sizes and shapes. Start from `.standard` and change what you like.
    public init(
        stop: Binding<KiteStop>,
        stops: [KiteStop] = [.height(76), .fraction(0.45), .full],
        style: KiteFloatingSheetStyle = .standard,
        motion: Kite = .rise,
        haptics: Bool = false,
        @ViewBuilder behind: () -> Behind,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() },
        @ViewBuilder sheet: () -> Sheet
    ) {
        _stop = stop
        self.stops = stops
        self.style = style
        self.motion = motion
        self.haptics = haptics
        self.behind = behind()
        self.accessory = accessory()
        self.sheet = sheet()
    }

    public var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let size = CGSize(
                width: proxy.size.width + insets.leading + insets.trailing,
                height: proxy.size.height + insets.top + insets.bottom
            )
            let heights = stops.map { $0.resolve(screen: size.height, safeTop: insets.top) }
            stage(size: size, heights: heights)
                .ignoresSafeArea()
                .onAppear {
                    prepare()
                    engine.place(heights: heights, at: index)
                }
                .onChange(of: heights) { engine.place(heights: $0, at: index) }
        }
        // The keyboard slides over the sheet instead of pushing it.
        .ignoresSafeArea(.keyboard)
        .onChange(of: stop) { _ in
            prepare()
            engine.head(to: index)
        }
    }

    private func prepare() {
        engine.motion = motion
        engine.haptics = haptics
    }

    private var index: Int { stops.firstIndex(of: stop) ?? 0 }

    private func stage(size: CGSize, heights: [CGFloat]) -> some View {
        let height = max(engine.height ?? heights[index], 1)
        let p = StopEngine.progress(of: height, in: heights)
        let clamped = min(max(p, 0), 1)
        // Above this, the sheet takes over the screen.
        let middle = heights.count > 2 ? Double(heights.count - 2) / Double(heights.count - 1) : 0
        let rising = normalized(clamped, from: middle, to: 1)
        let radius = style.radius
        let gap = style.margin * (1 - 0.35 * normalized(clamped, from: 0, to: max(middle, 0.01))) * (1 - rising)
        let width = size.width - gap * 2
        let top = size.height - height - gap
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: radius, bottomLeadingRadius: radius * (1 - rising),
            bottomTrailingRadius: radius * (1 - rising), topTrailingRadius: radius, style: .continuous
        )
        let tallest = max(heights.last ?? 1, 1)

        return ZStack(alignment: .topLeading) {
            behind
                .frame(width: size.width, height: size.height)
                .overlay { Rectangle().fill(style.veil).opacity(rising).allowsHitTesting(false) }
            accessory
                .frame(width: size.width, height: max(heights[0], size.height - 60), alignment: .bottom)
                .offset(y: top - max(heights[0], size.height - 60))
                .opacity(1 - normalized(rising, from: 0, to: 0.35))
                .allowsHitTesting(rising < 0.2)
            sheet
                .overlay(alignment: .top) {
                    SheetHandle(style: style.handle, index: index, count: stops.count) { stop = stops[$0] }
                }
                // Laid out once at its largest size, then only scaled and uncovered.
                .frame(width: size.width, height: tallest, alignment: .top)
                .scaleEffect(width / size.width, anchor: .topLeading)
                .frame(width: width, height: height, alignment: .topLeading)
                .background { Rectangle().fill(style.raisedBackground).opacity(rising) }
                .background { Rectangle().fill(style.background) }
                .clipShape(shape)
                .overlay { shape.strokeBorder(style.borderColor, lineWidth: style.borderWidth).allowsHitTesting(false) }
                .contentShape(shape)
                .background(shape.fill(.black.opacity(0.001)).shadow(style.shadow))
                // Not a drawing-only effect: the sheet rests here, so touches must move along.
                .offset(x: gap, y: top)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .environment(\.kiteProgress, p)
        .background(KitePan(
            canBegin: { point, velocity in
                guard point.y > top, abs(velocity.y) > abs(velocity.x) else { return false }
                return velocity.y < 0 ? height < tallest - 1 : height > heights[0] + 1
            },
            began: engine.beginDrag,
            moved: { engine.drag(by: -$0.y) },
            ended: { velocity in
                let landing = stops[engine.endDrag(velocity: -velocity.y)]
                if stop != landing { stop = landing }
            }
        ))
    }
}
#endif
