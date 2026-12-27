#if os(iOS)
import SwiftUI

/// A sheet that rests at two heights above content that stays in use, such as a map.
///
///     KiteSheet(isRaised: $isRaised, top: 90, peek: 120) {
///         MapView()
///         SearchBar().kiteFollows(.fade, reversed: true)   // only while lowered
///     } sheet: {
///         Today()
///     }
public struct KiteSheet<Behind: View, Sheet: View>: View {
    @Binding private var isRaised: Bool
    private let top: CGFloat
    private let peek: CGFloat
    private let radius: CGFloat
    private let motion: Kite
    private let haptics: Bool
    private let behind: Behind
    private let sheet: Sheet
    @StateObject private var progress: KiteProgress

    /// - Parameters:
    ///   - top: Space above the raised sheet, below the safe area.
    ///   - peek: Height that stays visible when lowered, above the safe area.
    public init(
        isRaised: Binding<Bool>,
        top: CGFloat = 80,
        peek: CGFloat = 110,
        radius: CGFloat = 28,
        motion: Kite = .rise,
        haptics: Bool = false,
        @ViewBuilder behind: () -> Behind,
        @ViewBuilder sheet: () -> Sheet
    ) {
        _isRaised = isRaised
        self.top = top
        self.peek = peek
        self.radius = radius
        self.motion = motion
        self.haptics = haptics
        self.behind = behind()
        self.sheet = sheet()
        _progress = StateObject(wrappedValue: KiteProgress(isOpen: isRaised.wrappedValue, motion: motion))
    }

    public var body: some View {
        GeometryReader { proxy in
            let p = progress.value
            let travel = max(proxy.size.height - peek - top, 1)
            let y = top + travel * (1 - p)
            let shape = UnevenRoundedRectangle(topLeadingRadius: radius, topTrailingRadius: radius, style: .continuous)
            ZStack(alignment: .top) {
                behind.frame(maxWidth: .infinity, maxHeight: .infinity)
                sheet
                    .frame(width: proxy.size.width, height: proxy.size.height - top)
                    .overlay(alignment: .top) { handle }
                    .mask { shape.ignoresSafeArea(edges: .bottom) }
                    .background {
                        shape.fill(.background).shadow(color: .black.opacity(0.16), radius: 18)
                            .ignoresSafeArea(edges: .bottom)
                    }
                    .offset(y: y)
            }
            .environment(\.kiteProgress, p)
            .background(KitePan(
                canBegin: { point, velocity in
                    guard point.y > y, abs(velocity.y) > abs(velocity.x) else { return false }
                    return velocity.y < 0 ? progress.value < 0.99 : progress.value > 0.01
                },
                began: progress.beginDrag,
                moved: { progress.drag(by: -$0.y / travel) },
                ended: { velocity in
                    progress.endDrag(velocity: -velocity.y / travel)
                    if isRaised != progress.isOpen { isRaised = progress.isOpen }
                }
            ))
        }
        .onChange(of: isRaised) { progress.open($0) }
        .onAppear {
            progress.motion = motion
            progress.haptics = haptics
        }
    }

    /// Nothing to see: lets VoiceOver raise and lower the sheet, with a swipe up or down.
    private var handle: some View {
        Color.clear
            .frame(width: 80, height: 16)
            .allowsHitTesting(false)
            .accessibilityElement()
            .accessibilityLabel("Sheet height")
            .accessibilityValue(isRaised ? "2 of 2" : "1 of 2")
            .accessibilityAdjustableAction { isRaised = $0 == .increment }
    }
}
#endif
