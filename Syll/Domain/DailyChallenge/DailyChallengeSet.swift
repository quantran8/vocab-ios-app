import Foundation

/// One day's set. Rules: docs/daily-challenge.md §1, word rules §4.
struct DailyChallengeSet: Codable, Equatable, Identifiable {
    enum Segment: String, Codable, CaseIterable {
        case match, stress, spelling
    }

    struct Pair: Codable, Equatable {
        let word: String
        let meaning: String
    }

    struct StressItem: Codable, Equatable {
        let word: String
        let ipa: String
        let syllables: [String]
        let stressedIndex: Int

        /// "ex · PEN · sive"
        var marked: String {
            syllables.enumerated().map { $0.offset == stressedIndex ? $0.element.uppercased() : $0.element }.joined(separator: " · ")
        }
    }

    struct SpellingItem: Codable, Equatable {
        let word: String
        let meaning: String
        let shown: String
        let wrongIndex: Int
        /// Replacements for the wrong letter; "" removes it.
        let fixes: [String]
        let correctFix: String

        var letters: [String] { shown.map(String.init) }

        /// With one letter too many in a double, either of the two is the wrong one.
        var acceptedIndices: Set<Int> {
            var accepted: Set<Int> = [wrongIndex]
            guard correctFix.isEmpty else { return accepted }
            let letters = letters
            for neighbor in [wrongIndex - 1, wrongIndex + 1]
            where letters.indices.contains(neighbor) && letters[neighbor] == letters[wrongIndex] {
                accepted.insert(neighbor)
            }
            return accepted
        }

        func applying(_ fix: String) -> String {
            var letters = letters
            letters[wrongIndex] = fix
            return letters.joined()
        }
    }

    /// Exactly one of the two.
    struct Wager: Codable, Equatable {
        var stress: StressItem?
        var spelling: SpellingItem?
    }

    let id: Int
    let order: [Segment]
    let pairs: [Pair]
    let stress: [StressItem]
    let spelling: [SpellingItem]
    let wager: Wager

    /// The right answer for a word of this set: its meaning, or its syllables with the stressed one in capitals.
    func answer(for word: String) -> String {
        if let pair = pairs.first(where: { $0.word == word }) { return pair.meaning }
        if let item = (stress + [wager.stress].compactMap { $0 }).first(where: { $0.word == word }) { return item.marked }
        return (spelling + [wager.spelling].compactMap { $0 }).first { $0.word == word }?.meaning ?? ""
    }

    func questionCount(in segment: Segment) -> Int {
        switch segment {
        case .match: pairs.count
        case .stress: stress.count
        case .spelling: spelling.count
        }
    }
}

struct DailyChallengeLibrary: Codable {
    let sets: [DailyChallengeSet]

    static func load(bundle: Bundle = .main) throws -> DailyChallengeLibrary {
        guard let url = bundle.url(forResource: "daily_challenge", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(DailyChallengeLibrary.self, from: Data(contentsOf: url))
    }

    /// Problems that would make a set unplayable or unfair; empty when all sets are valid.
    func validate() -> [String] {
        sets.flatMap { set -> [String] in
            var issues: [String] = []
            func check(_ condition: Bool, _ message: String) {
                if !condition { issues.append("Set \(set.id): \(message)") }
            }
            check(Set(set.order) == Set(DailyChallengeSet.Segment.allCases) && set.order.count == 3, "order must list each segment once")
            check(set.pairs.count >= DailyChallengeRun.visiblePairs, "too few pairs")
            check(Set(set.pairs.map(\.meaning)).count == set.pairs.count, "two pairs share a meaning")
            check((set.wager.stress == nil) != (set.wager.spelling == nil), "wager needs exactly one question")

            let stress = set.stress + [set.wager.stress].compactMap { $0 }
            for item in stress {
                check(item.syllables.joined() == item.word, "\(item.word): syllables don't spell the word")
                check(item.syllables.count > 1 && item.syllables.indices.contains(item.stressedIndex), "\(item.word): bad stress")
            }
            let spelling = set.spelling + [set.wager.spelling].compactMap { $0 }
            for item in spelling {
                guard item.letters.indices.contains(item.wrongIndex) else {
                    check(false, "\(item.word): bad wrong index")
                    continue
                }
                check(item.fixes.filter { item.applying($0) == item.word } == [item.correctFix], "\(item.word): needs one right fix")
            }
            let words = set.pairs.map(\.word) + stress.map(\.word) + spelling.map(\.word)
            check(Set(words).count == words.count, "a word appears twice")
            return issues
        }
    }
}
