#if os(iOS)
import ObjectiveC
import UIKit

/// Where a presented page floats.
public enum KitePlace: Sendable {
    /// In the middle, like an alert.
    case center
    /// Just above the bottom edge, like the card that appears for AirPods.
    /// It comes all the way from below the screen, and leaves the same way.
    case bottom
}

extension UIViewController {
    /// Presents a view controller with a motion.
    ///
    ///     present(popup, kite: .rise, drag: .down)
    ///     present(card, kite: .rise, at: .bottom, drag: .down)
    ///     popup.dismiss(animated: true)       // close it as you always do
    ///
    /// The page fills the screen, or floats in the middle if it sets `preferredContentSize`.
    /// Give only a width, `CGSize(width: 320, height: 0)`, and its constraints decide the height.
    /// At the bottom it is as wide as the screen allows if it sets no size.
    ///
    /// Give an image view on the page the same `matchedID` as one on the screen below, and the
    /// picture flies from there to the page, and back when it closes.
    ///
    /// How it looks, such as its colour and corners, is up to its own view.
    ///
    /// The page takes touches while it is still arriving, so `viewDidAppear` and `completion`
    /// come at the start of the motion. A tap beside it or a drag closes it, unless
    /// `isModalInPresentation` is set. `presentationController?.delegate` is told, as with a sheet.
    ///
    /// - Parameters:
    ///   - place: Where a page that does not fill the screen floats.
    ///   - drag: Lets the user drag the page away, such as `.down`.
    ///   - dim: Laid over the screen behind the page.
    ///   - haptics: Plays the haptics of the motions used.
    public func present(
        _ page: UIViewController,
        kite appear: Kite,
        dismiss: Kite = .reelIn,
        at place: KitePlace = .center,
        drag: KiteDrag? = nil,
        dim: UIColor = .black.withAlphaComponent(0.3),
        haptics: Bool = false,
        completion: (() -> Void)? = nil
    ) {
        present(page, KiteTransition(appear: appear, dismiss: dismiss, place: place, drag: drag, dim: dim, haptics: haptics), completion)
    }

    func present(_ page: UIViewController, _ transition: KiteTransition, _ completion: (() -> Void)?) {
        // The page keeps it: `transitioningDelegate` is weak.
        objc_setAssociatedObject(page, &KiteTransition.key, transition, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        page.modalPresentationStyle = .custom
        page.transitioningDelegate = transition
        present(page, animated: true, completion: completion)
    }
}

@MainActor
final class KiteTransition: NSObject, UIViewControllerTransitioningDelegate, UIViewControllerAnimatedTransitioning {
    static var key: UInt8 = 0
    let appear, dismiss: Kite
    let place: KitePlace
    let drag: KiteDrag?
    let dim: UIColor
    let haptics: Bool
    /// Goes back to where it came from, however far it was dragged.
    var returns = false

    init(appear: Kite, dismiss: Kite, place: KitePlace = .center, drag: KiteDrag?, dim: UIColor, haptics: Bool) {
        self.appear = appear
        self.dismiss = dismiss
        self.place = place
        self.drag = drag
        self.dim = dim
        self.haptics = haptics
    }

    func presentationController(
        forPresented presented: UIViewController, presenting: UIViewController?, source: UIViewController
    ) -> UIPresentationController? {
        KitePresentationController(presented, presenting: presenting, transition: self)
    }

    func animationController(
        forPresented presented: UIViewController, presenting: UIViewController, source: UIViewController
    ) -> UIViewControllerAnimatedTransitioning? { self }

    func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? { self }

    func transitionDuration(using context: UIViewControllerContextTransitioning?) -> TimeInterval {
        context?.viewController(forKey: .from)?.presentationController is KitePresentationController ? dismiss.duration : 0
    }

    func animateTransition(using context: UIViewControllerContextTransitioning) {
        if let leaving = context.viewController(forKey: .from)?.presentationController as? KitePresentationController,
           leaving.presentedViewController.isBeingDismissed {
            leaving.leave(context)
        } else {
            (context.viewController(forKey: .to)?.presentationController as? KitePresentationController)?.arrive()
            // UIKit holds back touches until a transition completes. The motion goes on without it.
            context.completeTransition(true)
        }
    }
}

private final class KitePresentationController: UIPresentationController {
    private let transition: KiteTransition
    private let engine = KiteEngine()
    private let dimEngine = KiteEngine()
    private let card = Card()
    private let dimView = UIView()
    private var pan: KitePan.Coordinator?
    private var flights: [KiteFlight] = []
    private var lead = KiteLead()
    private var leaving: UIViewControllerContextTransitioning?
    private var added = UIEdgeInsets.zero
    private var corrected: UIEdgeInsets?
    private var size: (width: NSLayoutConstraint, height: NSLayoutConstraint)?

    init(_ page: UIViewController, presenting: UIViewController?, transition: KiteTransition) {
        self.transition = transition
        super.init(presentedViewController: page, presenting: presenting)
    }

    override var presentedView: UIView? { card }

    // MARK: Coming and going

    override func presentationTransitionWillBegin() {
        guard let containerView, let page = presentedViewController.view else { return }
        dimView.backgroundColor = transition.dim
        dimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(close)))
        dimView.frame = containerView.bounds
        dimView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        containerView.addSubview(dimView)

        card.accessibilityViewIsModal = true
        card.onEscape = { [weak self] in self?.close() }
        containerView.addSubview(card)
        page.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(page)
        place(page, in: containerView)
        // Settle everything before the first frame, so the layout itself does not animate.
        UIView.performWithoutAnimation { containerView.layoutIfNeeded() }

        flights = KiteFlight.pairs(from: presentingViewController.view, to: page)
        engine.dismissKite = travelling(transition.dismiss)
        engine.playsHaptics = transition.haptics
        engine.leavesFromDrag = !transition.returns
        engine.onRender = { [weak self] in self?.render() }
        engine.onHidden = { [weak self] in self?.gone() }
        dimEngine.dismissKite = .fade.with(\.duration, transition.dismiss.duration)
        dimEngine.onRender = { [weak self] in self?.renderDim() }
        if let drag = transition.drag { add(drag) }
        render()
    }

    func arrive() { engine.show(travelling(transition.appear)) }

    /// At the bottom, the way to go is from below the screen. The pace and haptic stay as asked for.
    private func travelling(_ kite: Kite) -> Kite {
        guard transition.place == .bottom, let containerView else { return kite }
        // Its place without the motion: `center` and `bounds` do not include the transform.
        let top = card.center.y - card.bounds.height / 2
        return kite.with(\.offsetX, 0).with(\.offsetY, containerView.bounds.height - top).with(\.scale, 1).with(\.opacity, 1)
    }

    func leave(_ context: UIViewControllerContextTransitioning) {
        leaving = context
        // UIKit is on its way out now, so the page can no longer be caught.
        card.isUserInteractionEnabled = false
        pan?.recognizer.isEnabled = false
        engine.hide()
        if !engine.isPresent { gone() }
    }

    private func gone() {
        flights.forEach { $0.land() }
        // Cleaning up renders once more, which must not start them again.
        flights = []
        if let leaving {
            self.leaving = nil
            leaving.completeTransition(true)
        } else {
            presentingViewController.dismiss(animated: false) { [self] in delegate?.presentationControllerDidDismiss?(self) }
        }
    }

    override func dismissalTransitionDidEnd(_ completed: Bool) {
        guard completed else { return }
        engine.reset(shown: false)
        dimEngine.reset(shown: false)
        dimView.removeFromSuperview()
        // The page may be shown in another way next time.
        add(UIEdgeInsets(top: -added.top, left: -added.left, bottom: -added.bottom, right: -added.right))
        presentedViewController.view.removeFromSuperview()
        presentedViewController.view.translatesAutoresizingMaskIntoConstraints = true
    }

    /// Closed by the user: a tap beside the page, or VoiceOver's escape gesture.
    @objc private func close() {
        guard engine.isShown, mayClose() else { return }
        delegate?.presentationControllerWillDismiss?(self)
        engine.hide()
    }

    private func mayClose() -> Bool {
        if !presentedViewController.isModalInPresentation, delegate?.presentationControllerShouldDismiss?(self) ?? true { return true }
        delegate?.presentationControllerDidAttemptToDismiss?(self)
        return false
    }

    // MARK: Drag

    private func add(_ drag: KiteDrag) {
        engine.dragSettings = drag
        let isVertical = drag.direction == .up || drag.direction == .down
        let sign: Double = drag.direction == .down || drag.direction == .right ? 1 : -1
        let pan = KitePan.Coordinator(KitePan(
            canBegin: { [weak self] _, velocity in
                guard let self else { return false }
                let (along, across) = isVertical ? (velocity.y, velocity.x) : (velocity.x, velocity.y)
                return abs(along) > abs(across) && along * sign > 0 && mayClose()
            },
            began: { [weak self] in
                guard let self else { return }
                lead.hold(card: away, progress: dimEngine.pose.opacity)
                engine.beginDrag()
            },
            moved: { [weak self] in self?.engine.drag(x: $0.x, y: $0.y) },
            ended: { [weak self] velocity in
                guard let self else { return }
                engine.endDrag(velocityX: velocity.x, velocityY: velocity.y)
                if !engine.isShown { delegate?.presentationControllerWillDismiss?(self) }
            }
        ))
        pan.anchor = card
        card.addGestureRecognizer(pan.recognizer)
        self.pan = pan
    }

    // MARK: Drawing

    private func render() {
        correctSafeArea()
        let pose = engine.pose
        card.isHidden = !engine.isPresent
        card.alpha = pose.opacity
        card.transform = CGAffineTransform(translationX: pose.x, y: pose.y).scaledBy(x: pose.scale, y: pose.scale)
        // Also when a drag ends in a dismissal, or catches the page on its way out.
        if engine.isShown != dimEngine.isShown {
            if engine.isShown { dimEngine.show(.fade.with(\.duration, transition.appear.duration)) } else {
                lead.release(card: away, progress: dimEngine.pose.opacity)
                dimEngine.hide()
            }
        }
        renderDim()
    }

    /// How far the card is from its place.
    private var away: CGVector { CGVector(dx: engine.pose.x, dy: engine.pose.y) }

    private func renderDim() {
        let length = max(containerView?.bounds.height ?? 0, 1)
        let part = min(hypot(engine.pose.x, engine.pose.y) / length, 1)
        dimView.alpha = dimEngine.pose.opacity * (1 - part)
        guard let containerView else { return }
        let (progress, away) = (dimEngine.pose.opacity, away)
        let goal = lead.offset(card: away, progress: progress)
        let ahead = CGVector(dx: goal.dx - away.dx, dy: goal.dy - away.dy)
        flights.forEach { $0.render(progress, lead: ahead, in: containerView) }
    }

    // MARK: Layout

    private func place(_ page: UIView, in container: UIView) {
        card.translatesAutoresizingMaskIntoConstraints = false
        var constraints = [
            page.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            page.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            page.topAnchor.constraint(equalTo: card.topAnchor),
            page.bottomAnchor.constraint(equalTo: card.bottomAnchor),
        ]
        let wanted = presentedViewController.preferredContentSize
        if transition.place == .bottom {
            let guide = container.keyboardLayoutGuide
            // To the edge of the screen, not to the safe area.
            if #available(iOS 17, *) { guide.usesBottomSafeArea = false }
            // Without a width it fills the screen, up to that of a large iPhone.
            let width = card.widthAnchor.constraint(equalToConstant: 430)
            let height = card.heightAnchor.constraint(equalToConstant: wanted.height)
            for constraint in [width, height] { constraint.priority = .defaultHigh }
            size = (width, height)
            constraints += [
                card.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                card.leadingAnchor.constraint(greaterThanOrEqualTo: container.safeAreaLayoutGuide.leadingAnchor, constant: 8),
                card.topAnchor.constraint(greaterThanOrEqualTo: container.safeAreaLayoutGuide.topAnchor, constant: 8),
                card.bottomAnchor.constraint(equalTo: guide.topAnchor, constant: -8),
            ]
            updateSize(wanted)
        } else if wanted == .zero {
            constraints += [
                card.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                card.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                card.topAnchor.constraint(equalTo: container.topAnchor),
                card.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            ]
        } else {
            let safe = container.safeAreaLayoutGuide
            let width = card.widthAnchor.constraint(equalToConstant: wanted.width)
            let height = card.heightAnchor.constraint(equalToConstant: wanted.height)
            let middle = card.centerYAnchor.constraint(equalTo: safe.centerYAnchor)
            // These give way on a small screen, and when the keyboard comes up.
            for constraint in [width, height] { constraint.priority = .defaultHigh }
            middle.priority = .defaultLow
            size = (width, height)
            constraints += [
                middle,
                card.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                card.leadingAnchor.constraint(greaterThanOrEqualTo: safe.leadingAnchor, constant: 16),
                card.topAnchor.constraint(greaterThanOrEqualTo: safe.topAnchor, constant: 16),
                card.bottomAnchor.constraint(lessThanOrEqualTo: container.keyboardLayoutGuide.topAnchor, constant: -16),
            ]
            updateSize(wanted)
        }
        NSLayoutConstraint.activate(constraints)
    }

    override func containerViewDidLayoutSubviews() {
        super.containerViewDidLayoutSubviews()
        engine.dismissKite = travelling(transition.dismiss)
        correctSafeArea()
    }

    /// UIKit works out the page's safe area from where the page is when its motion starts, and
    /// leaves it at that. A page that fills the screen should have the one of where it ends.
    private func correctSafeArea() {
        guard size == nil, let page = presentedViewController.viewIfLoaded, let goal = containerView?.safeAreaInsets else { return }
        let now = page.safeAreaInsets
        // The page takes over a correction in a later layout. Until then there is nothing new to correct.
        guard now != corrected else { return }
        let own = presentedViewController.additionalSafeAreaInsets
        let missing = UIEdgeInsets(
            top: goal.top + own.top - added.top - now.top, left: goal.left + own.left - added.left - now.left,
            bottom: goal.bottom + own.bottom - added.bottom - now.bottom, right: goal.right + own.right - added.right - now.right
        )
        corrected = now
        if missing != .zero { add(missing) }
    }

    private func add(_ insets: UIEdgeInsets) {
        var all = presentedViewController.additionalSafeAreaInsets
        all.top += insets.top
        all.left += insets.left
        all.bottom += insets.bottom
        all.right += insets.right
        added.top += insets.top
        added.left += insets.left
        added.bottom += insets.bottom
        added.right += insets.right
        // Setting it may lay out the page at once, which comes back here.
        presentedViewController.additionalSafeAreaInsets = all
    }

    private func updateSize(_ wanted: CGSize) {
        guard let size else { return }
        let fills = transition.place == .bottom && wanted.width <= 0
        size.width.constant = fills ? 430 : wanted.width
        size.height.constant = wanted.height
        // Without a number, the page's own constraints decide.
        size.width.isActive = fills || wanted.width > 0
        size.height.isActive = wanted.height > 0
    }

    override func preferredContentSizeDidChange(forChildContentContainer container: UIContentContainer) {
        super.preferredContentSizeDidChange(forChildContentContainer: container)
        guard size != nil, container === presentedViewController else { return }
        updateSize(container.preferredContentSize)
        UIView.animate(pace: .steady) { self.containerView?.layoutIfNeeded() }
    }

    /// Holds the page, so the page's own view keeps its `transform` and `alpha` for itself.
    private final class Card: UIView {
        var onEscape: (() -> Void)?

        override func accessibilityPerformEscape() -> Bool {
            onEscape?()
            return true
        }
    }
}
#endif
