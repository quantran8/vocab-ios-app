import XCTest
@testable import Syll

final class ExampleTranslationTests: XCTestCase {
    private let sentence = "Please contact us by email."

    func testShowsARealTranslation() {
        XCTAssertEqual(ExampleTranslation.shown("Hãy liên hệ với chúng tôi qua email.", under: sentence),
                       "Hãy liên hệ với chúng tôi qua email.")
    }

    func testHidesATranslationThatRepeatsTheSentence() {
        XCTAssertNil(ExampleTranslation.shown(sentence, under: sentence))
        XCTAssertNil(ExampleTranslation.shown(" please contact us by email.\n", under: sentence))
    }

    func testHidesAMissingTranslation() {
        XCTAssertNil(ExampleTranslation.shown(nil, under: sentence))
        XCTAssertNil(ExampleTranslation.shown("  ", under: sentence))
    }
}
