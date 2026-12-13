import Foundation

/// A stretch of a plan with its own progress and, for the daily parts, its own opening screen
/// (design/DESIGN_SYSTEM.md 6.1).
struct SessionPart: Equatable {
    enum Kind {
        case review, newWords, newMeanings
        /// Random, Weak, Speaking, a checkpoint: no parts to tell apart, so no opening screen.
        case practice
    }

    let kind: Kind
    let range: Range<Int>

    /// Review, then new words, then further meanings of known words.
    static func split(_ steps: [PlanStep]) -> [SessionPart] {
        let reviewEnd = steps.prefix(while: \.isDueReview).count
        var parts: [SessionPart] = []
        if reviewEnd > 0 { parts.append(SessionPart(kind: .review, range: 0..<reviewEnd)) }
        guard reviewEnd < steps.count else { return parts }
        guard steps.contains(where: \.isLearn) else {
            parts.append(SessionPart(kind: reviewEnd > 0 ? .newWords : .practice, range: reviewEnd..<steps.count))
            return parts
        }
        switch meaningsStart(in: steps) {
        case reviewEnd?:
            parts.append(SessionPart(kind: .newMeanings, range: reviewEnd..<steps.count))
        case let start?:
            parts.append(SessionPart(kind: .newWords, range: reviewEnd..<start))
            parts.append(SessionPart(kind: .newMeanings, range: start..<steps.count))
        case nil:
            parts.append(SessionPart(kind: .newWords, range: reviewEnd..<steps.count))
        }
        return parts
    }

    /// Where the new meanings begin, or nil when there are none or they share a batch with new words (older backend):
    /// a batch shows its cards back to back, so a new word's card right before the first meaning means one batch.
    private static func meaningsStart(in steps: [PlanStep]) -> Int? {
        guard var start = steps.firstIndex(where: \.isExpansionCard),
              !steps[start...].contains(where: { $0.isLearn && !$0.isExpansionCard }) else { return nil }
        while start > 0, case .practice(.knownCheck, _) = steps[start - 1] { start -= 1 }
        if start > 0, steps[start - 1].isLearn { return nil }
        return start
    }
}

/// A part the learner just went through, counted on the next part's opening screen. It says "done", never "right".
struct FinishedPart: Equatable {
    let kind: SessionPart.Kind
    /// Reviewed or learned in it; empty when they aren't known (older backend, failed lookup) or all were passed.
    var words: [String] = []
    /// New words passed with "I know this meaning", so not learned here.
    var knownCount = 0
}

/// What a part's opening screen shows.
struct PartOpening: Equatable {
    struct Word: Equatable {
        let text: String
        /// The topic of a reviewed word.
        var topic: String? = nil
    }

    struct Group: Equatable {
        let kind: SessionPart.Kind
        let words: [Word]
    }

    /// The part just finished, in this plan or in the one saved right before it.
    let finished: FinishedPart?
    /// One group, except in an older backend's plan that mixes new words and new meanings.
    let groups: [Group]

    /// Nil when there is nothing to list, so the part starts straight away.
    init?(_ part: SessionPart, after finished: FinishedPart?, steps: [PlanStep], reviewWords: [ReviewWord]) {
        let cards = steps[part.range].compactMap { step -> LearnCard? in
            guard case .learn(_, let card) = step else { return nil }
            return card
        }
        let candidates: [Group] = switch part.kind {
        case .review: [Group(kind: .review, words: reviewWords.map { Word(text: $0.lemma, topic: $0.topic) })]
        case .newWords, .newMeanings: [
            Group(kind: .newWords, words: cards.filter { !$0.isExpansion }.map { Word(text: $0.word) }),
            Group(kind: .newMeanings, words: cards.filter(\.isExpansion).map { Word(text: $0.word) }),
        ]
        case .practice: []
        }
        let groups = candidates.filter { !$0.words.isEmpty }
        guard !groups.isEmpty else { return nil }
        self.finished = finished
        self.groups = groups
    }
}

private extension PlanStep {
    var isLearn: Bool {
        if case .learn = self { return true }
        return false
    }

    var isExpansionCard: Bool {
        if case .learn(_, let card) = self { return card.isExpansion }
        return false
    }
}
