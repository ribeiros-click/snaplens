import XCTest
@testable import SnapLens

final class AppleAITests: XCTestCase {
    func testPromptIncludesLabelsAndText() {
        let p = AppleAI.prompt(labels: ["document", "screenshot"], text: "  Olá mundo \n")
        XCTAssertTrue(p.contains("document, screenshot"))
        XCTAssertTrue(p.hasSuffix("Olá mundo"))
    }

    func testPromptOmitsEmptySections() {
        let p = AppleAI.prompt(labels: [], text: "   ")
        XCTAssertFalse(p.contains("\n\n"))
    }

    func testPromptTruncatesLongText() {
        let long = String(repeating: "a", count: AppleAI.maxTextChars + 500)
        let p = AppleAI.prompt(labels: [], text: long)
        XCTAssertFalse(p.contains(String(repeating: "a", count: AppleAI.maxTextChars + 1)))
        XCTAssertTrue(p.contains(String(repeating: "a", count: AppleAI.maxTextChars)))
    }

    func testVisionFallbackListsLabelsAndText() {
        let d = OCR.visionDescription(labels: ["cat"], text: "miau")
        XCTAssertTrue(d.contains("cat"))
        XCTAssertTrue(d.contains("miau"))
    }
}
