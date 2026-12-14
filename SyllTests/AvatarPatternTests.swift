import UIKit
import XCTest
@testable import Syll

final class AvatarPatternTests: XCTestCase {
    func testEveryPatternHasArtAndExactlyOneKey() {
        for pattern in AvatarPattern.allCases {
            XCTAssertNotNil(UIImage(named: pattern.assetName), pattern.rawValue)
        }
        XCTAssertEqual(AvatarPattern.byKey.count, AvatarPattern.allCases.count)
        XCTAssertEqual(Set(AvatarPattern.byKey.values), Set(AvatarPattern.allCases))
    }

    func testUnknownKeyHasNoPattern() {
        XCTAssertNil(AvatarPattern(key: ""))
        XCTAssertNil(AvatarPattern(key: "from_a_newer_server"))
    }
}
