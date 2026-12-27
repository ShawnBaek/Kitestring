#if os(iOS)
import SwiftUI

extension View {
    /// Shows this view with a motion while a condition is true, and hides it with one when it is not.
    /// No `if` or `withAnimation` needed. While hidden, it takes no space.
    ///
    ///     CardView().show(when: isOpen, .rise)               // rises in, and leaves again
    ///     CardView().show(when: isOpen, .rise, hide: .fade)  // choose how it leaves
    ///     CardView().show(.rise)                             // once, when it first appears
    ///
    /// Changing `isShown` halfway continues from the current position and speed.
    public func show(
        when isShown: Bool = true,
        _ appear: Kite = .rise,
        hide dismiss: Kite = .reelIn,
        haptics: Bool = false
    ) -> some View {
        modifier(KiteModifier(
            isShown: Binding(get: { isShown }, set: { _ in }),
            appear: appear, dismiss: dismiss, drag: nil, haptics: haptics
        ))
    }

    /// Shows this view with a motion while a condition is true, and optionally lets the user drag it away.
    ///
    ///     CardView().show(when: $isOpen, .rise, drag: .down)    // dragging it away sets isOpen to false
    public func show(
        when isShown: Binding<Bool>,
        _ appear: Kite = .rise,
        hide dismiss: Kite = .reelIn,
        drag: KiteDrag? = nil,
        haptics: Bool = false
    ) -> some View {
        modifier(KiteModifier(
            isShown: isShown, appear: appear, dismiss: dismiss, drag: drag, haptics: haptics
        ))
    }
}

private struct KiteModifier: ViewModifier {
    @Binding var isShown: Bool
    let appear: Kite
    let dismiss: Kite
    let drag: KiteDrag?
    let haptics: Bool

    @StateObject private var engine = KiteEngine()
    @GestureState private var isTouching = false

    func body(content: Content) -> some View {
        ZStack {
            if engine.isPresent {
                content
                    .scaleEffect(engine.pose.scale)
                    .opacity(engine.pose.opacity)
                    .offset(x: engine.pose.x, y: engine.pose.y)
                    .gesture(gesture, including: drag == nil ? .subviews : .all)
            }
        }
        // Always in the hierarchy, even while the content is not.
        .background(
            Color.clear.frame(width: 0, height: 0)
                .onAppear { update(isShown) }
                .onDisappear { engine.finish() }
        )
        .onChange(of: isShown) { update($0) }
        .onChange(of: isTouching) { touching in
            // The system can cancel a gesture without calling onEnded.
            if !touching { end(velocity: .zero) }
        }
    }

    private func update(_ shown: Bool) {
        configure()
        if shown { engine.show(appear) } else { engine.hide() }
    }

    private var gesture: some Gesture {
        DragGesture(coordinateSpace: .global)
            .updating($isTouching) { _, touching, _ in touching = true }
            .onChanged { value in
                if !engine.isDragging {
                    configure()
                    engine.beginDrag()
                    if !isShown { isShown = true }
                }
                engine.drag(x: value.translation.width, y: value.translation.height)
            }
            .onEnded { value in
                if #available(iOS 17, *) {
                    end(velocity: value.velocity)
                } else {
                    end(velocity: CGSize(
                        width: (value.predictedEndTranslation.width - value.translation.width) * 4,
                        height: (value.predictedEndTranslation.height - value.translation.height) * 4
                    ))
                }
            }
    }

    private func configure() {
        engine.dismissKite = dismiss
        engine.playsHaptics = haptics
        if let drag { engine.dragSettings = drag }
    }

    private func end(velocity: CGSize) {
        guard engine.isDragging else { return }
        configure()
        engine.endDrag(velocityX: velocity.width, velocityY: velocity.height)
        if isShown != engine.isShown { isShown = engine.isShown }
    }
}
#endif
