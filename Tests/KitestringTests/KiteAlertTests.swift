#if os(iOS)
@testable import Kitestring
import UIKit
import XCTest

@MainActor
final class KiteAlertTests: XCTestCase {
    /// Stiffness 522.35 and damping 45.71 at a mass of 1, read from `UIAlertController`.
    func testPaceIsTheSystems() {
        let omega = 2 * Double.pi / Pace.alert.duration
        XCTAssertEqual(omega * omega, 522.35, accuracy: 1)
        XCTAssertEqual(2 * (1 - Pace.alert.bounce) * omega, 45.71, accuracy: 0.05)
        XCTAssertEqual([Kite.alert.scale, Kite.alert.opacity], [1.2, 0])
        XCTAssertEqual([Kite.alertAway.scale, Kite.alertAway.opacity], [1, 0])
    }

    func testDimsAsTheSystemDoes() {
        func shade(_ style: UIUserInterfaceStyle) -> CGFloat {
            alertDim.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).cgColor.alpha
        }
        XCTAssertEqual(shade(.light), 0.2, accuracy: 0.001)
        XCTAssertEqual(shade(.dark), 0.48, accuracy: 0.001)
    }

    func testOnlyItsButtonsCloseIt() {
        let (page, alert) = (UIViewController(), UIViewController())
        page.presentAlert(alert)
        XCTAssertTrue(alert.isModalInPresentation)
        XCTAssertEqual(alert.preferredContentSize.width, 320)
    }

    func testKeepsItsOwnSize() {
        let alert = UIViewController()
        alert.preferredContentSize = CGSize(width: 280, height: 0)
        UIViewController().presentAlert(alert)
        XCTAssertEqual(alert.preferredContentSize.width, 280)
    }
}
#endif
