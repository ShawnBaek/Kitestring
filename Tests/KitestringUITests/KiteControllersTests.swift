#if os(iOS)
import UIKit
import XCTest
@testable import KitestringUI

@MainActor
final class KiteControllersTests: XCTestCase {
    private func show(_ controller: UIViewController) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        wait(0.1)
        return window
    }

    private func wait(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

    func testTheDrawerMovesThePageAndReportsProgress() {
        let page = UIViewController()
        let drawer = KiteDrawerController(menu: UIViewController(), page: page, style: .standard.with(\.width, 200))
        var last = -1.0
        drawer.onProgress = { last = $0 }
        let window = show(drawer)
        XCTAssertEqual(last, 0)
        XCTAssertTrue(page.kiteDrawer === drawer)

        page.kiteDrawer?.isOpen = true
        wait(1)
        XCTAssertEqual(last, 1, accuracy: 0.001)
        XCTAssertEqual(page.view.convert(CGPoint.zero, to: window).x, 200, accuracy: 1)
    }

    func testAnotherPageTakesThePlaceOfTheFirst() {
        let first = UIViewController(), second = UIViewController()
        let drawer = KiteDrawerController(menu: UIViewController(), page: first)
        let window = show(drawer)
        drawer.page = second
        wait(0.2)
        XCTAssertNil(first.view.window)
        XCTAssertTrue(second.view.window === window)
        XCTAssertTrue(second.kiteDrawer === drawer)
    }

    func testTheSheetRises() {
        let sheet = UIViewController()
        let screen = KiteSheetController(behind: UIViewController(), sheet: sheet, top: 90, peek: 120)
        let window = show(screen)
        let low = sheet.view.convert(CGPoint.zero, to: window).y
        sheet.kiteSheet?.isRaised = true
        wait(1)
        XCTAssertLessThan(sheet.view.convert(CGPoint.zero, to: window).y, low - 300)
    }

    func testTheFloatingSheetStopsWhereItIsTold() {
        let sheet = UIViewController()
        let screen = KiteFloatingSheetController(behind: UIViewController(), sheet: sheet)
        var last = -1.0
        screen.onProgress = { last = $0 }
        let window = show(screen)
        sheet.kiteFloatingSheet?.stop = .fraction(0.45)
        wait(1)
        XCTAssertEqual(last, 0.5, accuracy: 0.01)
        XCTAssertEqual(window.bounds.height, 800)
    }

    func testAPageKeepsItsOwnDarkLook() {
        let page = UIViewController()
        page.overrideUserInterfaceStyle = .dark
        let window = show(KiteDrawerController(menu: UIViewController(), page: page))
        XCTAssertEqual(page.traitCollection.userInterfaceStyle, .dark)
        XCTAssertNotNil(window)
    }
}
#endif
