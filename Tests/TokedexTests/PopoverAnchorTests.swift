import AppKit
import XCTest
@testable import Tokedex

/// The popover points at a spot fixed when it opens. In a full-screen Space the menu bar hides as the mouse leaves it
/// and takes the status item off screen: a popover still anchored to the status item went to the screen's top left at
/// its next resize (a player, 2026-12-09).
final class PopoverAnchorTests: XCTestCase {
    private let screen = NSRect(x: 0, y: 0, width: 1512, height: 982)
    private let visible = NSRect(x: 0, y: 0, width: 1512, height: 945)

    func testTheStatusItemsSpotWhenItIsOnScreen() {
        let button = NSRect(x: 1300, y: 950, width: 40, height: 24)
        XCTAssertEqual(AppDelegate.anchorRect(buttonFrame: button, screens: [screen], activeVisibleFrame: visible), button,
                       "the spot is copied once: the menu bar hiding later moves nothing")
    }

    func testTheTopRightWhenTheStatusItemIsOffEveryScreen() {
        let hidden = NSRect(x: 1300, y: 2000, width: 40, height: 24)
        XCTAssertEqual(AppDelegate.anchorRect(buttonFrame: hidden, screens: [screen], activeVisibleFrame: visible),
                       NSRect(x: 1504, y: 944, width: 1, height: 1))
        XCTAssertEqual(AppDelegate.anchorRect(buttonFrame: nil, screens: [screen], activeVisibleFrame: visible),
                       NSRect(x: 1504, y: 944, width: 1, height: 1))
        XCTAssertNil(AppDelegate.anchorRect(buttonFrame: nil, screens: [], activeVisibleFrame: nil))
    }
}
