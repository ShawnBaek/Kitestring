import XCTest
import Kitestring

final class PullTests: XCTestCase {
    func testProgressBetweenStartAndEnd() {
        XCTAssertEqual(pull(0.0, from: 0, to: 120), 0)
        XCTAssertEqual(pull(60.0, from: 0, to: 120), 0.5)
        XCTAssertEqual(pull(120.0, from: 0, to: 120), 1)
        XCTAssertEqual(pull(CGFloat(75), from: 50, to: 100), 0.5)
    }

    func testStaysWithinZeroAndOne() {
        XCTAssertEqual(pull(-40.0, from: 0, to: 120), 0)
        XCTAssertEqual(pull(500.0, from: 0, to: 120), 1)
    }

    func testReversedRange() {
        XCTAssertEqual(pull(300.0, from: 300, to: 100), 0)
        XCTAssertEqual(pull(150.0, from: 300, to: 100), 0.75)
        XCTAssertEqual(pull(50.0, from: 300, to: 100), 1)
    }

    func testEqualStartAndEnd() {
        XCTAssertEqual(pull(9.0, from: 10, to: 10), 0)
        XCTAssertEqual(pull(10.0, from: 10, to: 10), 1)
    }

    func testCurvesKeepEndpointsAndShapeTheMiddle() {
        for curve in [Curve.linear, .easeIn, .easeOut, .easeInOut] {
            XCTAssertEqual(pull(0.0, from: 0, to: 1, curve: curve), 0)
            XCTAssertEqual(pull(1.0, from: 0, to: 1, curve: curve), 1)
        }
        XCTAssertEqual(pull(0.5, from: 0, to: 1, curve: .easeIn), 0.25)
        XCTAssertEqual(pull(0.5, from: 0, to: 1, curve: .easeOut), 0.75)
    }
}
