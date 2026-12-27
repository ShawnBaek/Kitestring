#if os(iOS)
import SwiftUI

/// A menu behind the page. The page slides aside, following the finger.
///
///     KiteDrawer(isOpen: $isOpen) {
///         ForEach(rows) { MenuRow($0).kiteFollows(.fade, timing: .step($0.index)) }
///     } page: {
///         Inbox()
///     }
public struct KiteDrawer<Menu: View, Page: View>: View {
    @Binding private var isOpen: Bool
    private let width: CGFloat
    private let radius: CGFloat
    private let veil: Color
    private let motion: Kite
    private let haptics: Bool
    private let menu: Menu
    private let page: Page
    @StateObject private var progress: KiteProgress
    @Environment(\.layoutDirection) private var direction

    /// - Parameters:
    ///   - width: How far the page moves aside.
    ///   - veil: Covers the page while the menu is open.
    public init(
        isOpen: Binding<Bool>,
        width: CGFloat = 310,
        radius: CGFloat = 48,
        veil: Color = .black.opacity(0.4),
        motion: Kite = .rise,
        haptics: Bool = false,
        @ViewBuilder menu: () -> Menu,
        @ViewBuilder page: () -> Page
    ) {
        _isOpen = isOpen
        self.width = width
        self.radius = radius
        self.veil = veil
        self.motion = motion
        self.haptics = haptics
        self.menu = menu()
        self.page = page()
        _progress = StateObject(wrappedValue: KiteProgress(isOpen: isOpen.wrappedValue, motion: motion))
    }

    public var body: some View {
        let p = progress.value
        // The page moves the other way in right-to-left languages, and so must the finger.
        let side: CGFloat = direction == .rightToLeft ? -1 : 1
        let shape = RoundedRectangle(cornerRadius: radius * pull(p, from: 0, to: 0.08), style: .continuous)
        ZStack(alignment: .leading) {
            menu
                .frame(width: width)
                .frame(maxHeight: .infinity)
                .environment(\.kiteProgress, p)
                .offset(x: -width * 0.2 * (1 - p))
                .allowsHitTesting(p > 0.5)
                .accessibilityHidden(p < 0.5)
            page
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(p == 0)
                .accessibilityHidden(p > 0.5)
                .overlay {
                    veil.opacity(min(max(p, 0), 1)).ignoresSafeArea()
                        .allowsHitTesting(p > 0)
                        .onTapGesture { isOpen = false }
                        .accessibilityHidden(true)
                }
                .mask { shape.ignoresSafeArea() }
                .background {
                    shape.fill(.background).shadow(color: .black.opacity(0.25 * min(max(p, 0), 1)), radius: 20)
                        .ignoresSafeArea()
                }
                .offset(x: width * p)
        }
        .background(KitePan(
            canBegin: { _, velocity in
                guard abs(velocity.x) > abs(velocity.y) else { return false }
                return velocity.x * side > 0 ? progress.value < 0.99 : progress.value > 0.01
            },
            began: progress.beginDrag,
            moved: { progress.drag(by: $0.x * side / width) },
            ended: { velocity in
                progress.endDrag(velocity: velocity.x * side / width)
                if isOpen != progress.isOpen { isOpen = progress.isOpen }
            }
        ))
        .onChange(of: isOpen) { progress.open($0) }
        .onAppear {
            progress.motion = motion
            progress.haptics = haptics
        }
        .accessibilityAction(.escape) { isOpen = false }
    }
}
#endif
