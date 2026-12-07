import Foundation

/// The rules of one run as a pure value (docs/daily-challenge.md §1). Saved after every answer, so a run can be
/// picked up at the same question.
struct DailyChallengeRun: Codable, Equatable {
    /// Read from the server's plan; the Lab uses the defaults.
    struct Rules: Codable, Equatable {
        var hearts = 3
        var visiblePairs = 4
        /// Stress questions heard before answering, from the first.
        var heardFirst = 4
    }

    /// Pieces for clearing the turn and for winning the wager; both 0 once there is nothing left to win.
    struct Reward: Codable, Equatable {
        var pieces = 1
        var wagerPieces = 2
    }

    /// Where the meanings of the first four pairs sit, so no meaning starts beside its word.
    private static let meaningLayouts = [[2, 0, 3, 1], [1, 3, 0, 2], [3, 2, 1, 0], [1, 2, 3, 0]]

    enum Phase: Codable, Equatable {
        case intro
        case question
        /// The question is settled (for matching: the whole board). Waits for `advance`.
        case answered(correct: Bool)
        case wagerOffer
        case wagerSpelling
        /// Every letter is right; the word becomes syllables. Waits for `advance`.
        case wagerSpelled
        case wagerStress
        case wagerAnswered(correct: Bool)
        case finished
    }

    /// One change to the wagered word: the letter's place and its edit before it (nil: the letter as shown).
    struct WagerChange: Codable, Equatable {
        let index: Int
        let previous: String?
    }

    enum Outcome: String, Codable {
        case outOfHearts, cleared, wagerWon, wagerLost
    }

    enum Question: Equatable {
        case stress(DailyChallengeSet.StressItem)
        case spelling(DailyChallengeSet.SpellingItem)
    }

    let content: DailyChallengeSet
    /// The second try after running out of hearts: one piece at most, no wager.
    let isReplay: Bool
    /// The round a replay starts at: the one the hearts ran out in. Rounds before it stay cleared. Nil (older saves) is 0.
    let startSegment: Int?
    let rules: Rules
    let reward: Reward
    private(set) var phase: Phase = .intro
    private(set) var segmentIndex = 0
    private(set) var questionIndex = 0
    private(set) var hearts: Int
    private(set) var missed: [DailyChallengeSet.Missed] = []
    private(set) var outcome: Outcome?
    /// Letters of the wagered word the learner has replaced, by index; "" removes the letter. Judged only when the learner says
    /// the word is right.
    private(set) var wagerEdits: [Int: String] = [:]
    /// The letter whose replacement is being picked.
    private(set) var wagerPick: Int?
    /// The wagered word's changes, oldest first, for "Undo": each one's place and what it showed before. Nil in older saves.
    private(set) var wagerHistory: [WagerChange]?
    /// The wrong letter has been found; the fix is still to be picked.
    private(set) var foundLetter = false
    /// The letter found, for the server: with a doubled letter either one counts.
    private var foundIndex: Int?
    /// Every answer, for the server to grade.
    private(set) var events: [PuzzleEvent] = []
    /// Pair index per board slot; nil once no pair is left for it. After the first board a new pair comes on one
    /// tile at a time (`refill(wordSlot:meaningSlot:)`), so the two columns may differ by one pair each.
    private(set) var wordSlots: [Int?]
    private(set) var meaningSlots: [Int?]
    private(set) var matchedCount = 0

    init(
        content: DailyChallengeSet, rules: Rules = Rules(), reward: Reward = Reward(), isReplay: Bool = false,
        startSegment: Int = 0
    ) {
        self.content = content
        self.rules = rules
        self.reward = reward
        self.isReplay = isReplay
        let start = min(max(0, startSegment), max(0, content.order.count - 1))
        self.startSegment = start
        segmentIndex = start
        hearts = rules.hearts
        let visible = min(rules.visiblePairs, content.pairs.count)
        wordSlots = Array(0..<visible)
        let layouts = Self.meaningLayouts.filter { $0.count == visible }
        meaningSlots = layouts.isEmpty ? Array(0..<visible).reversed() : layouts[abs(content.id) % layouts.count]
    }

    var segment: DailyChallengeSet.Segment { content.order[segmentIndex] }
    var isOutOfHearts: Bool { hearts == 0 }
    /// The round the hearts ran out in, where a replay would start.
    var lostSegment: DailyChallengeSet.Segment? { outcome == .outOfHearts ? segment : nil }
    private var offersWager: Bool { !isReplay && reward.wagerPieces > 0 && content.wager != nil }
    /// Something to win: false once the set is complete.
    var earnsPieces: Bool { reward.pieces > 0 }

    /// Picture pieces earned.
    var pieces: Int {
        switch outcome {
        case .cleared: reward.pieces
        case .wagerWon: reward.wagerPieces
        case .outOfHearts, .wagerLost, nil: 0
        }
    }

    /// The stress or spelling question on screen; nil while matching and between questions.
    var question: Question? {
        switch phase {
        case .question, .answered:
            switch segment {
            case .match: nil
            case .stress: .stress(content.stress[questionIndex])
            case .spelling: .spelling(content.spelling[questionIndex])
            }
        case .wagerStress:
            content.wager.map { .stress($0.stress) }
        case .intro, .wagerOffer, .wagerSpelling, .wagerSpelled, .wagerAnswered, .finished:
            nil
        }
    }

    /// Any part of the wagered word is on screen.
    var isWager: Bool {
        switch phase {
        case .wagerSpelling, .wagerSpelled, .wagerStress, .wagerAnswered: true
        case .intro, .question, .answered, .wagerOffer, .finished: false
        }
    }

    /// A stress question whose prompt is the word's sound: every one but the wager's, which shows the word.
    var isHeardFirst: Bool {
        question != nil && !isWager && segment == .stress && questionIndex < rules.heardFirst
    }

    /// The wagered word as the learner has it now.
    var wagerLetters: [String] {
        guard let wager = content.wager else { return [] }
        return wager.letters.indices.map { wagerEdits[$0] ?? wager.letters[$0] }
    }

    /// The wagered word's result, place by place: what was fixed, what is still wrong, what was removed by mistake.
    var wagerSlots: [DailyChallengeSet.Wager.Slot] {
        content.wager?.slots(mine: wagerLetters, edited: Set(wagerEdits.keys)) ?? []
    }

    /// The wager was lost on its spelling step: the word wasn't right when the learner said it was.
    var lostWagerSpelling: Bool {
        guard phase == .wagerAnswered(correct: false), case .wagerWordDone? = events.last else { return false }
        return true
    }

    /// Share of the three segments already behind.
    var progress: Double {
        let total = content.order.reduce(0) { $0 + content.questionCount(in: $1) }
        var done = content.order.prefix(segmentIndex).reduce(0) { $0 + content.questionCount(in: $1) }
        switch phase {
        case .intro: break
        case .question: done += segment == .match ? matchedCount : questionIndex
        case .answered: done += segment == .match ? matchedCount : questionIndex + 1
        case .wagerOffer, .wagerSpelling, .wagerSpelled, .wagerStress, .wagerAnswered, .finished: return 1
        }
        return Double(done) / Double(total)
    }

    // MARK: Playing

    mutating func beginSegment() {
        guard phase == .intro else { return }
        phase = .question
    }

    /// Nil when the tiles aren't on the board.
    mutating func match(wordSlot: Int, meaningSlot: Int) -> Bool? {
        guard phase == .question, segment == .match,
              wordSlots.indices.contains(wordSlot), meaningSlots.indices.contains(meaningSlot),
              let word = wordSlots[wordSlot], let meaning = meaningSlots[meaningSlot]
        else { return nil }
        events.append(.match(wordQuestionID: questionID(content.pairs[word].id, "m", word),
                             meaningQuestionID: questionID(content.pairs[meaning].id, "m", meaning)))
        guard word == meaning else {
            miss(content.pairs[word].word, .meaning)
            if isOutOfHearts { phase = .answered(correct: false) }
            return false
        }
        wordSlots[wordSlot] = nil
        meaningSlots[meaningSlot] = nil
        matchedCount += 1
        refill(wordSlot: wordSlot, meaningSlot: meaningSlot)
        if matchedCount == content.pairs.count { phase = .answered(correct: true) }
        return true
    }

    /// Fills the two slots a match freed so that the tiles that appear never pair with each other (the same rule as
    /// Match Madness `staggered`, backend FRONTEND_FLOW §12.3): first the missing tile of a pair that has only one on
    /// the board, then one tile of a different new pair per column. A board left empty takes the next pair whole.
    /// The next pair is derived from the board, not stored, so a run saved before this rule still loads.
    private mutating func refill(wordSlot: Int, meaningSlot: Int) {
        let words = Set(wordSlots.compactMap { $0 })
        let meanings = Set(meaningSlots.compactMap { $0 })
        let pairCount = content.pairs.count
        var next = matchedCount + words.union(meanings).count
        func take() -> Int? {
            guard next < pairCount else { return nil }
            defer { next += 1 }
            return next
        }

        if let wordOnly = words.subtracting(meanings).min() { meaningSlots[meaningSlot] = wordOnly }
        if let meaningOnly = meanings.subtracting(words).min() { wordSlots[wordSlot] = meaningOnly }
        if wordSlots.allSatisfy({ $0 == nil }) {
            let pair = take()
            wordSlots[wordSlot] = pair
            meaningSlots[meaningSlot] = pair
            return
        }
        if wordSlots[wordSlot] == nil { wordSlots[wordSlot] = take() }
        if meaningSlots[meaningSlot] == nil { meaningSlots[meaningSlot] = take() }
    }

    mutating func answerStress(_ index: Int) -> Bool? {
        guard isAsking, case .stress(let item)? = question, item.syllables.indices.contains(index) else { return nil }
        let correct = index == item.stressedIndex
        guard phase == .wagerStress else {
            events.append(.stress(questionID: questionID(item.id, "s", questionIndex), syllableIndex: index))
            return settle(correct, word: item.word, answer: .stress)
        }
        events.append(.wagerStress(syllableIndex: index))
        return endWager(correct)
    }

    /// A wrong letter settles the question; the right one leads to the fixes.
    mutating func tapLetter(_ index: Int) -> Bool? {
        guard isAsking, !foundLetter, case .spelling(let item)? = question, item.letters.indices.contains(index) else { return nil }
        guard item.acceptedIndices.contains(index) else {
            events.append(.spelling(questionID: questionID(item.id, "w", questionIndex), letterIndex: index, fix: nil))
            return settle(false, word: item.word, answer: .meaning)
        }
        foundLetter = true
        foundIndex = index
        return true
    }

    mutating func pickFix(_ fix: String) -> Bool? {
        guard isAsking, foundLetter, case .spelling(let item)? = question, item.fixes.contains(fix) else { return nil }
        events.append(.spelling(questionID: questionID(item.id, "w", questionIndex), letterIndex: foundIndex ?? item.wrongIndex, fix: fix))
        return settle(fix == item.correctFix, word: item.word, answer: .meaning)
    }

    // MARK: The wagered word

    /// Any letter, a removed one too, opens the same keyboard, so a tap never tells whether the letter is wrong. Tapping it again
    /// closes it.
    mutating func tapWagerLetter(_ index: Int) -> Bool? {
        guard phase == .wagerSpelling, let wager = content.wager, wager.letters.indices.contains(index) else { return nil }
        wagerPick = wagerPick == index ? nil : index
        return true
    }

    /// Replaces the letter with any letter, removes it (""), or puts the original back. Right or wrong is not told yet.
    mutating func pickWagerFix(_ fix: String) -> Bool? {
        guard phase == .wagerSpelling, let pick = wagerPick, let wager = content.wager,
              DailyChallengeSet.Wager.isFix(fix) else { return nil }
        if fix != wagerLetters[pick] {
            wagerHistory = (wagerHistory ?? []) + [WagerChange(index: pick, previous: wagerEdits[pick])]
        }
        wagerEdits[pick] = fix == wager.letters[pick] ? nil : fix
        wagerPick = nil
        events.append(.wagerLetter(letterIndex: pick, fix: fix))
        return true
    }

    var canUndoWagerEdit: Bool { phase == .wagerSpelling && !(wagerHistory ?? []).isEmpty }

    /// Takes back the latest change: the letter shows what it did before, a removed one comes back in its place. Sent like
    /// typing that letter, which the server accepts on a removed letter too. Returns the letter's index.
    mutating func undoWagerEdit() -> Int? {
        guard canUndoWagerEdit, let wager = content.wager, var history = wagerHistory, let last = history.popLast() else { return nil }
        wagerHistory = history
        wagerEdits[last.index] = last.previous
        wagerPick = nil
        events.append(.wagerLetter(letterIndex: last.index, fix: last.previous ?? wager.letters[last.index]))
        return last.index
    }

    /// The learner says the word is right: the only moment the spelling is judged. Allowed with a letter picked too: the
    /// keyboard stays on screen, so nothing has to be closed first.
    var canConfirmWagerWord: Bool { phase == .wagerSpelling }

    mutating func confirmWagerWord() -> Bool? {
        guard canConfirmWagerWord, let wager = content.wager else { return nil }
        wagerPick = nil
        events.append(.wagerWordDone)
        guard wagerLetters.joined() == wager.word else { return endWager(false) }
        phase = .wagerSpelled
        return true
    }

    mutating func advance() {
        switch phase {
        case .answered:
            foundLetter = false
            foundIndex = nil
            if isOutOfHearts {
                finish(.outOfHearts)
            } else if segment != .match, questionIndex + 1 < content.questionCount(in: segment) {
                questionIndex += 1
                phase = .question
            } else if segmentIndex + 1 < content.order.count {
                segmentIndex += 1
                questionIndex = 0
                phase = .intro
            } else if offersWager {
                phase = .wagerOffer
            } else {
                finish(.cleared)
            }
        case .wagerSpelled:
            phase = .wagerStress
        case .wagerAnswered(let correct):
            finish(correct ? .wagerWon : .wagerLost)
        case .intro, .question, .wagerOffer, .wagerSpelling, .wagerStress, .finished:
            break
        }
    }

    mutating func decideWager(plays: Bool) {
        guard phase == .wagerOffer else { return }
        events.append(.wager(accepted: plays))
        if plays {
            phase = .wagerSpelling
        } else {
            finish(.cleared)
        }
    }

    /// The server's id, or one made up for the Lab's sets, which have none.
    private func questionID(_ id: String?, _ kind: String, _ index: Int) -> String { id ?? "\(kind)\(index)" }

    private var isAsking: Bool { phase == .question || phase == .wagerStress }

    private mutating func finish(_ outcome: Outcome) {
        self.outcome = outcome
        phase = .finished
    }

    private mutating func settle(_ correct: Bool, word: String, answer: DailyChallengeSet.Missed.Answer) -> Bool {
        if !correct { miss(word, answer) }
        phase = .answered(correct: correct)
        return correct
    }

    private mutating func endWager(_ correct: Bool) -> Bool {
        if !correct, let word = content.wager?.word { remember(word, .stress) }
        phase = .wagerAnswered(correct: correct)
        return correct
    }

    private mutating func miss(_ word: String, _ answer: DailyChallengeSet.Missed.Answer) {
        hearts -= 1
        remember(word, answer)
    }

    private mutating func remember(_ word: String, _ answer: DailyChallengeSet.Missed.Answer) {
        let entry = DailyChallengeSet.Missed(word: word, answer: answer)
        if !missed.contains(entry) { missed.append(entry) }
    }
}
