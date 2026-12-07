import XCTest
@testable import Syll

/// Cross-checks `DailyChallengeRun` against the backend's `replayEvents` (vocab-backend
/// `src/modules/puzzle/domain/replay-events.ts`): every accepted case of `test/fixtures/puzzle-replay.json` is played through the
/// run, which must end the same way and send the same events. Copy the fixture again whenever the backend's rules change.
final class PuzzleBackendParityTests: XCTestCase {
    private struct Fixture: Decodable {
        struct Plan: Decodable {
            let rules: DailyChallengeRun.Rules
            let reward: DailyChallengeRun.Reward
            let order: [DailyChallengeSet.Segment]
            let match: [DailyChallengeSet.Pair]
            let stress: [DailyChallengeSet.StressItem]
            let spelling: [DailyChallengeSet.SpellingItem]
            let wager: DailyChallengeSet.Wager?
            /// A replay's first round; the rounds before it stay cleared.
            let startSegment: DailyChallengeSet.Segment?
        }

        struct Case: Decodable {
            struct Result: Decodable {
                let outcome: String
                let heartsLeft: Int
                let pieces: Int
            }

            let name: String
            let result: Result?
        }

        /// A replay after running out of hearts, which starts at the lost round.
        struct Replay: Decodable {
            let plan: Plan
            let cases: [Case]
        }

        let plan: Plan
        let cases: [Case]
        let replay: Replay
    }

    func testTheRunEndsLikeTheServerAndSendsTheSameEvents() throws {
        let data = Data(Self.json.utf8)
        let fixture = try JSONDecoder().decode(Fixture.self, from: data)
        let raw = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let played = try check(fixture.plan, fixture.cases, try XCTUnwrap(raw["cases"] as? [[String: Any]]), isReplay: false)
        XCTAssertGreaterThan(played, 5)
    }

    /// The replay starts at the round the hearts ran out in, with full hearts; events of the rounds before it are refused.
    func testAReplayStartsAtTheLostRoundLikeTheServer() throws {
        let data = Data(Self.json.utf8)
        let fixture = try JSONDecoder().decode(Fixture.self, from: data)
        let raw = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let replay = try XCTUnwrap(raw["replay"] as? [String: Any])
        XCTAssertNotNil(fixture.replay.plan.startSegment)
        let played = try check(fixture.replay.plan, fixture.replay.cases, try XCTUnwrap(replay["cases"] as? [[String: Any]]), isReplay: true)
        XCTAssertEqual(played, 2)
    }

    private func check(_ plan: Fixture.Plan, _ cases: [Fixture.Case], _ rawCases: [[String: Any]], isReplay: Bool) throws -> Int {
        let content = DailyChallengeSet(id: 0, order: plan.order, pairs: plan.match, stress: plan.stress, spelling: plan.spelling, wager: plan.wager)
        let start = plan.startSegment.flatMap { plan.order.firstIndex(of: $0) } ?? 0
        var played = 0
        for (index, item) in cases.enumerated() {
            guard let expected = item.result else { continue }
            let events = try XCTUnwrap(rawCases[index]["events"] as? [[String: Any]])
            var run = DailyChallengeRun(content: content, rules: plan.rules, reward: plan.reward, isReplay: isReplay, startSegment: start)
            for event in events { try Self.play(event, on: &run, in: item.name) }
            Self.settle(&run)
            while run.phase != .finished, case .answered = run.phase { run.advance() }
            if case .wagerAnswered = run.phase { run.advance() }
            XCTAssertEqual(run.phase, .finished, item.name)
            XCTAssertEqual(run.outcome.map(Self.wire), expected.outcome, item.name)
            XCTAssertEqual(run.hearts, expected.heartsLeft, item.name)
            XCTAssertEqual(run.pieces, expected.pieces, item.name)

            let body = try PuzzleCommitBody(endedAt: Date(timeIntervalSince1970: 0), segmentSeconds: [:], events: run.events).encoded()
            let sent = try XCTUnwrap((JSONSerialization.jsonObject(with: body) as? [String: Any])?["events"] as? [[String: Any]])
            XCTAssertEqual(sent as NSArray, events as NSArray, item.name)
            played += 1
        }
        return played
    }

    private static func wire(_ outcome: DailyChallengeRun.Outcome) -> String {
        switch outcome {
        case .outOfHearts: "out_of_hearts"
        case .cleared: "cleared"
        case .wagerWon: "wager_won"
        case .wagerLost: "wager_lost"
        }
    }

    /// Moves past the moments that wait for time: segment intros and answers on screen.
    private static func settle(_ run: inout DailyChallengeRun) {
        for _ in 0..<20 {
            switch run.phase {
            case .intro: run.beginSegment()
            case .answered where !run.isOutOfHearts, .wagerSpelled: run.advance()
            default: return
            }
        }
    }

    private static func play(_ event: [String: Any], on run: inout DailyChallengeRun, in name: String) throws {
        settle(&run)
        let index = event["letterIndex"] as? Int ?? event["syllableIndex"] as? Int ?? 0
        switch event["type"] as? String {
        case "match":
            let word = try XCTUnwrap(run.wordSlots.firstIndex { $0.map { run.content.pairs[$0].id } == event["wordQuestionId"] as? String }, name)
            let meaning = try XCTUnwrap(run.meaningSlots.firstIndex { $0.map { run.content.pairs[$0].id } == event["meaningQuestionId"] as? String }, name)
            XCTAssertNotNil(run.match(wordSlot: word, meaningSlot: meaning), name)
        case "stress", "wager_stress":
            XCTAssertNotNil(run.answerStress(index), name)
        case "spelling":
            XCTAssertNotNil(run.tapLetter(index), name)
            if let fix = event["fix"] as? String { XCTAssertNotNil(run.pickFix(fix), name) }
        case "wager":
            if case .answered = run.phase { run.advance() }
            run.decideWager(plays: event["accepted"] as? Bool ?? false)
        case "wager_letter":
            XCTAssertNotNil(run.tapWagerLetter(index), name)
            XCTAssertNotNil(run.pickWagerFix(event["fix"] as? String ?? ""), name)
        case "wager_word_done":
            XCTAssertNotNil(run.confirmWagerWord(), name)
        default:
            XCTFail("Unknown event in \(name)")
        }
    }

    private static let json = #"""
{"plan":{"explanationLocale":"vi-VN","rules":{"hearts":3,"visiblePairs":4,"heardFirst":4},"reward":{"pieces":1,"wagerPieces":2},"order":["spelling","stress","match"],"match":[{"id":"q1","word":"price","audioUrl":null,"meaning":"giá"},{"id":"q2","word":"nurse","audioUrl":null,"meaning":"y tá"},{"id":"q3","word":"screen","audioUrl":null,"meaning":"màn hình"}],"stress":[{"id":"q4","word":"expensive","audioUrl":null,"meaning":"đắt","partOfSpeech":"adjective","ipa":"/ɪkˈspensɪv/","syllables":["ex","pen","sive"],"stressedIndex":1}],"spelling":[{"id":"q5","word":"salary","audioUrl":null,"meaning":"lương","shown":"salery","wrongIndex":3,"fixes":["i","a","o","u",""],"correctFix":"a"},{"id":"q6","word":"profit","audioUrl":null,"meaning":"lợi nhuận","shown":"proffit","wrongIndex":3,"fixes":["v","b","w","h",""],"correctFix":""}],"wager":{"id":"q7","word":"exercise","audioUrl":null,"context":{"text":"Swimming is good exercise.","start":17,"end":25},"ipa":"/ˈeksərsaɪz/","syllables":["ex","er","cise"],"stressedIndex":0,"shown":"excersise","errors":[{"wrongIndex":2,"fixes":["s","k","q","x",""],"correctFix":""},{"wrongIndex":5,"fixes":["c","k","z","q",""],"correctFix":"c"}]},"notice":{"repeatsWords":false,"isShort":true}},"cases":[{"name":"clears and stops","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":false}],"result":{"outcome":"cleared","heartsLeft":3,"pieces":1}},{"name":"clears after deleting a letter that needed replacing","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":""},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":false}],"result":{"outcome":"cleared","heartsLeft":2,"pieces":1}},{"name":"clears with two mistakes","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":0},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":4,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":7,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":8,"type":"wager","accepted":false}],"result":{"outcome":"cleared","heartsLeft":1,"pieces":1}},{"name":"runs out of hearts in stress","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"i"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":0},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":2}],"result":{"outcome":"out_of_hearts","heartsLeft":0,"pieces":0}},{"name":"runs out of hearts on the board","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q3"}],"result":{"outcome":"out_of_hearts","heartsLeft":0,"pieces":0}},{"name":"wins the wager, fixes in any order","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":9,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":10,"type":"wager_word_done"},{"seq":11,"type":"wager_stress","syllableIndex":0}],"result":{"outcome":"wager_won","heartsLeft":3,"pieces":2}},{"name":"wins after changing a correct letter and putting it back","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":3,"fix":"a"},{"seq":9,"type":"wager_letter","letterIndex":5,"fix":"k"},{"seq":10,"type":"wager_letter","letterIndex":3,"fix":"e"},{"seq":11,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":12,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":13,"type":"wager_word_done"},{"seq":14,"type":"wager_stress","syllableIndex":0}],"result":{"outcome":"wager_won","heartsLeft":3,"pieces":2}},{"name":"wins after deleting a correct letter and putting it back","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":3,"fix":""},{"seq":9,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":10,"type":"wager_letter","letterIndex":3,"fix":"e"},{"seq":11,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":12,"type":"wager_word_done"},{"seq":13,"type":"wager_stress","syllableIndex":0}],"result":{"outcome":"wager_won","heartsLeft":3,"pieces":2}},{"name":"loses the wager on a changed correct letter","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":9,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":10,"type":"wager_letter","letterIndex":3,"fix":"a"},{"seq":11,"type":"wager_word_done"}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"loses the wager on a changed letter of the first syllable","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":9,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":10,"type":"wager_letter","letterIndex":1,"fix":"a"},{"seq":11,"type":"wager_word_done"}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"loses the wager on a deleted correct letter","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":9,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":10,"type":"wager_letter","letterIndex":3,"fix":""},{"seq":11,"type":"wager_word_done"}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"loses the wager on a wrong fix","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":2,"fix":"s"},{"seq":9,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":10,"type":"wager_word_done"}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"loses the wager by stopping early","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":9,"type":"wager_word_done"}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"loses the wager without touching a letter","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_word_done"}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"loses the wager on the stress","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":9,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":10,"type":"wager_word_done"},{"seq":11,"type":"wager_stress","syllableIndex":2}],"result":{"outcome":"wager_lost","heartsLeft":3,"pieces":0}},{"name":"refuses an unfinished attempt","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""}],"result":null},{"name":"refuses a missing wager decision","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"}],"result":null},{"name":"refuses events after the end","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":0},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":0},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":0},{"seq":4,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"}],"result":null},{"name":"refuses questions out of order","events":[{"seq":1,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""}],"result":null},{"name":"refuses another stage","events":[{"seq":1,"type":"stress","questionId":"q4","syllableIndex":1}],"result":null},{"name":"refuses a card already matched","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"}],"result":null},{"name":"refuses a fix on a correct letter","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":0,"fix":"a"}],"result":null},{"name":"refuses a wrong letter without a fix","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3}],"result":null},{"name":"refuses a fix that was not offered","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"u"}],"result":null},{"name":"refuses a syllable that does not exist","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":3}],"result":null},{"name":"refuses a wager letter without a replacement","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":3}],"result":null},{"name":"refuses a replacement that is not a letter","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":3,"fix":"E"}],"result":null},{"name":"refuses the stress before the word is done","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"},{"seq":7,"type":"wager","accepted":true},{"seq":8,"type":"wager_letter","letterIndex":5,"fix":"c"},{"seq":9,"type":"wager_letter","letterIndex":2,"fix":""},{"seq":10,"type":"wager_stress","syllableIndex":0}],"result":null}],"replay":{"plan":{"explanationLocale":"vi-VN","rules":{"hearts":3,"visiblePairs":4,"heardFirst":4},"reward":{"pieces":1,"wagerPieces":0},"order":["spelling","stress","match"],"match":[{"id":"q1","word":"price","audioUrl":null,"meaning":"giá"},{"id":"q2","word":"nurse","audioUrl":null,"meaning":"y tá"},{"id":"q3","word":"screen","audioUrl":null,"meaning":"màn hình"}],"stress":[{"id":"q4","word":"expensive","audioUrl":null,"meaning":"đắt","partOfSpeech":"adjective","ipa":"/ɪkˈspensɪv/","syllables":["ex","pen","sive"],"stressedIndex":1}],"spelling":[{"id":"q5","word":"salary","audioUrl":null,"meaning":"lương","shown":"salery","wrongIndex":3,"fixes":["i","a","o","u",""],"correctFix":"a"},{"id":"q6","word":"profit","audioUrl":null,"meaning":"lợi nhuận","shown":"proffit","wrongIndex":3,"fixes":["v","b","w","h",""],"correctFix":""}],"wager":null,"notice":{"repeatsWords":false,"isShort":true},"startSegment":"stress"},"cases":[{"name":"replay clears from the lost stage","events":[{"seq":1,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":2,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":3,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":4,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"}],"result":{"outcome":"cleared","heartsLeft":3,"pieces":1}},{"name":"replay runs out of hearts again on the board","events":[{"seq":1,"type":"stress","questionId":"q4","syllableIndex":0},{"seq":2,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q2"},{"seq":3,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q1"}],"result":{"outcome":"out_of_hearts","heartsLeft":0,"pieces":0}},{"name":"replay refuses the stages already cleared","events":[{"seq":1,"type":"spelling","questionId":"q5","letterIndex":3,"fix":"a"},{"seq":2,"type":"spelling","questionId":"q6","letterIndex":3,"fix":""},{"seq":3,"type":"stress","questionId":"q4","syllableIndex":1},{"seq":4,"type":"match","wordQuestionId":"q2","meaningQuestionId":"q2"},{"seq":5,"type":"match","wordQuestionId":"q1","meaningQuestionId":"q1"},{"seq":6,"type":"match","wordQuestionId":"q3","meaningQuestionId":"q3"}],"result":null}]}}
"""#
}
