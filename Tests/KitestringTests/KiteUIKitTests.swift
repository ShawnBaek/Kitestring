#if os(iOS)
import UIKit
import XCTest
@testable import Kitestring

@MainActor
final class KiteUIKitTests: XCTestCase {
    /// Lays out like a table view cell does with its accessory view.
    private final class Rereading: UIView {
        override func layoutSubviews() {
            super.layoutSubviews()
            for child in subviews {
                child.frame = CGRect(origin: CGPoint(x: bounds.width - child.frame.width, y: 0), size: child.frame.size)
            }
        }
    }

    func testKeepsItsSizeInAParentThatRereadsTheFrame() {
        let parent = Rereading(frame: CGRect(x: 0, y: 0, width: 300, height: 60))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 60))
        window.addSubview(parent)
        window.isHidden = false
        let tick = UIView(frame: CGRect(x: 0, y: 0, width: 26, height: 26))
        parent.addSubview(tick)
        tick.kite(appear: .unfurl.with(\.scale, 0.3))
        let end = Date().addingTimeInterval(1.2)
        while Date() < end {
            parent.setNeedsLayout()
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        }
        XCTAssertEqual(tick.bounds.width, 26, accuracy: 0.01)
        XCTAssertEqual(tick.frame.maxX, 300, accuracy: 0.01)
        XCTAssertTrue(tick.transform.isIdentity)
        XCTAssertEqual(tick.alpha, 1)
    }

    func testAResizeWhileMovingIsKept() {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 50))
        view.kite(appear: .unfurl)
        view.bounds.size = CGSize(width: 140, height: 50)
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(view.bounds.size, CGSize(width: 140, height: 50))
    }
}
#endif
