#if os(iOS)
import SwiftUI
import XCTest
@testable import Kitestring

@MainActor
final class KiteScrollTests: XCTestCase {
    func testReportsProgressOnlyWhenItChanges() {
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        scroll.contentSize = CGSize(width: 100, height: 1000)
        var seen: [Double] = []
        scroll.onScrollProgress(from: 100, to: 200) { seen.append($0) }
        for y in [0, 50, 150, 200, 400, 150] { scroll.contentOffset.y = CGFloat(y) }
        XCTAssertEqual(seen, [0, 0.5, 1, 0.5])
    }

    func testCallingAgainReplacesTheFirst() {
        let scroll = UIScrollView()
        var (first, second) = (0, 0)
        scroll.onScrollProgress(to: 100) { _ in first += 1 }
        scroll.onScrollProgress(to: 100) { _ in second += 1 }
        scroll.contentOffset.y = 50
        XCTAssertEqual(first, 1)
        XCTAssertEqual(second, 2)
    }

    /// The way iOS 16 and 17 find the scroll view, for both kinds.
    func testFinderFindsScrollViewAndList() throws {
        try checkFinder(ScrollView { Color.red.frame(height: 3000) })
        try checkFinder(List(0..<100, id: \.self) { Text("\($0)") })
    }

    private func checkFinder(_ content: some View, line: UInt = #line) throws {
        var progress: Double?
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let window = scene.map(UIWindow.init(windowScene:)) ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        window.rootViewController = UIHostingController(rootView: content.background(
            ScrollFinder(start: 0, end: 200) { progress = $0 }
        ))
        window.isHidden = false
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        XCTAssertEqual(progress, 0, line: line)
        let scroll = try XCTUnwrap(find(in: window), line: line)
        scroll.contentOffset.y = 100 - scroll.adjustedContentInset.top
        XCTAssertEqual(try XCTUnwrap(progress), 0.5, accuracy: 0.01, line: line)
        window.isHidden = true
    }

    private func find(in view: UIView) -> UIScrollView? {
        (view as? UIScrollView) ?? view.subviews.lazy.compactMap(find).first
    }
}
#endif
