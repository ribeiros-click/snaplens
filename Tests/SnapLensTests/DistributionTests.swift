import XCTest
@testable import SnapLens

final class DistributionTests: XCTestCase {
    func testFirstRunEnablesDirectlyOutsideAppStore() {
        XCTAssertEqual(LoginItem.firstRunAction(handled: false, installed: true, alreadyOn: false, appStore: false), .enable)
    }

    func testFirstRunAsksForConsentInAppStore() {
        XCTAssertEqual(LoginItem.firstRunAction(handled: false, installed: true, alreadyOn: false, appStore: true), .ask)
    }

    func testFirstRunDoesNothingWhenHandledNotInstalledOrAlreadyOn() {
        for appStore in [false, true] {
            XCTAssertEqual(LoginItem.firstRunAction(handled: true, installed: true, alreadyOn: false, appStore: appStore), .none)
            XCTAssertEqual(LoginItem.firstRunAction(handled: false, installed: false, alreadyOn: false, appStore: appStore), .none)
            XCTAssertEqual(LoginItem.firstRunAction(handled: false, installed: true, alreadyOn: true, appStore: appStore), .none)
        }
    }

    func testDefaultBuildChecksForUpdates() {
        // `swift test` compila sem -DAPPSTORE: o build do DMG continua avisando de versão nova.
        XCTAssertFalse(Distribution.isAppStore)
        XCTAssertTrue(Distribution.checksForUpdates)
    }
}
