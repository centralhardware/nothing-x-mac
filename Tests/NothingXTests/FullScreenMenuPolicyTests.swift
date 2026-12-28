import XCTest
@testable import NothingX

final class FullScreenMenuPolicyTests: XCTestCase {
    func testAccessoryOnlyOverAnotherAppsFullScreenSpace() {
        XCTAssertEqual(FullScreenMenuPolicy.policy(fullScreenSpace: true, appIsActive: false), .accessory)
        XCTAssertEqual(FullScreenMenuPolicy.policy(fullScreenSpace: true, appIsActive: true), .regular)
        XCTAssertEqual(FullScreenMenuPolicy.policy(fullScreenSpace: false, appIsActive: false), .regular)
        XCTAssertEqual(FullScreenMenuPolicy.policy(fullScreenSpace: false, appIsActive: true), .regular)
    }
}
