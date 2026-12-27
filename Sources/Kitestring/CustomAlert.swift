#if os(iOS)
import SwiftUI
import UIKit

extension UIViewController {
    /// Presents your own alert with the motion of `UIAlertController`: the same springs for the
    /// alert and for the dimming behind it, on the way in and on the way out.
    ///
    ///     presentAlert(myAlert)
    ///     myAlert.dismiss(animated: true)     // close it as you always do
    ///
    /// It is as wide as a system alert unless it sets `preferredContentSize`, and its constraints
    /// decide the height. As with a system alert, a tap beside it does nothing: this sets
    /// `isModalInPresentation`.
    ///
    /// - Parameter dim: Laid over the screen behind the alert. The system's shade if left out.
    public func presentAlert(
        _ alert: UIViewController,
        kite appear: Kite = .alert,
        dismiss: Kite = .alertAway,
        dim: UIColor? = nil,
        haptics: Bool = false,
        completion: (() -> Void)? = nil
    ) {
        if alert.preferredContentSize == .zero { alert.preferredContentSize = CGSize(width: 320, height: 0) }
        alert.isModalInPresentation = true
        present(alert, kite: appear, dismiss: dismiss, dim: dim ?? alertDim, haptics: haptics, completion: completion)
    }
}

/// As the system's alert has it: 20% black, and 48% in dark mode.
let alertDim = UIColor { UIColor(white: 0, alpha: $0.userInterfaceStyle == .dark ? 0.48 : 0.2) }

extension View {
    /// Shows your own alert with the motion of the system's, over everything on the screen.
    ///
    ///     Trip().customAlert(isPresented: $isAsking) {
    ///         MyAlert()                       // any view, with its own background and corners
    ///     }
    ///
    /// It closes when `isPresented` turns false. A tap beside it does nothing.
    ///
    /// - Parameter dim: Laid over the screen behind the alert. The system's shade if left out.
    public func customAlert<Alert: View>(
        isPresented: Binding<Bool>,
        appear: Kite = .alert,
        dismiss: Kite = .alertAway,
        dim: Color? = nil,
        haptics: Bool = false,
        @ViewBuilder content: () -> Alert
    ) -> some View {
        background(AlertAnchor(isPresented: isPresented, alert: content()) { page, alert in
            page.presentAlert(alert, kite: appear, dismiss: dismiss, dim: dim.map { UIColor($0) }, haptics: haptics)
        }.accessibilityHidden(true))
    }
}

/// Takes no space. Presents from where the modifier is, so it also works inside a sheet.
private struct AlertAnchor<Alert: View>: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let alert: Alert
    let show: (UIViewController, UIViewController) -> Void

    func makeUIViewController(context: Context) -> Anchor { Anchor() }

    func updateUIViewController(_ anchor: Anchor, context: Context) {
        let content = AnyView(alert.environment(\.self, context.environment))
        // Kept as it was while it goes away, so its words do not change on the way out.
        if isPresented { anchor.content = content }
        anchor.isWanted = isPresented
        anchor.show = show
        anchor.onClosed = { if isPresented { isPresented = false } }
        // Not in the middle of SwiftUI's own update.
        DispatchQueue.main.async { anchor.sync() }
    }

    static func dismantleUIViewController(_ anchor: Anchor, coordinator: ()) {
        anchor.isWanted = false
        anchor.sync()
    }

    final class Anchor: UIViewController {
        var content = AnyView(EmptyView()) { didSet { host?.rootView = content } }
        var isWanted = false
        var show: ((UIViewController, UIViewController) -> Void)?
        var onClosed: (() -> Void)?
        private weak var host: Host?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            sync()
        }

        func sync() {
            if isWanted, host == nil, viewIfLoaded?.window != nil {
                let host = Host(rootView: content)
                host.view.backgroundColor = .clear
                host.onClosed = { [weak self] in
                    guard let self else { return }
                    self.host = nil
                    // Asked for again while it was going away, or closed by someone else.
                    if isWanted, !$0 { sync() } else { onClosed?() }
                }
                self.host = host
                show?(self, host)
            } else if !isWanted, let host, !host.isBeingDismissed {
                host.isAsked = true
                host.dismiss(animated: true)
            }
        }
    }

    final class Host: UIHostingController<AnyView> {
        /// Told whether it was closed without being asked to.
        var onClosed: ((Bool) -> Void)?
        var isAsked = false

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            guard isBeingDismissed || presentingViewController == nil else { return }
            onClosed?(!isAsked)
            onClosed = nil
        }
    }
}
#endif
