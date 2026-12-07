import Foundation

/// The questions of one turn. Rules: docs/daily-challenge.md §1, word rules §4.
struct DailyChallengeSet: Codable, Equatable, Identifiable {
    enum Segment: String, Codable, CaseIterable {
        case match, stress, spelling
    }

    struct Pair: Codable, Equatable {
        /// The server's question id; nil in the Lab's sets.
        var id: String? = nil
        let word: String
        let meaning: String
        /// The word read by a real voice; nil in the Lab's sets, where the device speaks instead.
        var audioUrl: URL? = nil
    }

    struct StressItem: Codable, Equatable {
        var id: String? = nil
        let word: String
        var audioUrl: URL? = nil
        let ipa: String
        let syllables: [String]
        let stressedIndex: Int
        /// The meaning asked about, sent only when the word's meanings stress differently (REC·ord, re·CORD). Nil otherwise,
        /// in the Lab's sets, and in the wager, which hints at it with `Wager.context` instead.
        var meaning: String? = nil
        var partOfSpeech: String? = nil

        /// "ex · PEN · sive"
        var marked: String {
            syllables.enumerated().map { $0.offset == stressedIndex ? $0.element.uppercased() : $0.element }.joined(separator: " · ")
        }
    }

    struct SpellingItem: Codable, Equatable {
        var id: String? = nil
        let word: String
        var audioUrl: URL? = nil
        let meaning: String
        let shown: String
        let wrongIndex: Int
        /// Replacements for the wrong letter, one letter each; "" removes it and comes last.
        let fixes: [String]
        let correctFix: String

        var letters: [String] { shown.map(String.init) }

        var acceptedIndices: Set<Int> { DailyChallengeSet.acceptedIndices(of: wrongIndex, fix: correctFix, in: letters) }

        func applying(_ fix: String) -> String {
            var letters = letters
            letters[wrongIndex] = fix
            return letters.joined()
        }
    }

    /// One letter of a wagered word to swap or remove. Indices are always those of `shown`.
    struct Fault: Codable, Equatable {
        let wrongIndex: Int
        let fixes: [String]
        let correctFix: String
    }

    /// A sentence using the wagered word in the meaning whose stress is asked, so the learner works the meaning out. Shown only
    /// on the stress step, once the word is spelled: spelling doesn't depend on the meaning, and the sentence would hint at the word.
    struct Context: Codable, Equatable {
        let text: String
        /// UTF-16 offsets of the word in `text`, marked on screen.
        let start: Int
        let end: Int

        var locator: TargetLocator { TargetLocator(start: start, end: end) }
    }

    /// One long word in two steps: fix the spelling, then find the stress. How many letters are wrong is never shown.
    struct Wager: Codable, Equatable {
        var id: String? = nil
        let word: String
        var audioUrl: URL? = nil
        let ipa: String
        let syllables: [String]
        let stressedIndex: Int
        let shown: String
        let errors: [Fault]
        /// Only when the word's meanings stress differently; nil in the Lab's sets.
        var context: Context? = nil

        var letters: [String] { shown.map(String.init) }
        var stress: StressItem { StressItem(id: id, word: word, audioUrl: audioUrl, ipa: ipa, syllables: syllables, stressedIndex: stressedIndex) }

        /// The fault a tap on this letter finds.
        func fault(at index: Int) -> Int? {
            errors.firstIndex { DailyChallengeSet.acceptedIndices(of: $0.wrongIndex, fix: $0.correctFix, in: letters).contains(index) }
        }

        /// What a letter of the wagered word can become: any letter a–z, or "" (removed), like the backend's `wager_letter`.
        /// The keyboard offers them all for every letter, so no set of choices tells whether a letter is wrong.
        static func isFix(_ fix: String) -> Bool {
            fix.isEmpty || (fix.count == 1 && fix.allSatisfy { ("a"..."z").contains($0) })
        }

        func applying(_ faults: some Sequence<Int>) -> String {
            var letters = letters
            for fault in faults { letters[errors[fault].wrongIndex] = errors[fault].correctFix }
            return letters.joined()
        }

        /// One place of the word as shown, once a misspelled answer is judged (docs/daily-challenge.md, "Câu cược").
        struct Slot: Equatable {
            enum Mark: Equatable {
                /// Right, and the learner didn't touch it.
                case plain
                /// Changed by the learner, and now right.
                case fixed
                /// Still wrong: left as shown, or changed to another wrong letter.
                case wrong
                /// A right letter the learner removed: an empty place.
                case missing
                /// An extra letter the learner left in.
                case extra
            }

            let index: Int
            /// The learner's letter; "" when they removed it.
            let mine: String
            /// The right letter; "" when the letter should go.
            let right: String
            let mark: Mark
        }

        /// The result laid out on the places of the word as shown, never letter by letter on the word as typed: a removed
        /// letter closes the word up while editing, and would shift every letter after it. A letter rightly removed leaves
        /// no place. `edited`: the places the learner changed.
        func slots(mine: [String], edited: Set<Int>) -> [Slot] {
            var right = letters
            for fault in errors {
                guard fault.correctFix.isEmpty else {
                    right[fault.wrongIndex] = fault.correctFix
                    continue
                }
                // Either letter of a doubled pair may go: the one the learner removed, if they removed one.
                let accepted = DailyChallengeSet.acceptedIndices(of: fault.wrongIndex, fix: "", in: letters).sorted()
                right[accepted.first { mine.indices.contains($0) && mine[$0].isEmpty } ?? fault.wrongIndex] = ""
            }
            return letters.indices.compactMap { index in
                let mine = mine.indices.contains(index) ? mine[index] : letters[index]
                let right = right[index]
                if mine.isEmpty, right.isEmpty { return nil }
                let mark: Slot.Mark = if mine == right {
                    edited.contains(index) ? .fixed : .plain
                } else if mine.isEmpty {
                    .missing
                } else if right.isEmpty {
                    .extra
                } else {
                    .wrong
                }
                return Slot(index: index, mine: mine, right: right, mark: mark)
            }
        }
    }

    /// A word answered wrong, and what to show beside it on the results screen.
    struct Missed: Codable, Hashable {
        enum Answer: String, Codable { case meaning, stress }

        let word: String
        let answer: Answer
    }

    let id: Int
    let order: [Segment]
    let pairs: [Pair]
    let stress: [StressItem]
    let spelling: [SpellingItem]
    let wager: Wager?

    /// The meaning, or the syllables with the stressed one in capitals: whatever the question was about.
    func answer(for missed: Missed) -> String {
        switch missed.answer {
        case .meaning:
            (pairs.first { $0.word == missed.word }?.meaning ?? spelling.first { $0.word == missed.word }?.meaning) ?? ""
        case .stress:
            (stress + [wager?.stress].compactMap { $0 }).first { $0.word == missed.word }?.marked ?? ""
        }
    }

    /// The same questions for a second try: other places within each segment, "remove" still last, no wager.
    func reordered() -> DailyChallengeSet {
        DailyChallengeSet(
            id: id + 1,
            order: order,
            pairs: pairs.reversed(),
            stress: stress.reversed(),
            spelling: spelling.reversed().map { item in
                let letters = item.fixes.filter { !$0.isEmpty }
                let turned = Array(letters.dropFirst()) + letters.prefix(1) + item.fixes.filter(\.isEmpty)
                return SpellingItem(
                    id: item.id, word: item.word, audioUrl: item.audioUrl, meaning: item.meaning, shown: item.shown,
                    wrongIndex: item.wrongIndex, fixes: turned, correctFix: item.correctFix
                )
            },
            wager: nil
        )
    }

    /// With one letter too many in a double, either of the two is the wrong one.
    private static func acceptedIndices(of wrongIndex: Int, fix: String, in letters: [String]) -> Set<Int> {
        var accepted: Set<Int> = [wrongIndex]
        guard fix.isEmpty else { return accepted }
        for neighbor in [wrongIndex - 1, wrongIndex + 1]
        where letters.indices.contains(neighbor) && letters[neighbor] == letters[wrongIndex] {
            accepted.insert(neighbor)
        }
        return accepted
    }

    /// The word's recording, if the server sent one with any question.
    func audioURL(for word: String) -> URL? {
        let urls = pairs.filter { $0.word == word }.map(\.audioUrl) + stress.filter { $0.word == word }.map(\.audioUrl)
            + spelling.filter { $0.word == word }.map(\.audioUrl) + [wager].compactMap { $0?.word == word ? $0?.audioUrl : nil }
        return urls.compactMap { $0 }.first
    }

    /// Every recording of the set, to load before they're needed.
    var audioURLs: [URL] {
        Array(Set((pairs.map(\.audioUrl) + stress.map(\.audioUrl) + spelling.map(\.audioUrl) + [wager?.audioUrl]).compactMap { $0 }))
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
            check(set.pairs.count >= DailyChallengeRun.Rules().visiblePairs, "too few pairs")
            check(Set(set.pairs.map(\.meaning)).count == set.pairs.count, "two pairs share a meaning")

            let stress = set.stress + [set.wager?.stress].compactMap { $0 }
            for item in stress {
                check(item.syllables.joined() == item.word, "\(item.word): syllables don't spell the word")
                check(item.syllables.count > 1 && item.syllables.indices.contains(item.stressedIndex), "\(item.word): bad stress")
            }
            for item in set.spelling {
                guard item.letters.indices.contains(item.wrongIndex) else {
                    check(false, "\(item.word): bad wrong index")
                    continue
                }
                check(item.fixes.allSatisfy { $0.count <= 1 }, "\(item.word): a fix swaps or removes one letter, never adds one")
                // Like the backend: four letters then removing for every error. Removing only for an extra letter would give it
                // away, and since removing is rarely right, the letters alone must keep a guess at one in four.
                check(item.fixes.count == 5 && item.fixes.last == "" && Set(item.fixes.dropLast()).count == 4 && !item.fixes.dropLast().contains(""),
                      "\(item.word): four letters, then removing")
                check(item.fixes.filter { item.applying($0) == item.word } == [item.correctFix], "\(item.word): needs one right fix")
            }
            if let wager = set.wager {
                let found = wager.errors.map(\.wrongIndex)
                check((1...3).contains(found.count) && found.allSatisfy(wager.letters.indices.contains), "\(wager.word): bad wager errors")
                check(zip(found, found.dropFirst()).allSatisfy { $1 - $0 > 1 }, "\(wager.word): errors need a right letter between them")
                // The first syllable is how a player recognises the word; nothing on screen says so.
                check(found.allSatisfy { $0 >= (wager.syllables.first?.count ?? 0) }, "\(wager.word): a mistake in the first syllable")
                check(wager.errors.allSatisfy { error in error.fixes.filter { $0 == error.correctFix }.count == 1 }, "\(wager.word): needs one right fix")
                check(wager.applying(wager.errors.indices) == wager.word, "\(wager.word): the fixes don't spell the word")
            }
            let words = set.pairs.map(\.word) + stress.map(\.word) + set.spelling.map(\.word)
            check(Set(words).count == words.count, "a word appears twice")
            return issues
        }
    }
}
