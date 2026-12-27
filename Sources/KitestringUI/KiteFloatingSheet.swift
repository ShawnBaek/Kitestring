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
/// one is always 0.5. Use it through `kiteFollows`.
public struct KiteFloatingSheet<Behind: View, Accessory: View, Sheet: View>: View {
    @Binding private var stop: KiteStop
    private let stops: [KiteStop]
    private let margin: CGFloat
    private let radius: CGFloat
    private let motion: Kite
    private let haptics: Bool
    private let behind: Behind
    private let accessory: Accessory
    private let sheet: Sheet
    @StateObject private var engine = StopEngine()

    /// - Parameters:
    ///   - stops: From low to high.
    ///   - margin: Space around the card at the lowest stop.
    public init(
        stop: Binding<KiteStop>,
        stops: [KiteStop] = [.height(76), .fraction(0.45), .full],
        margin: CGFloat = 12,
        radius: CGFloat = 36,
        motion: Kite = .rise,
        haptics: Bool = false,
        @ViewBuilder behind: () -> Behind,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() },
        @ViewBuilder sheet: () -> Sheet
    ) {
        _stop = stop
        self.stops = stops
        self.margin = margin
        self.radius = radius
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
                    engine.motion = motion
                    engine.haptics = haptics
                    engine.place(heights: heights, at: index)
                }
                .onChange(of: heights) { engine.place(heights: $0, at: index) }
        }
        // The keyboard slides over the sheet instead of pushing it.
        .ignoresSafeArea(.keyboard)
        .onChange(of: stop) { _ in engine.head(to: index) }
    }

    private var index: Int { stops.firstIndex(of: stop) ?? 0 }

    private func stage(size: CGSize, heights: [CGFloat]) -> some View {
        let height = max(engine.height ?? heights[index], 1)
        let p = StopEngine.progress(of: height, in: heights)
        let clamped = min(max(p, 0), 1)
        // Above this, the sheet takes over the screen.
        let middle = heights.count > 2 ? Double(heights.count - 2) / Double(heights.count - 1) : 0
        let rising = pull(clamped, from: middle, to: 1)
        let gap = margin * (1 - 0.35 * pull(clamped, from: 0, to: max(middle, 0.01))) * (1 - rising)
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
                .overlay { Color.black.opacity(0.22 * rising).allowsHitTesting(false) }
            accessory
                .frame(width: size.width, height: max(heights[0], size.height - 60), alignment: .bottom)
                .offset(y: top - max(heights[0], size.height - 60))
                .opacity(1 - pull(rising, from: 0, to: 0.35))
                .allowsHitTesting(rising < 0.2)
            sheet
                .overlay(alignment: .top) { grabber }
                // Laid out once at its largest size, then only scaled and uncovered.
                .frame(width: size.width, height: tallest, alignment: .top)
                .scaleEffect(width / size.width, anchor: .topLeading)
                .frame(width: width, height: height, alignment: .topLeading)
                .background(Color(uiColor: .systemBackground).opacity(rising))
                .background(.regularMaterial)
                .clipShape(shape)
                .contentShape(shape)
                .background(shape.fill(.black.opacity(0.001)).shadow(color: .black.opacity(0.18), radius: 16, y: 4))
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

    private var grabber: some View {
        Capsule().fill(.primary.opacity(0.25))
            .frame(width: 38, height: 5)
            .padding(.top, 6)
            .frame(width: 80, height: 16, alignment: .top)
            .accessibilityElement()
            .accessibilityLabel("Sheet height")
            .accessibilityValue("\(index + 1) of \(stops.count)")
            .accessibilityAdjustableAction { direction in
                let next = index + (direction == .increment ? 1 : -1)
                if stops.indices.contains(next) { stop = stops[next] }
            }
    }
}
#endif
