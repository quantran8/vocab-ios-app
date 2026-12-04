import XCTest
@testable import Syll

final class DailyChallengeRunTests: XCTestCase {
    private func sets() throws -> [DailyChallengeSet] { try DailyChallengeLibrary.load().sets }

    func testBundledSetsAreValid() throws {
        let library = try DailyChallengeLibrary.load()
        XCTAssertEqual(library.sets.count, 7)
        XCTAssertEqual(library.validate(), [])
    }

    func testAPerfectRunScores200AndAWonWagerAddsHalf() throws {
        for set in try sets() {
            var run = DailyChallengeRun(content: set)
            while run.phase != .wagerOffer { DailyChallengeDriver.step(&run) }
            XCTAssertEqual(run.score, 200)
            XCTAssertEqual(run.hearts, 3)
            run.decideWager(plays: true)
            DailyChallengeDriver.step(&run)
            while run.phase != .finished { DailyChallengeDriver.step(&run) }
            XCTAssertEqual(run.score, 300)
            XCTAssertEqual(run.wager, .won)
        }
    }

    func testALostWagerTakesHalfAndNoHeart() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        while run.phase != .wagerOffer { DailyChallengeDriver.step(&run) }
        run.decideWager(plays: true)
        guard case .stress(let item)? = run.question else { return XCTFail("Set 1 ends on a stress question") }
        XCTAssertEqual(run.answerStress(item.stressedIndex == 0 ? 1 : 0), false)
        XCTAssertEqual(run.score, 100)
        XCTAssertEqual(run.hearts, 3)
        XCTAssertEqual(run.missedWords, [item.word])
    }

    func testStoppingKeepsTheScore() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        while run.phase != .wagerOffer { DailyChallengeDriver.step(&run) }
        run.decideWager(plays: false)
        XCTAssertEqual(run.phase, .finished)
        XCTAssertEqual(run.score, 200)
    }

    func testThreeWrongPairsEndTheRunWithoutAWager() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        run.beginSegment()
        for heartsLeft in [2, 1, 0] {
            XCTAssertEqual(run.match(wordSlot: 0, meaningSlot: try XCTUnwrap(run.meaningSlots.firstIndex { $0 != run.wordSlots[0] })), false)
            XCTAssertEqual(run.hearts, heartsLeft)
        }
        XCTAssertEqual(run.phase, .answered(correct: false))
        run.advance()
        XCTAssertEqual(run.phase, .finished)
        XCTAssertNil(run.wager)
    }

    func testEitherLetterOfAnExtraDoubleIsAccepted() throws {
        let item = try XCTUnwrap(try sets().flatMap(\.spelling).first { $0.shown == "proffit" })
        XCTAssertEqual(item.acceptedIndices, [3, 4])
        let missing = try XCTUnwrap(try sets().flatMap(\.spelling).first { $0.shown == "aford" })
        XCTAssertEqual(missing.acceptedIndices, [1])
    }
}

/// Plays the right answer for whatever is on screen.
enum DailyChallengeDriver {
    static func step(_ run: inout DailyChallengeRun) {
        switch run.phase {
        case .intro: run.beginSegment()
        case .question, .wagerQuestion:
            switch run.question {
            case .stress(let item): _ = run.answerStress(item.stressedIndex)
            case .spelling(let item): _ = run.foundLetter ? run.pickFix(item.correctFix) : run.tapLetter(item.wrongIndex)
            case nil:
                guard let word = run.wordSlots.firstIndex(where: { $0 != nil }),
                      let meaning = run.meaningSlots.firstIndex(of: run.wordSlots[word]) else { return }
                _ = run.match(wordSlot: word, meaningSlot: meaning)
            }
        case .answered, .wagerAnswered: run.advance()
        case .wagerOffer, .finished: break
        }
    }
}

@MainActor
final class DailyChallengeStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private var date = Date(timeIntervalSince1970: 1_790_000_000)

    override func setUp() async throws {
        suiteName = "DailyChallengeStoreTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeStore(isOneSetADay: Bool = true) throws -> DailyChallengeStore {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        return DailyChallengeStore(
            sets: try DailyChallengeLibrary.load().sets, haptics: NoOpFeedback(), sounds: SilentSoundEffects(),
            speech: SilentSpeech(), isOneSetADay: isOneSetADay, defaults: defaults, now: { [unowned self] in self.date }, calendar: calendar
        )
    }

    private func finish(_ store: DailyChallengeStore) {
        store.play()
        for _ in 0..<200 {
            guard let run = store.run else { break }
            switch run.phase {
            case .intro: store.skipIntro()
            case .question, .wagerQuestion:
                switch run.question {
                case .stress(let item): store.answerStress(item.stressedIndex)
                case .spelling(let item): run.foundLetter ? store.pickFix(item.correctFix) : store.tapLetter(item.wrongIndex)
                case nil:
                    let word = run.wordSlots.firstIndex { $0 != nil } ?? 0
                    store.match(wordSlot: word, meaningSlot: run.meaningSlots.firstIndex(of: run.wordSlots[word]) ?? 0)
                }
            case .answered, .wagerAnswered: store.advance()
            case .wagerOffer: store.decideWager(plays: false)
            case .finished: return
            }
        }
    }

    func testOneSetADayAndOnePieceForEach() throws {
        let store = try makeStore()
        for day in 1...7 {
            store.open()
            XCTAssertEqual(store.status, .ready)
            finish(store)
            XCTAssertEqual(store.screen, .results)
            XCTAssertEqual(store.pieces, day)
            XCTAssertEqual(store.entries.last?.setID, day)
            XCTAssertEqual(store.status, day == 7 ? .allPlayed : .doneToday)
            store.closeResults()
            date += 86_400
        }
    }

    func testTheLabPlaysEverySetInARowThenStartsOver() throws {
        let store = try makeStore(isOneSetADay: false)
        store.open()
        for number in 1...7 {
            XCTAssertEqual(store.setNumber, number)
            finish(store)
            XCTAssertEqual(store.status, number == 7 ? .allPlayed : .ready)
            store.closeResults()
        }
        store.startOver()
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(store.setNumber, 1)
        XCTAssertEqual(store.pieces, 0)
        XCTAssertNil(store.bestScore)
        XCTAssertEqual(try makeStore(isOneSetADay: false).entries, [])
    }

    func testTheLabKeepsAnOpenRunOvernight() throws {
        let store = try makeStore(isOneSetADay: false)
        store.open()
        store.play()
        store.leave()
        date += 86_400
        store.open()
        XCTAssertEqual(store.status, .inProgress)
        XCTAssertFalse(store.closedAtMidnight)
    }

    func testARunIsPickedUpAtTheSameQuestionAfterARelaunch() throws {
        let store = try makeStore()
        store.open()
        store.play()
        store.skipIntro()
        let run = try XCTUnwrap(store.run)
        store.match(wordSlot: 0, meaningSlot: try XCTUnwrap(run.meaningSlots.firstIndex(of: run.wordSlots[0])))
        store.leave()

        let relaunched = try makeStore()
        relaunched.open()
        XCTAssertEqual(relaunched.status, .inProgress)
        relaunched.play()
        XCTAssertEqual(relaunched.run?.matchedCount, 1)
        XCTAssertEqual(relaunched.run?.score, 10)
    }

    func testAnUnfinishedRunClosesAtMidnightWithoutAPiece() throws {
        let store = try makeStore()
        store.open()
        store.play()
        store.leave()
        date += 86_400
        store.open()
        XCTAssertTrue(store.closedAtMidnight)
        XCTAssertEqual(store.entries.map(\.isCompleted), [false])
        XCTAssertEqual(store.pieces, 0)
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(store.setNumber, 2)
    }

    func testADayOffCostsNothing() throws {
        let store = try makeStore()
        store.open()
        finish(store)
        date += 3 * 86_400
        store.open()
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(store.setNumber, 2)
        XCTAssertEqual(store.pieces, 1)
    }
}
