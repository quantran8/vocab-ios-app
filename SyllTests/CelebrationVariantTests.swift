import XCTest
@testable import Syll

final class CelebrationVariantTests: XCTestCase {
    /// A session ends with a short variant; the milestones' scenes are never picked at random.
    func testPickIsShortAndNeverRepeats() {
        for last in CelebrationVariant.allCases {
            for _ in 0..<50 {
                let pick = CelebrationVariant.pick(after: last)
                XCTAssertTrue(pick.isShort)
                XCTAssertNotEqual(pick, last)
            }
        }
    }

    func testNextRemembersTheLastOne() throws {
        let name = "CelebrationVariantTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        for _ in 0..<50 {
            let first = CelebrationVariant.next(defaults: defaults)
            XCTAssertNotEqual(CelebrationVariant.next(defaults: defaults), first)
        }
    }

    func testEveryVariantHasItsSoundtrack() {
        for variant in CelebrationVariant.allCases {
            XCTAssertNotNil(Bundle.main.url(forResource: variant.soundtrack, withExtension: "wav"), variant.rawValue)
        }
    }

    // MARK: - Milestones

    private let tierUp = TierUp(level: 4, key: .steadyEffort, unlockedAt: .distantPast)

    /// Collection, then Tier, then words: the rarest is celebrated, the others get a card.
    func testTheRarestMilestoneWins() {
        let words = WordMilestone(words: 100)
        XCTAssertEqual(CelebrationMilestone(finishedCollection: true, tierUp: tierUp, wordMilestone: words), .collection)
        XCTAssertEqual(CelebrationMilestone(finishedCollection: false, tierUp: tierUp, wordMilestone: words),
                       .tier(level: 4, key: .steadyEffort))
        XCTAssertEqual(CelebrationMilestone(finishedCollection: false, tierUp: nil, wordMilestone: words), .words(100))
        XCTAssertNil(CelebrationMilestone(finishedCollection: false, tierUp: nil, wordMilestone: nil))
    }

    func testATierWithoutAKeyIsNotCelebrated() {
        let unnamed = TierUp(level: 9, key: nil, unlockedAt: .distantPast)
        XCTAssertNil(CelebrationMilestone(finishedCollection: false, tierUp: unnamed, wordMilestone: nil))
    }

    func testEveryMilestoneHasItsOwnScene() {
        let milestones: [CelebrationMilestone] = [.words(50), .collection, .tier(level: 1, key: .firstSteps)]
        XCTAssertEqual(milestones.map(\.variant), [.count, .complete, .unlock])
        XCTAssertEqual(Set(milestones.map(\.variant.artboard)).count, 3)
        XCTAssertFalse(milestones.contains { $0.variant.isShort })
    }

    func testCountStartsAtTheMilestoneBefore() {
        let expected = [50: 0, 100: 50, 250: 100, 500: 250, 1000: 500, 2000: 1000, 12000: 11000]
        for (words, start) in expected {
            XCTAssertEqual(WordMilestone(words: words).countsFrom, start, "\(words)")
        }
    }

    /// The small fireworks stop one word short; only the big one shows the milestone.
    func testCountRisesToOneWordShort() {
        for words in [50, 100, 250, 1000, 10000] {
            let milestone = WordMilestone(words: words)
            let counted = (0...14).map { milestone.counted(step: $0, of: 14) }
            XCTAssertEqual(counted.first, milestone.countsFrom)
            XCTAssertEqual(counted.last, words - 1)
            XCTAssertEqual(counted, counted.sorted())
        }
    }

    func testWordMilestoneDecodesAndIsOptional() throws {
        struct Payload: Decodable { var wordMilestone: WordMilestone? }
        let decoder = JSONDecoder()
        XCTAssertEqual(try decoder.decode(Payload.self, from: Data(#"{"wordMilestone":{"words":250}}"#.utf8)).wordMilestone,
                       WordMilestone(words: 250))
        XCTAssertNil(try decoder.decode(Payload.self, from: Data("{}".utf8)).wordMilestone)
    }
}
