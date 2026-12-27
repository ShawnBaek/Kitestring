import XCTest
@testable import Kitestring

final class SpringTests: XCTestCase {
    func testReachesTarget() {
        for bounce in [0.4, 0] {
            var spring = Spring(0)
            spring.target = 100
            spring.bounce = bounce
            for _ in 0..<240 { spring.advance(by: 1 / 120) }
            XCTAssertEqual(spring.value, 100, accuracy: 0.1)
        }
    }

    func testStepSizeDoesNotChangeTheMotion() {
        for bounce in [0.4, 0] {
            var fine = Spring(0)
            fine.target = 100
            fine.bounce = bounce
            var coarse = fine
            for _ in 0..<20 { fine.advance(by: 0.01) }
            coarse.advance(by: 0.2)
            XCTAssertEqual(fine.value, coarse.value, accuracy: 1e-6)
            XCTAssertEqual(fine.velocity, coarse.velocity, accuracy: 1e-6)
        }
    }

    func testRetargetingKeepsMomentum() {
        var spring = Spring(0)
        spring.target = 100
        spring.advance(by: 0.08)
        let turn = spring.value
        spring.target = 0
        spring.advance(by: 0.001)
        XCTAssertGreaterThan(spring.value, turn)
    }
}
