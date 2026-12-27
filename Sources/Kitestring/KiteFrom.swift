#if os(iOS)
import UIKit

extension UIViewController {
    /// Presents a page that grows out of a view, such as a cell.
    ///
    ///     present(detail, growingFrom: collectionView.cellForItem(at: indexPath))
    ///
    /// This is the system's own zoom, with what it leaves out: haptics, and a version for
    /// iOS 16 and 17. There the page grows and fades from the view, and can be dragged down.
    /// Use `[titleLabel, button].show(.rise)` in the page for the parts that arrive after it.
    ///
    /// - Parameter source: Looked up again when the page closes, so a cell that was reused
    ///   or scrolled is not a problem. `nil` means the page does not come from anywhere.
    public func present(
        _ page: UIViewController,
        growingFrom source: @autoclosure @escaping () -> UIView?,
        haptics: Bool = false,
        completion: (() -> Void)? = nil
    ) {
        if #available(iOS 18, *) {
            page.zoomCover(from: source, haptics: haptics)
            // The usual style is a sheet. Set `.pageSheet` yourself to keep one.
            if page.modalPresentationStyle == .automatic { page.modalPresentationStyle = .fullScreen }
            present(page, animated: true, completion: completion)
            page.playOnArrival(haptics)
        } else {
            presentGrowing(page, from: source(), haptics: haptics, completion: completion)
        }
    }

    /// For systems without the zoom transition.
    func presentGrowing(_ page: UIViewController, from source: UIView?, haptics: Bool, completion: (() -> Void)?) {
        var kite = Kite.rise
        if let source, let window = source.window {
            let place = source.convert(source.bounds, to: window)
            kite.offsetX = place.midX - window.bounds.midX
            kite.offsetY = place.midY - window.bounds.midY
            kite.scale = max(place.width / window.bounds.width, 0.1)
        }
        let back = kite.with(\.haptic, Kite.reelIn.haptic)
        let transition = KiteTransition(
            appear: kite, dismiss: back, drag: .down, dim: .black.withAlphaComponent(0.3), haptics: haptics
        )
        transition.returns = true
        present(page, transition, completion)
    }

    @available(iOS 18, *)
    fileprivate func zoomCover(from source: @escaping () -> UIView?, haptics: Bool) {
        let options = UIViewController.Transition.ZoomOptions()
        if haptics {
            Kite.rise.haptic?.prepare()
            options.interactiveDismissShouldBegin = { context in
                // The system decides. It only does not let the finger feel it.
                if context.willBegin { Kite.reelIn.haptic?.play() }
                return context.willBegin
            }
        }
        preferredTransition = .zoom(options: options) { _ in source() }
    }

    fileprivate func playOnArrival(_ haptics: Bool) {
        guard haptics else { return }
        transitionCoordinator?.animate(alongsideTransition: nil) { context in
            if !context.isCancelled { Kite.rise.haptic?.play() }
        }
    }
}

extension UINavigationController {
    /// Pushes a page that grows out of a view, such as a cell. Going back returns it there.
    ///
    ///     navigationController?.pushViewController(detail, growingFrom: collectionView.cellForItem(at: indexPath))
    ///
    /// This is the system's own zoom with haptics. On iOS 16 and 17 it is a normal push.
    public func pushViewController(
        _ page: UIViewController, growingFrom source: @autoclosure @escaping () -> UIView?, haptics: Bool = false
    ) {
        if #available(iOS 18, *) { page.zoomCover(from: source, haptics: haptics) }
        pushViewController(page, animated: true)
        page.playOnArrival(haptics)
    }
}
#endif
