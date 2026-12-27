#if os(iOS)
import UIKit
import XCTest
@testable import Kitestring

@MainActor
final class KiteEngineTests: XCTestCase {
    private func settle(_ engine: KiteEngine) {
        for _ in 0..<360 { engine.advance(by: 1 / 120) }
    }

    func testShowThenHide() {
        let engine = KiteEngine()
        var hidden = 0
        engine.onHidden = { hidden += 1 }
        engine.show(.rise)
        XCTAssertEqual(engine.pose.opacity, 0)
        settle(engine)
        XCTAssertEqual(engine.pose, .init())

        engine.hide()
        XCTAssertTrue(engine.isPresent)
        for _ in 0..<360 where engine.isPresent { engine.advance(by: 1 / 120) }
        XCTAssertFalse(engine.isPresent)
        XCTAssertEqual(hidden, 1)
    }

    func testReversingHalfwayDoesNotJump() {
        let engine = KiteEngine()
        var hidden = 0
        engine.onHidden = { hidden += 1 }
        engine.show(.rise)
        settle(engine)
        engine.hide()
        engine.advance(by: 0.08)
        let before = engine.pose
        engine.show(.unfurl)
        XCTAssertEqual(engine.pose, before)
        settle(engine)
        XCTAssertEqual(engine.pose.opacity, 1)
        XCTAssertEqual(hidden, 0)
    }

    func testGrabbingInFlightFollowsFingerFromCurrentPosition() {
        let engine = KiteEngine()
        engine.show(.rise)
        engine.advance(by: 0.05)
        let y = engine.pose.y
        engine.beginDrag()
        XCTAssertEqual(engine.pose.y, y)
        engine.drag(x: 0, y: 30)
        engine.advance(by: 0.1)
        XCTAssertEqual(engine.pose.y, y + 30, accuracy: 1e-9)
    }

    func testReleaseCarriesFingerVelocity() {
        let engine = KiteEngine()
        engine.show(.rise)
        settle(engine)
        engine.beginDrag()
        engine.drag(x: 0, y: 40)
        engine.endDrag(velocityX: 0, velocityY: 300)
        engine.advance(by: 0.005)
        XCTAssertGreaterThan(engine.pose.y, 40)
        XCTAssertTrue(engine.isShown)
        settle(engine)
        XCTAssertEqual(engine.pose.y, 0)
    }

    func testFlickDismisses() {
        let engine = KiteEngine()
        engine.show(.rise)
        settle(engine)
        engine.beginDrag()
        engine.drag(x: 0, y: 40)
        engine.endDrag(velocityX: 0, velocityY: 1500)
        XCTAssertFalse(engine.isShown)
        for _ in 0..<360 where engine.isPresent { engine.advance(by: 1 / 120) }
        XCTAssertFalse(engine.isPresent)
    }

    func testDragLeftDismisses() {
        let engine = KiteEngine()
        engine.dragSettings = .left.with(\.distance, 50)
        engine.show(.fade)
        settle(engine)
        engine.beginDrag()
        engine.drag(x: -60, y: 200)
        XCTAssertEqual(engine.pose.x, -60)
        XCTAssertEqual(engine.pose.y, 0)
        engine.endDrag(velocityX: 0, velocityY: 0)
        XCTAssertFalse(engine.isShown)
    }

    func testHapticsAreOffUntilTurnedOn() {
        var played: [Haptic] = []
        for haptics in [false, true] {
            let engine = KiteEngine()
            engine.play = { played.append($0) }
            engine.playsHaptics = haptics
            engine.show(.rise)
            settle(engine)
            engine.beginDrag()
            engine.drag(x: 0, y: 130)
            engine.endDrag(velocityX: 0, velocityY: 0)
            if !haptics { XCTAssertEqual(played, []) }
        }
        XCTAssertEqual(played, [.soft, .rigid, .light])
    }

    func testUIKitViewAnimatesOnItsOwn() async throws {
        let view = UIView()
        let done = expectation(description: "hidden")
        view.kite(onDismiss: { done.fulfill() })
        XCTAssertEqual(view.alpha, 0)
        try await Task.sleep(nanoseconds: 1_500_000_000)
        XCTAssertEqual(view.alpha, 1)
        XCTAssertEqual(view.transform, .identity)
        view.kite(isShown: false)
        await fulfillment(of: [done], timeout: 3)
        XCTAssertTrue(view.isHidden)
    }

    func testViewIsReleased() {
        weak var released: UIView?
        autoreleasepool {
            let view = UIView()
            view.kite()
            released = view
        }
        XCTAssertNil(released)
    }
}
#endif
