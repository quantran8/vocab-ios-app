import XCTest
@testable import Syll

final class DailyChallengeRunTests: XCTestCase {
    private func sets() throws -> [DailyChallengeSet] { try DailyChallengeLibrary.load().sets }

    private func atWager(_ set: DailyChallengeSet) -> DailyChallengeRun {
        var run = DailyChallengeRun(content: set)
        while run.phase != .wagerOffer { DailyChallengeDriver.step(&run) }
        return run
    }

    func testBundledSetsAreValid() throws {
        let library = try DailyChallengeLibrary.load()
        XCTAssertEqual(library.sets.count, 7)
        XCTAssertEqual(library.validate(), [])
        XCTAssertEqual(library.sets.map(\.wager?.errors.count), [2, 1, 2, 3, 2, 2, 1])
    }

    func testAWonWagerEarnsTwoPieces() throws {
        for set in try sets() {
            var run = atWager(set)
            XCTAssertEqual(run.hearts, 3)
            run.decideWager(plays: true)
            while run.phase != .finished { DailyChallengeDriver.step(&run) }
            XCTAssertEqual(run.outcome, .wagerWon)
            XCTAssertEqual(run.pieces, 2)
            XCTAssertEqual(run.missed, [])
        }
    }

    func testStoppingKeepsOnePiece() throws {
        var run = atWager(try sets()[0])
        run.decideWager(plays: false)
        XCTAssertEqual(run.phase, .finished)
        XCTAssertEqual(run.outcome, .cleared)
        XCTAssertEqual(run.pieces, 1)
    }

    private func wager(_ shown: String, _ errors: [(Int, String)]) -> DailyChallengeSet.Wager {
        DailyChallengeSet.Wager(
            word: "", ipa: "", syllables: [], stressedIndex: 0, shown: shown,
            errors: errors.map { DailyChallengeSet.Fault(wrongIndex: $0.0, fixes: [$0.1], correctFix: $0.1) }
        )
    }

    private func mine(_ shown: String, _ edits: [Int: String]) -> [String] {
        shown.map(String.init).enumerated().map { edits[$0.offset] ?? $0.element }
    }

    func testALostWagerIsLaidOutOnTheWordsPlaces() {
        let wager = wager("priscribtion", [(2, "e"), (7, "p")])
        // Fixed i → e, left the b, and removed the right s by mistake.
        let edits = [2: "e", 3: ""]
        let slots = wager.slots(mine: mine("priscribtion", edits), edited: Set(edits.keys))
        XCTAssertEqual(slots.count, 12, "A letter removed by mistake keeps its place, so the letters after it stay aligned")
        XCTAssertEqual(slots[2].mark, .fixed)
        XCTAssertEqual(slots[3], .init(index: 3, mine: "", right: "s", mark: .missing))
        XCTAssertEqual(slots[7], .init(index: 7, mine: "b", right: "p", mark: .wrong))
        XCTAssertEqual(slots.filter { $0.mark == .plain }.count, 9)
    }

    func testARightlyRemovedLetterLeavesNoPlaceAndAnExtraOneLeftInIsMarked() {
        let wager = wager("proffit", [(3, "")])
        // Either f of the pair may go.
        for removed in [3, 4] {
            let slots = wager.slots(mine: mine("proffit", [removed: ""]), edited: [removed])
            XCTAssertEqual(slots.map(\.mine).joined(), "profit")
            XCTAssertEqual(slots.count, 6)
            XCTAssertTrue(slots.allSatisfy { $0.mark == .plain })
        }
        let kept = wager.slots(mine: mine("proffit", [:]), edited: [])
        XCTAssertEqual(kept.count, 7)
        XCTAssertEqual(kept[3].mark, .extra)
    }

    func testTheWageredWordIsJudgedOnlyWhenTheLearnerSaysItIsRight() throws {
        let set = try sets()[5]
        let wager = try XCTUnwrap(set.wager)
        var run = atWager(set)
        run.decideWager(plays: true)
        XCTAssertTrue(run.canConfirmWagerWord, "From the start: showing it later would be a hint")

        // A right letter opens the keyboard too, and replacing it is not judged yet.
        XCTAssertEqual(run.tapWagerLetter(0), true)
        XCTAssertEqual(run.pickWagerFix("b"), true)
        XCTAssertEqual(run.phase, .wagerSpelling)
        XCTAssertEqual(run.wagerLetters[0], "b")
        // Typing its original puts it back.
        XCTAssertEqual(run.tapWagerLetter(0), true)
        XCTAssertEqual(run.pickWagerFix("p"), true)
        XCTAssertEqual(run.wagerEdits, [:])

        let fault = wager.errors[0]
        var wrongFix = run
        XCTAssertEqual(wrongFix.tapWagerLetter(fault.wrongIndex), true)
        XCTAssertEqual(wrongFix.pickWagerFix(try XCTUnwrap(fault.fixes.first { $0 != fault.correctFix })), true)
        XCTAssertEqual(wrongFix.phase, .wagerSpelling)

        var oneLeft = run
        XCTAssertEqual(oneLeft.tapWagerLetter(fault.wrongIndex), true)
        XCTAssertEqual(oneLeft.pickWagerFix(fault.correctFix), true)

        // Confirmed with a wrong fix, with a letter still wrong, or untouched.
        var lostSpelling = [wrongFix, oneLeft, run]
        for index in lostSpelling.indices { XCTAssertEqual(lostSpelling[index].confirmWagerWord(), false) }
        var syllable = run
        while syllable.phase != .wagerStress { DailyChallengeDriver.step(&syllable) }
        XCTAssertEqual(syllable.answerStress(wager.stressedIndex == 0 ? 1 : 0), false)

        for var lost in lostSpelling + [syllable] {
            XCTAssertEqual(lost.phase, .wagerAnswered(correct: false))
            lost.advance()
            XCTAssertEqual(lost.outcome, .wagerLost)
            XCTAssertEqual(lost.pieces, 0)
            XCTAssertEqual(lost.hearts, 3)
            XCTAssertEqual(lost.missed, [.init(word: "prescription", answer: .stress)])
        }

        // Every letter right, then the stress.
        var won = run
        for error in wager.errors {
            XCTAssertEqual(won.tapWagerLetter(error.wrongIndex), true)
            XCTAssertEqual(won.pickWagerFix(error.correctFix), true)
        }
        XCTAssertEqual(won.confirmWagerWord(), true)
        XCTAssertEqual(won.phase, .wagerSpelled)
    }

    func testAWageredLetterTakesAnyLetterOrRemoveAndNothingElse() throws {
        var run = atWager(try sets()[5])
        run.decideWager(plays: true)
        XCTAssertEqual(run.tapWagerLetter(2), true)
        for bad in ["E", "ab", "1", "é"] { XCTAssertNil(run.pickWagerFix(bad), bad) }
        XCTAssertEqual(run.pickWagerFix("z"), true)
        XCTAssertEqual(run.tapWagerLetter(2), true)
        XCTAssertEqual(run.pickWagerFix(""), true)
    }

    func testUndoTakesTheWageredWordBackOneChangeAtATime() throws {
        let set = try sets()[5]
        let wager = try XCTUnwrap(set.wager)
        var run = atWager(set)
        run.decideWager(plays: true)
        XCTAssertFalse(run.canUndoWagerEdit, "Nothing to take back yet")

        // Remove a letter, then replace another.
        XCTAssertEqual(run.tapWagerLetter(0), true)
        XCTAssertEqual(run.pickWagerFix(""), true)
        XCTAssertEqual(run.tapWagerLetter(3), true)
        XCTAssertEqual(run.pickWagerFix("z"), true)
        XCTAssertEqual(run.wagerLetters[0], "")
        let sent = run.events.count

        // The latest change goes first, then the removed letter comes back in its place.
        XCTAssertEqual(run.undoWagerEdit(), 3)
        XCTAssertEqual(run.wagerLetters[3], wager.letters[3])
        XCTAssertEqual(run.undoWagerEdit(), 0)
        XCTAssertEqual(run.wagerLetters[0], wager.letters[0])
        XCTAssertEqual(run.wagerEdits, [:])
        XCTAssertFalse(run.canUndoWagerEdit)
        XCTAssertNil(run.undoWagerEdit())
        // Each undo is sent like typing the letter back, which the server accepts on a removed letter too.
        XCTAssertEqual(Array(run.events.dropFirst(sent)), [
            .wagerLetter(letterIndex: 3, fix: wager.letters[3]), .wagerLetter(letterIndex: 0, fix: wager.letters[0]),
        ])
    }

    func testUndoBringsBackAnEarlierReplacementAndSkipsNoChange() throws {
        var run = atWager(try sets()[5])
        run.decideWager(plays: true)
        XCTAssertEqual(run.tapWagerLetter(4), true)
        XCTAssertEqual(run.pickWagerFix("k"), true)
        XCTAssertEqual(run.tapWagerLetter(4), true)
        XCTAssertEqual(run.pickWagerFix("x"), true)
        // Typing what is already there changes nothing, so there is nothing to undo for it.
        XCTAssertEqual(run.tapWagerLetter(4), true)
        XCTAssertEqual(run.pickWagerFix("x"), true)
        XCTAssertEqual(run.undoWagerEdit(), 4)
        XCTAssertEqual(run.wagerLetters[4], "k")
    }

    func testTheWordCanBeConfirmedWithALetterPicked() throws {
        var run = atWager(try sets()[5])
        run.decideWager(plays: true)
        XCTAssertEqual(run.tapWagerLetter(1), true)
        XCTAssertTrue(run.canConfirmWagerWord, "The keyboard stays on screen, so nothing has to be closed first")
        XCTAssertEqual(run.confirmWagerWord(), false)
        XCTAssertNil(run.wagerPick)
        XCTAssertFalse(run.canUndoWagerEdit, "Judged: nothing left to undo")
    }

    func testARunSavedBeforeUndoStillLoads() throws {
        var run = atWager(try sets()[5])
        run.decideWager(plays: true)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as? [String: Any])
        object.removeValue(forKey: "wagerHistory")
        var loaded = try JSONDecoder().decode(DailyChallengeRun.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertFalse(loaded.canUndoWagerEdit)
        XCTAssertEqual(loaded.tapWagerLetter(0), true)
        XCTAssertEqual(loaded.pickWagerFix("b"), true)
        XCTAssertEqual(loaded.undoWagerEdit(), 0)
    }

    func testEveryStressQuestionButTheWagersIsHeardFirst() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        var heard: [Bool] = []
        while run.phase != .wagerOffer {
            if run.phase == .question, case .stress = run.question { heard.append(run.isHeardFirst) }
            DailyChallengeDriver.step(&run)
        }
        XCTAssertEqual(heard, [true, true, true, true])
        run.decideWager(plays: true)
        while run.phase != .wagerStress { DailyChallengeDriver.step(&run) }
        XCTAssertFalse(run.isHeardFirst)
    }

    /// Six pairs on a four-pair board: a new pair comes on one tile at a time, so the tiles that just appeared never
    /// pair with each other.
    func testTheMatchBoardBringsNewPairsInOneTileAtATime() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        run.beginSegment()
        XCTAssertEqual(run.content.pairs.count, 6)
        XCTAssertEqual(Set(run.wordSlots.compactMap { $0 }), [0, 1, 2, 3])
        XCTAssertEqual(Set(run.meaningSlots.compactMap { $0 }), [0, 1, 2, 3])

        func matchFirst() throws -> (words: [Int], meanings: [Int]) {
            let slots = try XCTUnwrap(run.matchableSlots)
            let before = (Set(run.wordSlots.compactMap { $0 }), Set(run.meaningSlots.compactMap { $0 }))
            XCTAssertEqual(run.match(wordSlot: slots.word, meaningSlot: slots.meaning), true)
            return (run.wordSlots.compactMap { $0 }.filter { !before.0.contains($0) },
                    run.meaningSlots.compactMap { $0 }.filter { !before.1.contains($0) })
        }

        let first = try matchFirst()
        XCTAssertEqual(first.words, [4])
        XCTAssertEqual(first.meanings, [5], "the new word and the new meaning are not a pair")
        let second = try matchFirst()
        XCTAssertEqual(second.words, [5])
        XCTAssertEqual(second.meanings, [4])
        for _ in 0..<4 { _ = try matchFirst() }
        XCTAssertTrue(run.wordSlots.allSatisfy { $0 == nil })
        XCTAssertTrue(run.meaningSlots.allSatisfy { $0 == nil })
        XCTAssertEqual(run.phase, .answered(correct: true))
        XCTAssertEqual(run.hearts, 3)
    }

    func testAWordWhoseMeaningIsNotOnTheBoardYetIsAWrongPair() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        run.beginSegment()
        let slots = try XCTUnwrap(run.matchableSlots)
        _ = run.match(wordSlot: slots.word, meaningSlot: slots.meaning)
        let lone = try XCTUnwrap(run.wordSlots.firstIndex(of: 4))
        XCTAssertNil(run.meaningSlots.firstIndex(of: 4))
        XCTAssertEqual(run.match(wordSlot: lone, meaningSlot: try XCTUnwrap(run.meaningSlots.firstIndex(of: 5))), false)
        XCTAssertEqual(run.hearts, 2)
    }

    func testThreeWrongPairsEndTheRunWithoutAPiece() throws {
        var run = DailyChallengeRun(content: try sets()[0])
        run.beginSegment()
        for heartsLeft in [2, 1, 0] {
            XCTAssertEqual(run.match(wordSlot: 0, meaningSlot: try XCTUnwrap(run.meaningSlots.firstIndex { $0 != run.wordSlots[0] })), false)
            XCTAssertEqual(run.hearts, heartsLeft)
        }
        XCTAssertEqual(run.phase, .answered(correct: false))
        run.advance()
        XCTAssertEqual(run.outcome, .outOfHearts)
        XCTAssertEqual(run.pieces, 0)
        XCTAssertEqual(run.missed, [.init(word: "nurse", answer: .meaning)])
    }

    func testNoWagerOnAReplayOrWithOnePlaceLeft() throws {
        let set = try sets()[0]
        for var run in [
            DailyChallengeRun(content: set.reordered(), reward: .init(pieces: 1, wagerPieces: 0), isReplay: true),
            DailyChallengeRun(content: set, reward: .init(pieces: 1, wagerPieces: 0)),
        ] {
            while run.phase != .finished { DailyChallengeDriver.step(&run) }
            XCTAssertEqual(run.outcome, .cleared)
            XCTAssertEqual(run.pieces, 1)
        }
        var practice = DailyChallengeRun(content: set, reward: .init(pieces: 0, wagerPieces: 0))
        while practice.phase != .finished { DailyChallengeDriver.step(&practice) }
        XCTAssertEqual(practice.pieces, 0)
    }

    /// A replay starts at the round the hearts ran out in; the rounds before it count as cleared.
    func testAReplayStartsAtTheRoundTheHeartsRanOutIn() throws {
        let set = try sets()[0]
        var first = DailyChallengeRun(content: set)
        while first.segment == .match { DailyChallengeDriver.step(&first) }
        first.beginSegment()
        while first.phase != .finished {
            guard case .stress(let item)? = first.question, first.phase == .question else { first.advance(); continue }
            _ = first.answerStress((item.stressedIndex + 1) % item.syllables.count)
        }
        XCTAssertEqual(first.outcome, .outOfHearts)
        XCTAssertEqual(first.lostSegment, .stress)

        let start = try XCTUnwrap(set.order.firstIndex(of: .stress))
        var replay = DailyChallengeRun(
            content: set.reordered(), reward: .init(pieces: 1, wagerPieces: 0), isReplay: true, startSegment: start
        )
        XCTAssertEqual(replay.segment, .stress)
        XCTAssertEqual(replay.phase, .intro)
        XCTAssertEqual(replay.hearts, 3)
        let matched = Double(set.questionCount(in: .match))
        let total = Double(set.order.reduce(0) { $0 + set.questionCount(in: $1) })
        XCTAssertEqual(replay.progress, matched / total, accuracy: 0.0001)
        while replay.phase != .finished { DailyChallengeDriver.step(&replay) }
        XCTAssertEqual(replay.outcome, .cleared)
        XCTAssertEqual(replay.pieces, 1)
        XCTAssertFalse(replay.events.contains { if case .match = $0 { true } else { false } })
    }

    func testAReplayAsksTheSameQuestionsInAnotherOrder() throws {
        for set in try sets() {
            let again = set.reordered()
            XCTAssertEqual(Set(again.pairs.map(\.word)), Set(set.pairs.map(\.word)))
            XCTAssertEqual(again.stress, set.stress.reversed())
            XCTAssertNotEqual(again.spelling, set.spelling)
            XCTAssertNil(again.wager)
            XCTAssertEqual(DailyChallengeLibrary(sets: [again]).validate(), [])
        }
    }

    func testAMissedWordShowsTheAnswerToItsOwnQuestion() throws {
        let set = try sets()[0]
        let both = DailyChallengeSet(
            id: 1, order: set.order, pairs: [.init(word: "fever", meaning: "sốt")] + set.pairs.dropFirst(),
            stress: set.stress, spelling: set.spelling, wager: nil
        )
        XCTAssertEqual(both.answer(for: .init(word: "fever", answer: .stress)), "FE · ver")
        XCTAssertEqual(both.answer(for: .init(word: "fever", answer: .meaning)), "sốt")
    }

    func testTheServersRecordingIsFoundForAnyQuestionOfTheWord() throws {
        let json = #"{"id":"q4","word":"expensive","audioUrl":"https://cdn.example.com/expensive.mp3","ipa":"/ɪkˈspensɪv/","syllables":["ex","pen","sive"],"stressedIndex":1}"#
        let item = try JSONDecoder().decode(DailyChallengeSet.StressItem.self, from: Data(json.utf8))
        let set = DailyChallengeSet(id: 1, order: [.stress], pairs: [], stress: [item], spelling: [], wager: nil)
        XCTAssertEqual(set.audioURL(for: "expensive")?.lastPathComponent, "expensive.mp3")
        XCTAssertNil(set.audioURL(for: "salary"))
        XCTAssertEqual(set.audioURLs.count, 1)
        // The Lab's sets have none: the device speaks.
        XCTAssertTrue(try DailyChallengeLibrary.load().sets.allSatisfy(\.audioURLs.isEmpty))
    }

    func testAStressQuestionNamesItsMeaningAndTheWagerOnlyHintsAtIt() throws {
        let stress = #"{"id":"q4","word":"record","audioUrl":null,"meaning":"thu âm","partOfSpeech":"verb","ipa":"/rɪˈkɔːrd/","syllables":["rec","ord"],"stressedIndex":1}"#
        let item = try JSONDecoder().decode(DailyChallengeSet.StressItem.self, from: Data(stress.utf8))
        XCTAssertEqual([item.meaning, item.partOfSpeech], ["thu âm", "verb"])

        let wager = #"{"id":"q7","word":"prescription","audioUrl":null,"ipa":"/prɪˈskrɪpʃn/","syllables":["pre","scrip","tion"],"stressedIndex":1,"shown":"prescribtion","errors":[{"wrongIndex":7,"fixes":["p","d","t"],"correctFix":"p"}],"context":{"text":"The doctor gave me a prescription.","start":21,"end":33}}"#
        let decoded = try JSONDecoder().decode(DailyChallengeSet.Wager.self, from: Data(wager.utf8))
        // The stress step marks the word in the sentence (UTF-16 offsets).
        let context = try XCTUnwrap(decoded.context)
        let range = try XCTUnwrap(context.locator.nsRange(in: context.text))
        XCTAssertEqual((context.text as NSString).substring(with: range), "prescription")
        XCTAssertNil(decoded.stress.meaning)
        // Older plans and the Lab's sets have neither.
        XCTAssertTrue(try sets().allSatisfy { $0.stress.allSatisfy { $0.meaning == nil } && $0.wager?.context == nil })
    }

    func testEitherLetterOfAnExtraDoubleIsAccepted() throws {
        let item = try XCTUnwrap(try sets().flatMap(\.spelling).first { $0.shown == "proffit" })
        XCTAssertEqual(item.acceptedIndices, [3, 4])
        let swapped = try XCTUnwrap(try sets().flatMap(\.spelling).first { $0.shown == "affort" })
        XCTAssertEqual(swapped.acceptedIndices, [5])
    }

    func testAFixThatAddsALetterIsInvalid() throws {
        let set = try sets()[0]
        let missingLetter = DailyChallengeSet.SpellingItem(
            word: "afford", meaning: "đủ tiền mua", shown: "aford", wrongIndex: 1, fixes: ["v", "b", "d", "ff", ""], correctFix: "ff"
        )
        let invalid = DailyChallengeSet(
            id: set.id, order: set.order, pairs: set.pairs, stress: set.stress,
            spelling: [missingLetter] + set.spelling.dropFirst(), wager: set.wager
        )
        XCTAssertEqual(DailyChallengeLibrary(sets: [invalid]).validate().count, 1)
    }
}

final class PuzzleTests: XCTestCase {
    func testTheBundledSetIsValid() throws {
        let set = try PuzzleSet.load()
        XCTAssertEqual(set.validate(), [])
        XCTAssertEqual(set.pieceCount, 114)
        XCTAssertEqual(set.pictures.map(\.pieces), [5, 5, 5, 8, 8, 8, 10, 10, 10, 15, 15, 15])
    }

    func testPiecesCoverThePictureOnceAndEachHasItsOwnShape() {
        for count in PuzzleCut.counts {
            let cut = PuzzleCut.cut(into: count)
            XCTAssertEqual(cut.pieces.map(\.id), Array(0..<count))
            for x in stride(from: CGFloat(3.3), to: PuzzleCut.side, by: 7.1) {
                for y in stride(from: CGFloat(3.7), to: PuzzleCut.side, by: 7.3) {
                    let owners = cut.pieces.filter { $0.path.contains(CGPoint(x: x, y: y)) }
                    XCTAssertEqual(owners.count, 1, "\(count) pieces at \(x), \(y)")
                }
            }
            for a in cut.pieces {
                for b in cut.pieces where b.id > a.id {
                    XCTAssertGreaterThan(difference(a, b), 60, "\(count) pieces: \(a.id) and \(b.id) look alike")
                }
                XCTAssertEqual(cut.place(nearest: a.center, placed: []), a.id)
                XCTAssertNotEqual(cut.place(nearest: a.center, placed: [a.id]), a.id)
            }
        }
    }

    /// Area that only one of the two covers, laid over each other by their cells.
    private func difference(_ a: PuzzleCut.Piece, _ b: PuzzleCut.Piece) -> CGFloat {
        let step: CGFloat = 4
        var count = 0
        for dx in stride(from: CGFloat(-80), through: 80, by: step) {
            for dy in stride(from: CGFloat(-80), through: 80, by: step) {
                let inA = a.path.contains(CGPoint(x: a.center.x + dx, y: a.center.y + dy))
                if inA != b.path.contains(CGPoint(x: b.center.x + dx, y: b.center.y + dy)) { count += 1 }
            }
        }
        return CGFloat(count) * step * step
    }

    func testOnlyTrayPiecesFitAndTheSubjectComesLast() throws {
        let set = try PuzzleSet.load()
        var progress = PuzzleProgress(set: set)
        XCTAssertEqual(progress.tray, [3, 2, 4])
        XCTAssertNil(progress.place(3, at: 3, in: set), "Nothing earned yet")

        progress.earn(2, in: set)
        XCTAssertNil(progress.place(1, at: 1, in: set), "Not in the tray")
        XCTAssertEqual(progress.place(2, at: 3, in: set), false)
        XCTAssertEqual(progress.waiting, 2)
        XCTAssertEqual(progress.place(2, at: 2, in: set), true)
        // The new piece lies where the placed one was; the others stay.
        XCTAssertEqual(progress.tray, [3, 0, 4])
        XCTAssertEqual(progress.place(4, at: 4, in: set), true)
        XCTAssertEqual(progress.tray, [3, 0, 1])
        XCTAssertEqual(progress.waiting, 0)
    }

    func testTwoPiecesCanFinishOnePictureAndBeginTheNext() throws {
        let set = try PuzzleSet.load()
        var progress = PuzzleProgress(set: set)
        progress.skipAhead(wholeSet: false, in: set)
        progress.earn(1, in: set)
        XCTAssertEqual(progress.waiting, 2)
        XCTAssertEqual(progress.place(1, at: 1, in: set), true)
        XCTAssertEqual(progress.completedCount(of: set), 1)
        XCTAssertEqual(progress.current(in: set), 1)
        XCTAssertEqual(progress.place(3, at: 3, in: set), true)
        XCTAssertEqual(progress.placed(in: 1), [3])
    }

    func testNoMorePiecesThanPlaces() throws {
        let set = try PuzzleSet.load()
        var progress = PuzzleProgress(set: set)
        progress.skipAhead(wholeSet: true, in: set)
        XCTAssertEqual(progress.remaining(in: set), 0)
        progress.earn(2, in: set)
        XCTAssertEqual(progress.waiting, 1)
        let last = try XCTUnwrap(progress.tray.first)
        XCTAssertEqual(progress.place(last, at: last, in: set), true)
        XCTAssertNil(progress.current(in: set))
        XCTAssertEqual(progress.tray, [])
    }
}

extension DailyChallengeRun {
    /// The slots of the first pair, top down, whose two tiles are both on the board.
    var matchableSlots: (word: Int, meaning: Int)? {
        for (word, pair) in wordSlots.enumerated() {
            if let pair, let meaning = meaningSlots.firstIndex(of: pair) { return (word, meaning) }
        }
        return nil
    }
}

/// Plays the right answer for whatever is on screen.
enum DailyChallengeDriver {
    static func step(_ run: inout DailyChallengeRun) {
        switch run.phase {
        case .intro: run.beginSegment()
        case .question, .wagerStress:
            switch run.question {
            case .stress(let item): _ = run.answerStress(item.stressedIndex)
            case .spelling(let item): _ = run.foundLetter ? run.pickFix(item.correctFix) : run.tapLetter(item.wrongIndex)
            case nil:
                guard let pair = run.matchableSlots else { return }
                _ = run.match(wordSlot: pair.word, meaningSlot: pair.meaning)
            }
        case .wagerSpelling:
            guard let errors = run.content.wager?.errors else { return }
            if let pick = run.wagerPick, let error = errors.first(where: { $0.wrongIndex == pick }) {
                _ = run.pickWagerFix(error.correctFix)
            } else if let next = errors.first(where: { run.wagerEdits[$0.wrongIndex] == nil }) {
                _ = run.tapWagerLetter(next.wrongIndex)
            } else {
                _ = run.confirmWagerWord()
            }
        case .answered, .wagerSpelled, .wagerAnswered: run.advance()
        case .wagerOffer, .finished: break
        }
    }
}

@MainActor
final class DailyChallengeStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() async throws {
        suiteName = "DailyChallengeStoreTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeStore() throws -> DailyChallengeStore {
        let source = LabPuzzleSource(sets: try DailyChallengeLibrary.load().sets, puzzle: try PuzzleSet.load(), defaults: defaults)
        return DailyChallengeStore(
            source: source, haptics: NoOpFeedback(), sounds: SilentSoundEffects(), speech: SilentSpeech(), defaults: defaults
        )
    }

    /// Lets the store's background work (the commit, a placement) run.
    private func settle() async {
        for _ in 0..<20 { await Task.yield() }
    }

    /// Right answers to the end of the run; the wager is turned down.
    private func clear(_ store: DailyChallengeStore) async {
        for _ in 0..<200 where store.screen == .playing {
            guard let run = store.run else { break }
            switch run.phase {
            case .intro: store.skipIntro()
            case .question, .wagerStress:
                switch run.question {
                case .stress(let item): store.answerStress(item.stressedIndex)
                case .spelling(let item): run.foundLetter ? store.pickFix(item.correctFix) : store.tapLetter(item.wrongIndex)
                case nil:
                    let pair = run.matchableSlots
                    store.match(wordSlot: pair?.word ?? 0, meaningSlot: pair?.meaning ?? 0)
                }
            case .answered, .wagerSpelled, .wagerAnswered: store.advance()
            case .wagerOffer: store.decideWager(plays: false)
            case .wagerSpelling, .finished: break
            }
        }
        await settle()
    }

    /// Three wrong pairs: a set that opens on matching.
    private func runOutOfHearts(_ store: DailyChallengeStore) async throws {
        store.skipIntro()
        for _ in 0..<3 {
            let run = try XCTUnwrap(store.run)
            store.match(wordSlot: 0, meaningSlot: try XCTUnwrap(run.meaningSlots.firstIndex { $0 != run.wordSlots[0] }))
        }
        store.advance()
        await settle()
    }

    func testAClearedTurnIsSavedThenPlacedThenTheLabPlaysOn() async throws {
        let store = try makeStore()
        await store.open()
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(store.upcoming?.id, 1, "The main screen fetches the ready turn")
        await store.play()
        await clear(store)
        XCTAssertEqual(store.screen, .placing)
        XCTAssertEqual(store.status, .placePiece)
        XCTAssertEqual(store.tray, [3, 2, 4])

        XCTAssertFalse(store.place(3, at: 2))
        XCTAssertEqual(store.hint, .wrongPlace)
        XCTAssertTrue(store.place(3, at: 3))
        XCTAssertNil(store.hint)
        await settle()
        // The next piece lies where the placed one was.
        XCTAssertEqual(store.tray, [0, 2, 4])
        store.continueAfterPlacing()
        XCTAssertEqual(store.screen, .results)
        XCTAssertEqual(store.status, .ready)

        await store.playNext()
        XCTAssertEqual(store.screen, .playing)
        XCTAssertEqual(store.run?.content.id, 2)
    }

    func testTheRightPlaceLightsUpAfterThreeMissesWithAPiece() async throws {
        let store = try makeStore()
        await store.open()
        await store.play()
        await clear(store)
        for _ in 0..<2 { store.place(2, at: 0) }
        store.place(3, at: 0)
        XCTAssertNil(store.shownPlace)
        store.place(2, at: 0)
        XCTAssertEqual(store.shownPlace, 2)
        XCTAssertEqual(store.hint, .shownPlace)
        XCTAssertEqual(store.snapshot?.waitingPieces, 1)
    }

    func testOneReplayForAnAdAfterRunningOutOfHearts() async throws {
        let store = try makeStore()
        await store.open()
        await store.play()
        try await runOutOfHearts(store)
        // Offered at once, over the last answer.
        XCTAssertEqual(store.screen, .playing)
        XCTAssertTrue(store.offersReplay)
        XCTAssertNotNil(store.frozenRun)
        XCTAssertEqual(store.status, .replay(needsAd: true))
        XCTAssertEqual(store.replaySegment, .match)

        await store.askForReplay()
        XCTAssertTrue(store.isShowingAd)
        await store.closeAd()
        XCTAssertEqual(store.run?.isReplay, true)
        XCTAssertEqual(store.run?.hearts, 3)
        XCTAssertNil(store.run?.content.wager)
        XCTAssertFalse(store.offersReplay)
        XCTAssertNil(store.frozenRun)
        await clear(store)
        XCTAssertEqual(store.snapshot?.waitingPieces, 1)
        XCTAssertEqual(store.entries.map(\.outcome), [.outOfHearts, .cleared])
        XCTAssertEqual(store.entries.map(\.isReplay), [false, true])
        store.place(3, at: 3)
        await settle()
        XCTAssertEqual(store.status, .ready)
    }

    /// "Later" leads to the results, which keep the same offer; the replay starts at the round the hearts ran out in.
    func testLaterKeepsTheOfferAndTheReplayStartsAtTheLostRound() async throws {
        let store = try makeStore()
        await store.open()
        await store.play()
        store.skipIntro()
        while store.run?.segment == .match {
            guard let run = store.run else { break }
            switch run.phase {
            case .intro: store.skipIntro()
            case .answered: store.advance()
            default:
                let pair = try XCTUnwrap(run.matchableSlots)
                store.match(wordSlot: pair.word, meaningSlot: pair.meaning)
            }
        }
        for _ in 0..<20 where store.run != nil {
            let run = try XCTUnwrap(store.run)
            switch run.phase {
            case .intro: store.skipIntro()
            case .answered: store.advance()
            case .question:
                guard case .stress(let item)? = run.question else { return XCTFail("Expected a stress question") }
                store.answerStress((item.stressedIndex + 1) % item.syllables.count)
            default: break
            }
        }
        await settle()
        XCTAssertTrue(store.offersReplay)
        XCTAssertEqual(store.replaySegment, .stress)

        store.declineReplay()
        XCTAssertFalse(store.offersReplay)
        XCTAssertEqual(store.screen, .results)
        XCTAssertEqual(store.status, .replay(needsAd: true))

        await store.askForReplay()
        await store.closeAd()
        XCTAssertEqual(store.run?.segment, .stress)
        XCTAssertEqual(store.run?.hearts, 3)
    }

    func testPremiumReplaysWithoutAnAdAndTheNextTurnEndsTheOffer() async throws {
        let store = try makeStore()
        await store.open()
        await store.play()
        try await runOutOfHearts(store)
        await store.skipReplay()
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(store.upcoming?.id, 2)

        await store.startOver()
        store.isPremium = true
        await settle()
        await store.play()
        try await runOutOfHearts(store)
        XCTAssertEqual(store.status, .replay(needsAd: false))
        await store.askForReplay()
        XCTAssertFalse(store.isShowingAd)
        XCTAssertEqual(store.run?.isReplay, true)
    }

    func testARunAndAnUnplacedPieceSurviveARelaunch() async throws {
        let store = try makeStore()
        await store.open()
        await store.play()
        store.skipIntro()
        let run = try XCTUnwrap(store.run)
        store.match(wordSlot: 0, meaningSlot: try XCTUnwrap(run.meaningSlots.firstIndex(of: run.wordSlots[0])))
        store.leave()

        let relaunched = try makeStore()
        await relaunched.open()
        XCTAssertEqual(relaunched.status, .inProgress)
        await relaunched.play()
        XCTAssertEqual(relaunched.run?.matchedCount, 1)
        await clear(relaunched)
        relaunched.goHome()

        let again = try makeStore()
        await again.open()
        XCTAssertEqual(again.status, .placePiece)
        again.startPlacing()
        XCTAssertTrue(again.place(3, at: 3))
        again.continueAfterPlacing()
        XCTAssertEqual(again.screen, .home, "No results to go back to")
    }

    func testTheLastPieceCompletesTheSetAndLaterTurnsEarnNothing() async throws {
        let store = try makeStore()
        await store.open()
        await store.skipAhead(wholeSet: true)
        store.startPlacing()
        let last = try XCTUnwrap(store.tray.compactMap { $0 }.first)
        XCTAssertTrue(store.place(last, at: last))
        XCTAssertEqual(store.completedPicture, 11)
        store.continueAfterPlacing()
        XCTAssertEqual(store.screen, .setComplete)
        XCTAssertTrue(store.isSetComplete)
        store.showResults()
        await settle()
        XCTAssertEqual(store.screen, .home)

        XCTAssertFalse(store.upcomingHasWager)
        await store.play()
        await clear(store)
        XCTAssertEqual(store.screen, .results)
        XCTAssertEqual(store.finishedRun?.pieces, 0)
        // On to a set that opens on matching, so three wrong pairs end it.
        while store.upcoming?.order.first != .match {
            await store.playNext()
            await clear(store)
        }
        await store.playNext()
        try await runOutOfHearts(store)
        XCTAssertEqual(store.status, .ready, "Nothing to win, so no second try")
    }

    func testTheCommitBodyCarriesEveryAnswer() async throws {
        let store = try makeStore()
        await store.open()
        await store.play()
        await clear(store)
        let run = try XCTUnwrap(store.finishedRun)
        // 6 pairs, 4 stress, 3 spelling, and the wager turned down.
        XCTAssertEqual(run.events.count, 6 + 4 + 3 + 1)
        XCTAssertEqual(run.events.last, .wager(accepted: false))
    }
}
