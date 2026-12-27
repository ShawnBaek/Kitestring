#if os(iOS)
import XCTest
@testable import KitestringUI

@MainActor
final class KiteFloatingSheetTests: XCTestCase {
    private let heights: [CGFloat] = [76, 380, 780]

    private func engine(at index: Int = 1) -> StopEngine {
        let engine = StopEngine()
        engine.place(heights: heights, at: index)
        return engine
    }

    func testProgressIsSpreadEvenlyOverTheStops() {
        XCTAssertEqual(StopEngine.progress(of: 76, in: heights), 0)
        XCTAssertEqual(StopEngine.progress(of: 380, in: heights), 0.5)
        XCTAssertEqual(StopEngine.progress(of: 780, in: heights), 1)
        XCTAssertEqual(StopEngine.progress(of: 228, in: heights), 0.25)
        XCTAssertLessThan(StopEngine.progress(of: 60, in: heights), 0)
        XCTAssertGreaterThan(StopEngine.progress(of: 800, in: heights), 1)
        XCTAssertEqual(StopEngine.progress(of: 428, in: [76, 780]), 0.5)
    }

    func testAThrowLandsWhereItWouldReach() {
        XCTAssertEqual(engine().throwing(by: 20, velocity: 0), 1)
        XCTAssertEqual(engine().throwing(by: 20, velocity: 1800), 2)
        XCTAssertEqual(engine().throwing(by: -20, velocity: -1500), 0)
        XCTAssertEqual(engine(at: 2).throwing(by: -20, velocity: -6000), 0)
    }

    func testCatchingItHalfwayNeverJumps() {
        let engine = engine(at: 0)
        engine.head(to: 2)
        for _ in 0..<12 { engine.advance(by: 1 / 120) }
        let caught = engine.height!
        XCTAssertGreaterThan(caught, 90)
        engine.beginDrag()
        engine.drag(by: 0)
        XCTAssertEqual(engine.height!, caught, accuracy: 0.001)
        _ = engine.endDrag(velocity: 0)
        engine.advance(by: 1 / 120)
        XCTAssertEqual(engine.height!, caught, accuracy: 6)
    }
}

private extension StopEngine {
    func throwing(by distance: CGFloat, velocity: CGFloat) -> Int {
        beginDrag()
        drag(by: distance)
        return endDrag(velocity: velocity)
    }
}
#endif
