#if os(iOS)
@testable import Kitestring
import UIKit
import XCTest

@MainActor
final class KiteFlightTests: XCTestCase {
    private let container = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
    private let source = UIImageView(frame: CGRect(x: 20, y: 100, width: 80, height: 60))
    private let target = UIImageView(frame: CGRect(x: 0, y: 400, width: 400, height: 200))

    override func setUp() async throws {
        container.addSubview(source)
        container.addSubview(target)
        source.layer.cornerRadius = 10
        target.layer.cornerRadius = 30
    }

    func testPictureTravelsAndBothViewsHide() {
        let flight = KiteFlight(from: source, to: target)
        flight.render(0, in: container)
        XCTAssertEqual(flight.picture.frame, source.frame)
        XCTAssertEqual([source.alpha, target.alpha], [0, 0])
        flight.render(0.5, in: container)
        XCTAssertEqual(flight.picture.frame, CGRect(x: 10, y: 250, width: 240, height: 130))
        XCTAssertEqual(flight.picture.layer.cornerRadius, 20)
    }

    func testRealViewsReturnOnLanding() {
        let flight = KiteFlight(from: source, to: target)
        flight.render(0.5, in: container)
        flight.render(1, in: container)
        XCTAssertNil(flight.picture.superview)
        XCTAssertEqual([source.alpha, target.alpha], [1, 1])
    }

    func testPictureHeadsForTheFinalPlaceOfAnArrivingCard() {
        let lead = KiteLead()
        XCTAssertEqual(lead.offset(card: CGVector(dx: 0, dy: 450), progress: 0), .zero)
        XCTAssertEqual(lead.offset(card: CGVector(dx: 0, dy: 3), progress: 1).dy, 3)
    }

    func testHoldingAndLettingGoDoNotJump() {
        var lead = KiteLead()
        let card = CGVector(dx: 0, dy: 200)
        let before = lead.offset(card: card, progress: 0.5)
        lead.hold(card: card, progress: 0.5)
        XCTAssertEqual(lead.offset(card: card, progress: 0.5).dy, before.dy, accuracy: 0.001)
        // Attached to the finger once it has arrived.
        XCTAssertEqual(lead.offset(card: CGVector(dx: 0, dy: 90), progress: 1).dy, 90, accuracy: 0.001)

        let held = lead.offset(card: card, progress: 0.8)
        lead.release(card: card, progress: 0.8)
        XCTAssertEqual(lead.offset(card: card, progress: 0.8).dy, held.dy, accuracy: 0.001)
        XCTAssertEqual(lead.offset(card: CGVector(dx: 0, dy: 700), progress: 0.4).dy, held.dy, accuracy: 0.001)
    }
}
#endif
