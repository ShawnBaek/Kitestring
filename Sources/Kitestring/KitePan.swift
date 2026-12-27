#if os(iOS)
import SwiftUI

/// A pan that works together with scroll views inside: it only takes over
/// when they cannot scroll further in that direction.
package struct KitePan: UIViewRepresentable {
    var isEnabled = true
    /// Receives the touch in the coordinates of this view, and its velocity.
    var canBegin: (CGPoint, CGPoint) -> Bool
    var began: () -> Void
    var moved: (CGPoint) -> Void
    /// Receives the velocity in points per second.
    var ended: (CGPoint) -> Void

    package init(
        isEnabled: Bool = true, canBegin: @escaping (CGPoint, CGPoint) -> Bool, began: @escaping () -> Void,
        moved: @escaping (CGPoint) -> Void, ended: @escaping (CGPoint) -> Void
    ) {
        self.isEnabled = isEnabled
        self.canBegin = canBegin
        self.began = began
        self.moved = moved
        self.ended = ended
    }

    package func makeCoordinator() -> Coordinator { Coordinator(self) }

    package func makeUIView(context: Context) -> Anchor {
        let view = Anchor()
        view.isUserInteractionEnabled = false
        view.coordinator = context.coordinator
        return view
    }

    package func updateUIView(_ view: Anchor, context: Context) {
        context.coordinator.pan = self
        context.coordinator.recognizer.isEnabled = isEnabled
    }

    package static func dismantleUIView(_ view: Anchor, coordinator: Coordinator) {
        coordinator.recognizer.view?.removeGestureRecognizer(coordinator.recognizer)
    }

    package final class Anchor: UIView {
        weak var coordinator: Coordinator?

        package override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let coordinator else { return }
            coordinator.anchor = self
            coordinator.recognizer.view?.removeGestureRecognizer(coordinator.recognizer)
            guard window != nil else { return }
            // SwiftUI draws siblings in separate views, so listen on the whole screen.
            var responder: UIResponder? = self
            while let next = responder, !(next is UIViewController) { responder = next.next }
            (responder as? UIViewController)?.view.addGestureRecognizer(coordinator.recognizer)
        }
    }

    @MainActor
    package final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var pan: KitePan
        weak var anchor: UIView?
        let recognizer = UIPanGestureRecognizer()

        init(_ pan: KitePan) {
            self.pan = pan
            super.init()
            recognizer.maximumNumberOfTouches = 1
            recognizer.delegate = self
            recognizer.addTarget(self, action: #selector(handle))
        }

        @objc private func handle() {
            let point = recognizer.translation(in: nil)
            switch recognizer.state {
            case .began:
                // Leave out the distance it took to recognise the pan, so nothing jumps.
                recognizer.setTranslation(.zero, in: nil)
                pan.began()
            case .changed: pan.moved(point)
            case .ended: pan.ended(recognizer.velocity(in: nil))
            case .cancelled, .failed: pan.ended(.zero)
            default: break
            }
        }

        package func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let anchor, let root = recognizer.view else { return false }
            let velocity = recognizer.velocity(in: nil)
            guard pan.canBegin(recognizer.location(in: anchor), velocity) else { return false }
            var view = root.hitTest(recognizer.location(in: root), with: nil)
            while let current = view {
                if let scroll = current as? UIScrollView, !Self.isAtStart(scroll, velocity) { return false }
                view = current.superview
            }
            return true
        }

        /// Whether a scroll view has nothing left to show when pulled down, right or left.
        static func isAtStart(_ scroll: UIScrollView, _ velocity: CGPoint) -> Bool {
            let inset = scroll.adjustedContentInset
            if abs(velocity.y) > abs(velocity.x) {
                let scrolls = scroll.contentSize.height + inset.top + inset.bottom > scroll.bounds.height + 1
                return velocity.y < 0 || !scrolls || scroll.contentOffset.y <= 1 - inset.top
            }
            let scrolls = scroll.contentSize.width + inset.left + inset.right > scroll.bounds.width + 1
            if !scrolls { return true }
            let end = scroll.contentSize.width + inset.right - scroll.bounds.width
            return velocity.x > 0 ? scroll.contentOffset.x <= 1 - inset.left : scroll.contentOffset.x >= end - 1
        }

        /// Scroll views and the swipe back wait for the answer; the screen edge stays with the system.
        package func gestureRecognizer(
            _ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            // A sheet inside a drawer: two of these would wait for each other for ever.
            if other.delegate is Coordinator { return false }
            return other is UIPanGestureRecognizer && !(other is UIScreenEdgePanGestureRecognizer)
        }
    }
}
#endif
