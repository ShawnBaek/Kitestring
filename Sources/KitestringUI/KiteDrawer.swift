#if os(iOS)
import SwiftUI

/// A menu behind the page. The page slides aside, following the finger.
///
///     KiteDrawer(isOpen: $isOpen) {
///         ForEach(rows) { MenuRow($0).showWithProgress(.fade, timing: .step($0.index)) }
///     } page: {
///         Inbox()
///     }
public struct KiteDrawer<Menu: View, Page: View>: View {
    @Binding private var isOpen: Bool
    private let style: KiteDrawerStyle
    private let motion: Kite
    private let haptics: Bool
    private let menu: Menu
    private let page: Page
    @StateObject private var progress: KiteProgress
    @Environment(\.layoutDirection) private var direction

    /// - Parameter style: Colors, sizes and shapes. Start from `.standard` and change what you like.
    public init(
        isOpen: Binding<Bool>,
        style: KiteDrawerStyle = .standard,
        motion: Kite = .rise,
        haptics: Bool = false,
        @ViewBuilder menu: () -> Menu,
        @ViewBuilder page: () -> Page
    ) {
        _isOpen = isOpen
        self.style = style
        self.motion = motion
        self.haptics = haptics
        self.menu = menu()
        self.page = page()
        _progress = StateObject(wrappedValue: KiteProgress(isOpen: isOpen.wrappedValue, motion: motion))
    }

    public var body: some View {
        let p = progress.value
        // The page moves the other way in right-to-left languages, and so must the finger.
        let isTrailing = style.edge == .trailing
        let way: CGFloat = isTrailing ? -1 : 1
        let side: CGFloat = direction == .rightToLeft ? -way : way
        let width = max(style.width, 1)
        let shape = RoundedRectangle(cornerRadius: style.radius * normalized(p, from: 0, to: 0.08), style: .continuous)
        ZStack(alignment: isTrailing ? .trailing : .leading) {
            Rectangle().fill(style.background).ignoresSafeArea()
            menu
                .frame(width: width)
                .frame(maxHeight: .infinity)
                .environment(\.kiteProgress, p)
                .offset(x: -width * style.menuShift * (1 - p) * way)
                .allowsHitTesting(p > 0.5)
                .accessibilityHidden(p < 0.5)
            page
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(p == 0)
                .accessibilityHidden(p > 0.5)
                .overlay {
                    Rectangle().fill(style.veil).opacity(min(max(p, 0), 1)).ignoresSafeArea()
                        .allowsHitTesting(p > 0)
                        .onTapGesture { if style.closesOnTap { isOpen = false } }
                        .accessibilityHidden(true)
                }
                .mask { shape.ignoresSafeArea() }
                .background {
                    shape.fill(style.pageBackground).shadow(style.shadow, opacity: min(max(p, 0), 1))
                        .ignoresSafeArea()
                }
                .scaleEffect(1 + (style.pageScale - 1) * p, anchor: isTrailing ? .trailing : .leading)
                .offset(x: width * p * way)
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
        .onChange(of: isOpen) {
            prepare()
            progress.open($0)
        }
        .onAppear(perform: prepare)
        .accessibilityAction(.escape) { isOpen = false }
    }

    private func prepare() {
        progress.motion = motion
        progress.haptics = haptics
    }
}
#endif
