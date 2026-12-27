#if os(iOS)
import SwiftUI

/// Pays for things that are slow only the first time, before anybody waits for them.
@MainActor
enum WarmUp {
    private static var didFormat = false

    /// The first formatted number in an app loads the rules of the locale, which takes several frames.
    static func numbers() {
        guard !didFormat else { return }
        didFormat = true
        Task.detached(priority: .utility) {
            _ = 1234.formatted()
            _ = 1234.5.formatted()
        }
    }

    /// Lays a view out once without showing it: `onAppear` and `task` do not run.
    static func layOut(_ view: some View) {
        let host = UIHostingController(rootView: view)
        host.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
    }

    /// Waits until the screen has arrived, and never works during a scroll.
    static func idle() async {
        try? await Task.sleep(nanoseconds: 500_000_000)
        guard !Task.isCancelled else { return }
        await withCheckedContinuation { done in
            RunLoop.main.perform(inModes: [.default]) { done.resume() }
        }
    }
}

/// Lays out `content` once while the app is idle. Passes its environment on, because
/// a page may need objects that only exist in the app's own view tree.
struct Warmer<Content: View>: View {
    @Environment(\.self) private var environment
    @State private var isDone = false
    let content: () -> Content?

    var body: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                guard !isDone else { return }
                await WarmUp.idle()
                guard !Task.isCancelled, let view = content() else { return }
                isDone = true
                WarmUp.layOut(view.environment(\.self, environment))
            }
    }
}
#endif
