#if os(iOS)
import SwiftUI
import UIKit

extension View {
    /// Turns the scroll position of this `ScrollView` or `List` into progress for `showWithProgress`.
    ///
    ///     List { … }
    ///         .toolbar { ToolbarItem(placement: .principal) { Text(title).showWithProgress(.rise) } }
    ///         .scrollProgress(from: 0, to: 200)
    ///
    /// Put it after the modifiers whose content should follow. Only views that follow are
    /// updated while scrolling, not the whole screen.
    ///
    /// - Parameters:
    ///   - start: Scrolled distance in points where progress is 0. The top is 0.
    ///   - end: Scrolled distance where progress is 1.
    public func scrollProgress(from start: CGFloat = 0, to end: CGFloat) -> some View {
        modifier(ScrollProgress(start: start, end: end))
    }
}

private struct ScrollProgress: ViewModifier {
    let start: CGFloat
    let end: CGFloat
    @State private var progress = 0.0

    func body(content: Content) -> some View {
        watched(content).environment(\.kiteProgress, progress)
    }

    @ViewBuilder private func watched(_ content: Content) -> some View {
        if #available(iOS 18, *) {
            // Only calls back when progress changes, so nothing happens outside the range.
            content.onScrollGeometryChange(for: Double.self) {
                Double(normalized($0.contentOffset.y + $0.contentInsets.top, from: start, to: end))
            } action: { _, next in
                progress = next
            }
        } else {
            content.background(ScrollFinder(start: start, end: end) { progress = $0 })
        }
    }
}

/// Finds the scroll view it is the background of. For systems before iOS 18.
struct ScrollFinder: UIViewRepresentable {
    let start: CGFloat
    let end: CGFloat
    let onChange: (Double) -> Void

    func makeUIView(context: Context) -> Probe { Probe() }

    func updateUIView(_ probe: Probe, context: Context) {
        probe.settings = self
        probe.look()
    }

    final class Probe: UIView {
        var settings: ScrollFinder?
        private weak var found: UIScrollView?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            look()
        }

        func look() {
            // Not during the update itself: the scroll view may not be in place yet.
            DispatchQueue.main.async { [weak self] in self?.attach() }
        }

        private func attach() {
            guard let settings, window != nil else { return }
            if found?.window == nil { found = scrollView() }
            found?.onScrollProgress(from: settings.start, to: settings.end, onChange: settings.onChange)
        }

        private func scrollView() -> UIScrollView? {
            let here = convert(bounds, to: nil)
            var parent = superview
            while let current = parent {
                if let match = Self.first(in: current, covering: here) { return match }
                parent = current.superview
            }
            return nil
        }

        private static func first(in view: UIView, covering area: CGRect) -> UIScrollView? {
            if let scroll = view as? UIScrollView,
               scroll.convert(scroll.bounds, to: nil).insetBy(dx: -1, dy: -1).contains(area) { return scroll }
            for child in view.subviews { if let match = first(in: child, covering: area) { return match } }
            return nil
        }
    }
}

extension UIScrollView {
    /// Reports how far the user has scrolled between two points, from 0 to 1.
    /// Works beside your own delegate, and only calls back when the value changes.
    ///
    ///     tableView.onScrollProgress(from: 0, to: 200) { [weak self] progress in
    ///         self?.header.alpha = 1 - progress
    ///     }
    ///
    /// Calling it again replaces the previous one.
    public func onScrollProgress(from start: CGFloat = 0, to end: CGFloat, onChange: @escaping (Double) -> Void) {
        var last: Double?
        let watcher = observe(\.contentOffset, options: [.initial, .new]) { scroll, _ in
            // UIKit scrolls on the main thread only.
            MainActor.assumeIsolated {
                let next = Double(normalized(scroll.contentOffset.y + scroll.adjustedContentInset.top, from: start, to: end))
                guard next != last else { return }
                last = next
                onChange(next)
            }
        }
        objc_setAssociatedObject(self, &kiteScrollKey, watcher, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

private var kiteScrollKey: UInt8 = 0
#endif
