#if os(iOS)
import UIKit
import XCTest
@testable import KitestringUI

@MainActor
final class KiteMorphTests: XCTestCase {
    private func card(_ frame: CGRect, radius: CGFloat, color: UIColor, font: CGFloat, title: CGRect) -> UIView {
        let root = UIView()
        let card = UIView(frame: frame)
        card.matchedID = "card"
        card.backgroundColor = color
        card.layer.cornerRadius = radius
        let label = UILabel(frame: title)
        label.matchedID = "title"
        label.text = "Title"
        label.font = .systemFont(ofSize: font)
        card.addSubview(label)
        root.addSubview(card)
        return root
    }

    func testEveryElementIsHalfwayAtHalf() throws {
        let morph = KiteMorphView(
            from: card(CGRect(x: 0, y: 700, width: 200, height: 60), radius: 10, color: .black,
                       font: 14, title: CGRect(x: 10, y: 10, width: 100, height: 20)),
            to: card(CGRect(x: 0, y: 100, width: 400, height: 600), radius: 30, color: .white,
                     font: 34, title: CGRect(x: 50, y: 300, width: 300, height: 40))
        )
        morph.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        morph.layoutIfNeeded()
        morph.progress = 0.5

        let boxes = morph.subviews[2].subviews
        XCTAssertEqual(boxes.count, 2)
        XCTAssertEqual(boxes[0].frame, CGRect(x: 0, y: 400, width: 300, height: 330))
        XCTAssertEqual(boxes[0].layer.cornerRadius, 20)
        var white: CGFloat = 0
        boxes[0].backgroundColor?.getWhite(&white, alpha: nil)
        XCTAssertEqual(white, 0.5, accuracy: 0.01)
        let label = try XCTUnwrap(boxes[1].subviews.first as? UILabel)
        XCTAssertEqual(label.font.pointSize, 24)
        XCTAssertEqual(boxes[1].frame, CGRect(x: 30, y: 555, width: 200, height: 30))

        morph.progress = 1
        XCTAssertFalse(morph.to.isHidden)
        XCTAssertTrue(morph.from.isHidden)
        XCTAssertTrue(morph.subviews[2].subviews.isEmpty)
    }

    func testProgressCanBeGrabbedAndReleased() {
        let progress = KiteProgress()
        progress.open()
        progress.advance(by: 0.08)
        let value = progress.value
        XCTAssertTrue(value > 0 && value < 1)
        progress.beginDrag()
        progress.drag(by: 0)
        XCTAssertEqual(progress.value, value)
        progress.endDrag(velocity: -5)
        XCTAssertFalse(progress.isOpen)
        for _ in 0..<240 { progress.advance(by: 1 / 120) }
        XCTAssertEqual(progress.value, 0)
    }
}
#endif
