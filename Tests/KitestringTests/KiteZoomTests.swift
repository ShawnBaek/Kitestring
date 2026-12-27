#if os(iOS)
import UIKit
import XCTest
@testable import Kitestring

@MainActor
final class KiteZoomTests: XCTestCase {
    private func run(_ engine: ZoomEngine, seconds: Double) {
        for _ in 0..<Int(seconds * 120) { engine.advance(by: 1 / 120) }
    }

    func testBackdropsFollowDarkMode() {
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        for backdrop in [KiteBackdrop.blurred, .cleared] {
            var white: CGFloat = 1
            UIColor(backdrop.veil).resolvedColor(with: dark).getWhite(&white, alpha: nil)
            XCTAssertLessThan(white, 0.2)
        }
    }

    func testSidewaysScrollViewsGiveWayAtBothEnds() {
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        scroll.contentSize = CGSize(width: 300, height: 100)
        let (right, left) = (CGPoint(x: 300, y: 0), CGPoint(x: -300, y: 0))
        XCTAssertTrue(KitePan.Coordinator.isAtStart(scroll, right))
        XCTAssertFalse(KitePan.Coordinator.isAtStart(scroll, left))
        scroll.contentOffset.x = 200
        XCTAssertFalse(KitePan.Coordinator.isAtStart(scroll, right))
        XCTAssertTrue(KitePan.Coordinator.isAtStart(scroll, left))
    }

    func testOpensAtTheSystemPaceAndReportsClosing() {
        let engine = ZoomEngine()
        var closed = 0
        engine.onClosed = { closed += 1 }
        engine.head(open: true)
        run(engine, seconds: 0.3)
        XCTAssertGreaterThan(engine.progress, 0.95)
        run(engine, seconds: 1)
        XCTAssertEqual(engine.progress, 1)
        XCTAssertEqual(closed, 0)
        engine.head(open: false)
        run(engine, seconds: 0.1)
        XCTAssertEqual(closed, 0)
        run(engine, seconds: 1)
        XCTAssertEqual(engine.progress, 0)
        XCTAssertGreaterThan(closed, 0)
    }

    func testCanBeCaughtWhileClosingAndSentBack() {
        let engine = ZoomEngine()
        engine.head(open: true, animated: false)
        engine.head(open: false)
        run(engine, seconds: 0.08)
        let caught = engine.progress
        XCTAssertTrue(caught > 0 && caught < 1)
        engine.beginDrag()
        engine.drag(by: CGPoint(x: 0, y: 40))
        XCTAssertEqual(engine.progress, caught)
        XCTAssertGreaterThan(engine.offset.height, 0)
        engine.release(velocity: .zero, open: true)
        run(engine, seconds: 1)
        XCTAssertEqual(engine.progress, 1)
        XCTAssertEqual(engine.offset, .zero)
    }

    func testWaitsForThePageThenMovesWithoutSkipping() {
        let engine = ZoomEngine()
        engine.waitForPage()
        engine.head(open: true)
        run(engine, seconds: 0.5)
        XCTAssertEqual(engine.progress, 0)
        engine.pageIsReady()
        run(engine, seconds: 0.02)
        XCTAssertLessThan(engine.progress, 0.01)
        run(engine, seconds: 1)
        XCTAssertEqual(engine.progress, 1)
    }

    func testClosingBeforeThePageIsReadyStillEnds() {
        let engine = ZoomEngine()
        var isClosed = false
        engine.onClosed = { isClosed = true }
        engine.waitForPage()
        engine.head(open: true)
        run(engine, seconds: 0.05)
        engine.head(open: false)
        run(engine, seconds: 0.1)
        XCTAssertTrue(isClosed)
        XCTAssertEqual(engine.progress, 0)
    }

    /// Turning around is the moment where imitations jump: position and speed must both carry over.
    func testTurningAroundNeverJumps() {
        let engine = ZoomEngine()
        engine.head(open: true)
        var values = [engine.progress]
        for frame in 1...240 {
            if frame % 12 == 0 { engine.head(open: !engine.isHeadingOpen) }
            engine.advance(by: 1 / 120)
            values.append(engine.progress)
        }
        let steps = zip(values.dropFirst(), values).map(-)
        let changes = zip(steps.dropFirst(), steps).map { abs($0 - $1) }
        XCTAssertLessThan(steps.map(abs).max()!, 0.07)
        XCTAssertLessThan(changes.max()!, 0.03)
    }

    func testReleaseKeepsTheSpeedOfTheFinger() {
        func distance(after velocity: CGFloat) -> CGFloat {
            let engine = ZoomEngine()
            engine.head(open: true, animated: false)
            engine.beginDrag()
            engine.drag(by: CGPoint(x: 0, y: 100))
            engine.release(velocity: CGPoint(x: 0, y: velocity), open: false)
            engine.advance(by: 1 / 120)
            return engine.offset.height
        }
        XCTAssertGreaterThan(distance(after: 1200), distance(after: 0) + 6)
    }

    func testPacesDescribeTheirSpring() {
        XCTAssertEqual(Kite.rise.pace(.gust).duration, Pace.gust.duration)
        XCTAssertEqual(Kite.rise.pace(.gust).bounce, Pace.gust.bounce)
        XCTAssertEqual(Kite.rise.pace(.gust).offsetY, Kite.rise.offsetY)
        XCTAssertEqual(Pace.steady.duration, Kite.systemDuration)
    }

    func testPanWaitsUntilTheScrollViewIsAtItsStart() {
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.contentSize = CGSize(width: 100, height: 500)
        let down = CGPoint(x: 0, y: 300)
        XCTAssertTrue(KitePan.Coordinator.isAtStart(scroll, down))
        scroll.contentOffset.y = 50
        XCTAssertFalse(KitePan.Coordinator.isAtStart(scroll, down))
        // It does not scroll sideways, so a drawer may open.
        XCTAssertTrue(KitePan.Coordinator.isAtStart(scroll, CGPoint(x: 300, y: 0)))
    }

    func testStepsStartOneAfterAnotherAndAllArrive() {
        XCTAssertGreaterThan(KiteTiming.step(0)(0.4), KiteTiming.step(1)(0.4))
        for index in [0, 3, 30] { XCTAssertEqual(KiteTiming.step(index)(1), 1) }
    }
}
#endif
