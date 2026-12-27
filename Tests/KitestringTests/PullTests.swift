import XCTest
import Kitestring

final class PullTests: XCTestCase {
    func testProgressBetweenStartAndEnd() {
        XCTAssertEqual(normalized(0.0, from: 0, to: 120), 0)
        XCTAssertEqual(normalized(60.0, from: 0, to: 120), 0.5)
        XCTAssertEqual(normalized(120.0, from: 0, to: 120), 1)
        XCTAssertEqual(normalized(CGFloat(75), from: 50, to: 100), 0.5)
    }

    func testStaysWithinZeroAndOne() {
        XCTAssertEqual(normalized(-40.0, from: 0, to: 120), 0)
        XCTAssertEqual(normalized(500.0, from: 0, to: 120), 1)
    }

    func testReversedRange() {
        XCTAssertEqual(normalized(300.0, from: 300, to: 100), 0)
        XCTAssertEqual(normalized(150.0, from: 300, to: 100), 0.75)
        XCTAssertEqual(normalized(50.0, from: 300, to: 100), 1)
    }

    func testEqualStartAndEnd() {
        XCTAssertEqual(normalized(9.0, from: 10, to: 10), 0)
        XCTAssertEqual(normalized(10.0, from: 10, to: 10), 1)
    }

    func testCurvesKeepEndpointsAndShapeTheMiddle() {
        for curve in [Curve.linear, .easeIn, .easeOut, .easeInOut] {
            XCTAssertEqual(normalized(0.0, from: 0, to: 1, curve: curve), 0)
            XCTAssertEqual(normalized(1.0, from: 0, to: 1, curve: curve), 1)
        }
        XCTAssertEqual(normalized(0.5, from: 0, to: 1, curve: .easeIn), 0.25)
        XCTAssertEqual(normalized(0.5, from: 0, to: 1, curve: .easeOut), 0.75)
    }
}
