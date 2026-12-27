#if os(iOS)
import UIKit
import XCTest
@testable import Kitestring

@MainActor
final class KiteCellsTests: XCTestCase {
    private func wait(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }

    func testCellsThatComeTogetherFollowOneAnother() {
        let arrivals = CellArrivals()
        XCTAssertEqual(arrivals.turn(for: [0, 0], at: 10, offset: .zero), 0)
        XCTAssertEqual(arrivals.turn(for: [0, 1], at: 10.001, offset: .zero), 1)
        XCTAssertEqual(arrivals.turn(for: [0, 2], at: 10.002, offset: .zero), 2)
        // Scrolled a little later: a new row starts at once.
        XCTAssertEqual(arrivals.turn(for: [0, 3], at: 10.5, offset: CGPoint(x: 0, y: 200)), 0)
    }

    func testACellArrivesOncePerPlace() {
        let arrivals = CellArrivals()
        XCTAssertNotNil(arrivals.turn(for: [0, 0], at: 1, offset: .zero))
        XCTAssertNil(arrivals.turn(for: [0, 0], at: 3, offset: .zero))
    }

    func testFastScrollingLeavesCellsInPlace() {
        let arrivals = CellArrivals()
        _ = arrivals.turn(for: [0, 0], at: 1, offset: .zero)
        XCTAssertNil(arrivals.turn(for: [0, 1], at: 1.1, offset: CGPoint(x: 0, y: 600)))
    }

    func testAReusedCellIsSettledFirst() {
        let list = UICollectionView(frame: CGRect(x: 0, y: 0, width: 200, height: 200), collectionViewLayout: UICollectionViewFlowLayout())
        let cell = UICollectionViewCell(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        list.show(cell, at: [0, 0])
        XCTAssertTrue(cell.contentView.isHidden || cell.contentView.alpha < 1)
        wait(0.05)
        // Reused for a place that was already shown.
        list.show(cell, at: [0, 0])
        XCTAssertFalse(cell.contentView.isHidden)
        XCTAssertEqual(cell.contentView.alpha, 1)
        XCTAssertTrue(cell.contentView.transform.isIdentity)
    }

    func testViewsArriveOneAfterTheOther() {
        let views = (0..<3).map { _ in UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)) }
        for view in views { view.isHidden = true }
        views.show(after: 0.1, gap: 0.2)
        wait(0.25)
        XCTAssertGreaterThan(views[0].alpha, 0.1)
        XCTAssertTrue(views[2].isHidden || views[2].alpha < 0.05)
        wait(1.6)
        for view in views {
            XCTAssertFalse(view.isHidden)
            XCTAssertEqual(view.alpha, 1)
            XCTAssertTrue(view.transform.isIdentity)
        }
    }

    func testHidingWhileWaitingCancelsTheArrival() {
        let engine = KiteEngine()
        engine.reset(shown: false)
        engine.show(.rise, after: 0.5)
        engine.advance(by: 0.1)
        engine.hide()
        for _ in 0..<240 { engine.advance(by: 1.0 / 120) }
        XCTAssertFalse(engine.isShown)
        XCTAssertFalse(engine.isPresent)
    }

    func testAPressedButtonGivesAndComesBack() {
        let button = UIButton(frame: CGRect(x: 0, y: 0, width: 100, height: 40))
        button.shrinkOnPress(scale: 0.9)
        button.sendActions(for: .touchDown)
        XCTAssertEqual(button.transform.a, UIAccessibility.isReduceMotionEnabled ? 1 : 0.9, accuracy: 0.001)
        button.sendActions(for: .touchCancel)
        XCTAssertTrue(button.transform.isIdentity)
    }

    func testAPressedCellGivesAndComesBack() {
        let cell = UICollectionViewCell(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        cell.shrinkOnPress(scale: 0.9)
        cell.isHighlighted = true
        XCTAssertEqual(cell.transform.a, UIAccessibility.isReduceMotionEnabled ? 1 : 0.9, accuracy: 0.001)
        cell.isHighlighted = false
        XCTAssertTrue(cell.transform.isIdentity)
    }
}
#endif
