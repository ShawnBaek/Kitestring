#if os(iOS)
import ObjectiveC
import UIKit

extension UIView {
    /// Shows and hides this view with a motion.
    ///
    ///     card.kite()                 // show
    ///     card.kite(isShown: false)   // hide, then set isHidden
    ///
    /// Calling it halfway continues from the current position and speed.
    /// Controls `alpha`, `transform` and `isHidden`, so leave those alone.
    ///
    /// - Parameters:
    ///   - dismiss: Also used when the user drags the view away. `nil` keeps the last one.
    ///   - drag: Lets the user drag the view away, such as `.down`. `nil` keeps the last one.
    ///   - haptics: Plays the haptics of the motions used. `nil` keeps the last value.
    ///   - onDismiss: Called when the view is completely hidden. `nil` keeps the last one.
    public func kite(
        isShown: Bool = true,
        appear: Kite = .rise,
        dismiss: Kite? = nil,
        drag: KiteDrag? = nil,
        haptics: Bool? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        let driver = kiteDriver ?? KiteDriver(self, shown: !isShown && !isHidden)
        kiteDriver = driver
        if let dismiss { driver.engine.dismissKite = dismiss }
        if let drag {
            driver.engine.dragSettings = drag
            driver.pan.isEnabled = true
        }
        if let haptics { driver.engine.playsHaptics = haptics }
        if let onDismiss { driver.engine.onHidden = onDismiss }

        if isShown {
            // The view was hidden by other code.
            if isHidden { driver.engine.reset(shown: false) }
            driver.engine.show(appear)
        } else {
            driver.engine.hide()
        }
    }

    private var kiteDriver: KiteDriver? {
        get { objc_getAssociatedObject(self, &KiteDriver.key) as? KiteDriver }
        set { objc_setAssociatedObject(self, &KiteDriver.key, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }
}

@MainActor
private final class KiteDriver: NSObject {
    static var key: UInt8 = 0
    let engine = KiteEngine()
    let pan = UIPanGestureRecognizer()
    private weak var view: UIView?
    /// Size and scale of the last frame drawn.
    private var drawn: (size: CGSize, scale: Double)?
    private var needsLayout = false

    init(_ view: UIView, shown: Bool) {
        self.view = view
        super.init()
        // Let the parent place a view it was just given, before the view is scaled.
        UIView.performWithoutAnimation { view.superview?.layoutIfNeeded() }
        engine.reset(shown: shown)
        engine.onRender = { [weak self] in self?.render() }
        pan.isEnabled = false
        pan.addTarget(self, action: #selector(panned))
        view.addGestureRecognizer(pan)
    }

    private func render() {
        guard let view else { return }
        let pose = engine.pose
        keepSize(of: view)
        view.isHidden = !engine.isPresent
        view.alpha = pose.opacity
        view.transform = CGAffineTransform(translationX: pose.x, y: pose.y).scaledBy(x: pose.scale, y: pose.scale)
        drawn = (view.bounds.size, pose.scale)
        if needsLayout, view.transform.isIdentity {
            needsLayout = false
            view.superview?.setNeedsLayout()
        }
    }

    /// Some parents, such as table view cells, lay out by reading a child's `frame` and setting
    /// it again. While the child is scaled, that makes it smaller every time. This undoes it.
    private func keepSize(of view: UIView) {
        guard let drawn, drawn.scale != 1, drawn.size != view.bounds.size else { return }
        var shrunk = drawn.size
        for _ in 1...4 {
            shrunk = CGSize(width: shrunk.width * drawn.scale, height: shrunk.height * drawn.scale)
            guard abs(shrunk.width - view.bounds.width) < 0.01, abs(shrunk.height - view.bounds.height) < 0.01 else { continue }
            UIView.performWithoutAnimation { view.bounds.size = drawn.size }
            needsLayout = true
            return
        }
    }

    @objc private func panned() {
        // The view itself moves, so measure against what it moves in.
        let space = view?.superview
        switch pan.state {
        case .began:
            pan.setTranslation(.zero, in: space)
            engine.beginDrag()
        case .changed:
            let moved = pan.translation(in: space)
            engine.drag(x: moved.x, y: moved.y)
        case .ended:
            let velocity = pan.velocity(in: space)
            engine.endDrag(velocityX: velocity.x, velocityY: velocity.y)
        case .cancelled, .failed:
            engine.endDrag(velocityX: 0, velocityY: 0)
        default:
            break
        }
    }
}
#endif
