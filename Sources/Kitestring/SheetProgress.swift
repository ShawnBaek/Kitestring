#if os(iOS)
import ObjectiveC
import UIKit

extension UISheetPresentationController {
    /// Gives progress from 0 to 1 while a sheet is dragged, or moves between its detents by itself.
    ///
    ///     let sheet = page.sheetPresentationController
    ///     sheet?.detents = [.medium(), .large()]
    ///     sheet?.onProgress(from: 0.5, to: 0.9) { progress in
    ///         page.picture.alpha = progress
    ///     }
    ///     present(page, animated: true)
    ///
    /// The system tells which detent a sheet ends at, but not the way there.
    /// Works beside your own delegate. Calling it again replaces the last one.
    ///
    /// - Parameters:
    ///   - start: How much of the screen's height the sheet covers at 0.
    ///   - end: How much of it the sheet covers at 1.
    ///   - haptics: Plays a haptic when the sheet passes the middle.
    public func onProgress(
        from start: Double = 0.5, to end: Double = 0.9, haptics: Bool = false, onChange: @escaping (Double) -> Void
    ) {
        (objc_getAssociatedObject(self, &SheetFollower.key) as? SheetFollower)?.removeFromSuperview()
        let follower = SheetFollower(self, from: start, to: end, haptics: haptics, onChange: onChange)
        objc_setAssociatedObject(self, &SheetFollower.key, follower, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        presentedViewController.view.addSubview(follower)
    }
}

/// Fills the page unseen. It hears when the sheet changes size, and when a finger is on it.
/// From then on it looks at every frame, until the sheet stands still.
private final class SheetFollower: UIView {
    static var key: UInt8 = 0
    private weak var sheet: UISheetPresentationController?
    private let start, end: Double
    private let haptics: Bool
    private let onChange: (Double) -> Void
    private let touches = TouchWatcher()
    private var ticker: Ticker?
    private var still = 0
    private var progress: Double?
    private var top = Double.nan

    init(_ sheet: UISheetPresentationController, from: Double, to: Double, haptics: Bool, onChange: @escaping (Double) -> Void) {
        (self.sheet, start, end, self.haptics, self.onChange) = (sheet, from, to, haptics, onChange)
        super.init(frame: sheet.presentedViewController.view.bounds)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        touches.onTouch = { [weak self] in self?.wake() }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        ticker = nil
        touches.view?.removeGestureRecognizer(touches)
        guard window != nil else { return }
        sheet?.containerView?.addGestureRecognizer(touches)
        wake()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        wake()
        // The finger has just moved the sheet. Answer in the same frame, or the page trembles.
        if UIView.inheritedAnimationDuration == 0 { look() }
    }

    private func wake() {
        guard window != nil else { return }
        still = 0
        if ticker == nil { ticker = Ticker { [weak self] _ in self?.look() } }
    }

    private func look() {
        guard let container = sheet?.containerView, let sheetView = sheet?.presentedView else { return ticker = nil }
        let layer = sheetView.layer
        // Under the finger, the sheet is where the system has just put it. While it moves by
        // itself, that is only where it is heading, and the presentation layer knows where it is.
        let isAnimating = sequence(first: sheetView) { $0.superview }
            .prefix { $0 !== container }.contains { view in
                // Not when only its corners or shadow change.
                view.layer.animationKeys()?.contains { key in ["position", "bounds", "transform"].contains { key.hasPrefix($0) } } == true
            }
        let frame = if isAnimating, let now = layer.presentation(), let around = container.layer.presentation() {
            now.convert(now.bounds, to: around)
        } else {
            layer.convert(layer.bounds, to: container.layer)
        }
        still = abs(frame.minY - top) < 0.05 ? still + 1 : 0
        top = frame.minY
        // A spring can stand still for a moment where it turns.
        if still > 12 { ticker = nil }

        let covered = (container.bounds.height - frame.minY) / max(container.bounds.height, 1)
        let next = normalized(covered, from: start, to: end)
        guard next != progress else { return }
        if haptics, let progress, (next > 0.5) != (progress > 0.5) { Haptic.rigid.play() }
        progress = next
        onChange(next)
    }
}

/// Only listens. It never recognises anything, so it does not get in the way of other gestures.
private final class TouchWatcher: UIGestureRecognizer {
    var onTouch: () -> Void = {}

    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesEnded = false
    }

    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) { onTouch() }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { onTouch() }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouch()
        if numberOfTouches <= touches.count { state = .failed }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { touchesEnded(touches, with: event) }
}
#endif
