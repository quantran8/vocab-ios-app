import Foundation

/// The rules of one run as a pure value (docs/daily-challenge.md §1). Saved after every answer, so a run can be
/// picked up at the same question.
struct DailyChallengeRun: Codable, Equatable {
    static let maxHearts = 3
    static let visiblePairs = 4
    /// Stress questions up to this one play the word first.
    static let stressHeardFirst = 2
    /// Where the meanings of the first four pairs sit, so no meaning starts beside its word.
    private static let meaningLayouts = [[2, 0, 3, 1], [1, 3, 0, 2], [3, 2, 1, 0], [1, 2, 3, 0]]

    enum Phase: Codable, Equatable {
        case intro
        case question
        /// The question is settled (for matching: the whole board). Waits for `advance`.
        case answered(correct: Bool)
        case wagerOffer
        case wagerQuestion
        case wagerAnswered(correct: Bool)
        case finished
    }

    enum Wager: String, Codable {
        case stopped, won, lost
    }

    enum Question: Equatable {
        case stress(DailyChallengeSet.StressItem)
        case spelling(DailyChallengeSet.SpellingItem)
    }

    let content: DailyChallengeSet
    private(set) var phase: Phase = .intro
    private(set) var segmentIndex = 0
    private(set) var questionIndex = 0
    private(set) var hearts = DailyChallengeRun.maxHearts
    private(set) var score = 0
    private(set) var missedWords: [String] = []
    private(set) var wager: Wager?
    /// The wrong letter has been found; the fix is still to be picked.
    private(set) var foundLetter = false
    /// Pair index per board slot; nil once no pair is left for it.
    private(set) var wordSlots: [Int?]
    private(set) var meaningSlots: [Int?]
    private(set) var matchedCount = 0

    init(content: DailyChallengeSet) {
        self.content = content
        wordSlots = Array(0..<Self.visiblePairs)
        meaningSlots = Self.meaningLayouts[content.id % Self.meaningLayouts.count]
    }

    var segment: DailyChallengeSet.Segment { content.order[segmentIndex] }
    /// Won or lost with the wager: half of the score.
    var stake: Int { score / 2 }
    var isOutOfHearts: Bool { hearts == 0 }

    static func points(for segment: DailyChallengeSet.Segment) -> Int {
        segment == .match ? 10 : 20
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
        case .wagerQuestion, .wagerAnswered:
            if let item = content.wager.stress { .stress(item) } else { content.wager.spelling.map { .spelling($0) } }
        case .intro, .wagerOffer, .finished:
            nil
        }
    }

    var isWager: Bool {
        switch phase {
        case .wagerQuestion, .wagerAnswered: true
        default: false
        }
    }

    /// A stress question whose prompt is the word's sound.
    var isHeardFirst: Bool {
        question != nil && !isWager && segment == .stress && questionIndex < Self.stressHeardFirst
    }

    /// Share of the three segments already behind.
    var progress: Double {
        let total = content.order.reduce(0) { $0 + content.questionCount(in: $1) }
        var done = content.order.prefix(segmentIndex).reduce(0) { $0 + content.questionCount(in: $1) }
        switch phase {
        case .intro: break
        case .question: done += segment == .match ? matchedCount : questionIndex
        case .answered: done += segment == .match ? matchedCount : questionIndex + 1
        case .wagerOffer, .wagerQuestion, .wagerAnswered, .finished: return 1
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
        guard word == meaning else {
            miss(content.pairs[word].word)
            if isOutOfHearts { phase = .answered(correct: false) }
            return false
        }
        score += Self.points(for: .match)
        let next = matchedCount + Self.visiblePairs
        let refill = content.pairs.indices.contains(next) ? next : nil
        wordSlots[wordSlot] = refill
        meaningSlots[meaningSlot] = refill
        matchedCount += 1
        if matchedCount == content.pairs.count { phase = .answered(correct: true) }
        return true
    }

    mutating func answerStress(_ index: Int) -> Bool? {
        guard isAsking, case .stress(let item)? = question, item.syllables.indices.contains(index) else { return nil }
        return settle(index == item.stressedIndex, word: item.word)
    }

    /// A wrong letter settles the question; the right one leads to the fixes.
    mutating func tapLetter(_ index: Int) -> Bool? {
        guard isAsking, !foundLetter, case .spelling(let item)? = question, item.letters.indices.contains(index) else { return nil }
        guard item.acceptedIndices.contains(index) else { return settle(false, word: item.word) }
        foundLetter = true
        return true
    }

    mutating func pickFix(_ fix: String) -> Bool? {
        guard isAsking, foundLetter, case .spelling(let item)? = question, item.fixes.contains(fix) else { return nil }
        return settle(fix == item.correctFix, word: item.word)
    }

    mutating func advance() {
        switch phase {
        case .answered:
            foundLetter = false
            if isOutOfHearts {
                phase = .finished
            } else if segment != .match, questionIndex + 1 < content.questionCount(in: segment) {
                questionIndex += 1
                phase = .question
            } else if segmentIndex + 1 < content.order.count {
                segmentIndex += 1
                questionIndex = 0
                phase = .intro
            } else {
                phase = .wagerOffer
            }
        case .wagerAnswered:
            phase = .finished
        case .intro, .question, .wagerOffer, .wagerQuestion, .finished:
            break
        }
    }

    mutating func decideWager(plays: Bool) {
        guard phase == .wagerOffer else { return }
        if plays {
            phase = .wagerQuestion
        } else {
            wager = .stopped
            phase = .finished
        }
    }

    private var isAsking: Bool { phase == .question || phase == .wagerQuestion }

    private mutating func settle(_ correct: Bool, word: String) -> Bool {
        if phase == .wagerQuestion {
            score += correct ? stake : -stake
            wager = correct ? .won : .lost
            if !correct { remember(word) }
            phase = .wagerAnswered(correct: correct)
            return correct
        }
        if correct {
            score += Self.points(for: segment)
        } else {
            miss(word)
        }
        phase = .answered(correct: correct)
        return correct
    }

    private mutating func miss(_ word: String) {
        hearts -= 1
        remember(word)
    }

    private mutating func remember(_ word: String) {
        if !missedWords.contains(word) { missedWords.append(word) }
    }
}
