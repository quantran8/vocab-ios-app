import Foundation

// MARK: - Wire (backend FRONTEND_FLOW §19, docs/daily-challenge.md §7)

enum PuzzleState: String, LenientEnum {
    case hidden, piece, ready, replay, locked, waiting
    static let fallback = PuzzleState.hidden
}

/// `GET /me/puzzle`.
struct PuzzleOverview: Decodable, Equatable {
    let state: PuzzleState
    var wordsNeeded: Int? = nil
    /// Nil when nothing is being counted.
    var studyDaysNeeded: Int? = nil
    var studyTodayCounts: Bool? = nil
    /// The turn with an attempt still open, or the one that can be replayed.
    var turnId: String? = nil
    var replayRequiresAd: Bool? = nil
    /// The round a replay starts at (the one the hearts ran out in); nil from a backend that replays the whole turn.
    var replaySegment: DailyChallengeSet.Segment? = nil
    var waitingPieces: Int? = nil
    /// Nil until a set is released.
    var set: PuzzleSetInfo? = nil
}

struct PuzzleSetInfo: Decodable, Equatable {
    struct Picture: Decodable, Equatable {
        /// From 1.
        let picture: Int
        let pieces: Int
        let placed: [Int]
        /// Only for finished pictures and the current one.
        var imageUrl: URL? = nil
        /// By language code (`vi`, `pt`, `zh`…); only once the picture is finished.
        var names: [String: String]? = nil
    }

    struct Current: Decodable, Equatable {
        /// From 1.
        let picture: Int
        let tray: [Int]
    }

    let id: String
    let isComplete: Bool
    let pictures: [Picture]
    var current: Current? = nil
}

struct PuzzleCollectionResponse: Decodable {
    let sets: [PuzzleSetInfo]
}

/// The questions of one attempt, as `POST /puzzle/turns` and `…/replay` send them.
struct PuzzleAttemptPlan: Decodable {
    struct Notice: Decodable, Equatable {
        let repeatsWords: Bool
        let isShort: Bool
    }

    let turnId: String
    let attemptId: String
    let kind: String
    let rules: DailyChallengeRun.Rules
    let reward: DailyChallengeRun.Reward
    let order: [DailyChallengeSet.Segment]
    let match: [DailyChallengeSet.Pair]
    let stress: [DailyChallengeSet.StressItem]
    let spelling: [DailyChallengeSet.SpellingItem]
    let wager: DailyChallengeSet.Wager?
    let notice: Notice
    /// A replay's first round; the rounds before it stay cleared. Nil: from the first round.
    var startSegment: DailyChallengeSet.Segment? = nil

    var isReplay: Bool { kind == "replay" }
    /// Where in `order` the attempt starts.
    var startIndex: Int { startSegment.flatMap { order.firstIndex(of: $0) } ?? 0 }

    var content: DailyChallengeSet {
        // A stable number from the attempt, for the board's first layout.
        let id = attemptId.unicodeScalars.reduce(5381) { ($0 &* 33 &+ Int($1.value)) & 0xFFFF }
        return DailyChallengeSet(id: id, order: order, pairs: match, stress: stress, spelling: spelling, wager: wager)
    }
}

/// `POST /puzzle/attempts/{id}/commit`.
struct PuzzleCommitResponse: Decodable {
    struct Result: Decodable {
        let outcome: String
        let heartsLeft: Int
        let pieces: Int
        let waitingPieces: Int
        let canReplay: Bool
    }

    let result: Result
}

/// `POST /puzzle/placements`.
struct PuzzlePlacementResponse: Decodable {
    let waitingPieces: Int
    let pictureCompleted: Bool
    let setCompleted: Bool
    let current: PuzzleSetInfo.Current?
}

/// One answer, in the order given; the server grades the attempt from these alone.
enum PuzzleEvent: Codable, Equatable {
    case match(wordQuestionID: String, meaningQuestionID: String)
    case stress(questionID: String, syllableIndex: Int)
    /// No fix: the tapped letter was right, which ends the question.
    case spelling(questionID: String, letterIndex: Int, fix: String?)
    case wager(accepted: Bool)
    case wagerLetter(letterIndex: Int, fix: String)
    case wagerWordDone
    case wagerStress(syllableIndex: Int)
}

/// The commit body. Encoded once: a retry must send the same bytes.
struct PuzzleCommitBody: Encodable {
    let endedAt: Date
    let segmentSeconds: [String: Double]
    let events: [PuzzleEvent]

    private enum Keys: String, CodingKey {
        case endedAt, segmentSeconds, events
        case seq, type, wordQuestionId, meaningQuestionId, questionId, syllableIndex, letterIndex, fix, accepted
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: Keys.self)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        try container.encode(formatter.string(from: endedAt), forKey: .endedAt)
        if !segmentSeconds.isEmpty { try container.encode(segmentSeconds, forKey: .segmentSeconds) }
        var list = container.nestedUnkeyedContainer(forKey: .events)
        for (index, event) in events.enumerated() {
            var item = list.nestedContainer(keyedBy: Keys.self)
            try item.encode(index + 1, forKey: .seq)
            switch event {
            case .match(let word, let meaning):
                try item.encode("match", forKey: .type)
                try item.encode(word, forKey: .wordQuestionId)
                try item.encode(meaning, forKey: .meaningQuestionId)
            case .stress(let question, let syllable):
                try item.encode("stress", forKey: .type)
                try item.encode(question, forKey: .questionId)
                try item.encode(syllable, forKey: .syllableIndex)
            case .spelling(let question, let letter, let fix):
                try item.encode("spelling", forKey: .type)
                try item.encode(question, forKey: .questionId)
                try item.encode(letter, forKey: .letterIndex)
                try item.encodeIfPresent(fix, forKey: .fix)
            case .wager(let accepted):
                try item.encode("wager", forKey: .type)
                try item.encode(accepted, forKey: .accepted)
            case .wagerLetter(let letter, let fix):
                try item.encode("wager_letter", forKey: .type)
                try item.encode(letter, forKey: .letterIndex)
                try item.encode(fix, forKey: .fix)
            case .wagerWordDone:
                try item.encode("wager_word_done", forKey: .type)
            case .wagerStress(let syllable):
                try item.encode("wager_stress", forKey: .type)
                try item.encode(syllable, forKey: .syllableIndex)
            }
        }
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(self)
    }
}

// MARK: - What the screens show

/// A picture's painting: a crop of the Lab's demo painting, or the real one from the server.
enum PuzzleArt: Equatable {
    case demo(PuzzleSet.Crop)
    case remote(URL)
}

/// One set as the screens draw it, the Lab's or the server's.
struct PuzzleBoard: Equatable {
    struct Picture: Equatable {
        let pieces: Int
        var placed: [Int]
        /// Nil for a picture not reached yet: it is never shown.
        var art: PuzzleArt?
        /// By language code; only once finished.
        var names: [String: String]?

        var isComplete: Bool { placed.count == pieces }

        func name(in language: AppLanguage) -> String {
            guard let names else { return "" }
            let code = language.rawValue
            return names[code] ?? names[String(code.prefix { $0 != "-" })] ?? names["en"] ?? names.values.first ?? ""
        }
    }

    /// The set's name: its year.
    let id: String
    var pictures: [Picture]
    /// Face-down pieces of the current picture.
    var tray: [Int]

    var current: Int? { pictures.firstIndex { !$0.isComplete } }
    var isComplete: Bool { current == nil && !pictures.isEmpty }
    var completedCount: Int { pictures.filter(\.isComplete).count }
    var pieceCount: Int { pictures.reduce(0) { $0 + $1.pieces } }
    var hasPlacedAny: Bool { pictures.contains { !$0.placed.isEmpty } }

    /// Keeps the pieces still lying where they were; new ones take the free places.
    static func steadyTray(_ old: [Int], _ new: [Int]) -> [Int] {
        var tray = old.map { new.contains($0) ? $0 : nil }
        for piece in new where !tray.contains(piece) {
            if let free = tray.firstIndex(of: nil) { tray[free] = piece } else { tray.append(piece) }
        }
        return tray.compactMap { $0 }
    }
}

extension PuzzleBoard {
    init(_ info: PuzzleSetInfo, keeping old: PuzzleBoard? = nil) {
        id = info.id
        pictures = info.pictures.sorted { $0.picture < $1.picture }.map {
            Picture(pieces: $0.pieces, placed: $0.placed, art: $0.imageUrl.map(PuzzleArt.remote), names: $0.names)
        }
        let tray = info.current?.tray ?? []
        self.tray = old?.id == info.id ? Self.steadyTray(old?.tray ?? [], tray) : tray
    }
}
