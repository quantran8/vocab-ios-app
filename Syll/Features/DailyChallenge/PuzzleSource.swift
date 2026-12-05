import Foundation

/// The state the main screen and the cards start from.
struct PuzzleSnapshot: Equatable {
    var state: PuzzleState
    var wordsNeeded = 0
    /// Nil when nothing is counted.
    var studyDaysNeeded: Int?
    var studyTodayCounts = false
    var turnID: String?
    var replayRequiresAd = false
    /// The round a replay would start at; nil when the whole turn is replayed (an older backend).
    var replaySegment: DailyChallengeSet.Segment?
    var waitingPieces = 0
    /// The set shown; nil until one is released.
    var board: PuzzleBoard?
}

/// The questions of one attempt.
struct PuzzleTurnPlan {
    let turnID: String
    let attemptID: String
    let isReplay: Bool
    let content: DailyChallengeSet
    let rules: DailyChallengeRun.Rules
    let reward: DailyChallengeRun.Reward
    var notice = PuzzleAttemptPlan.Notice(repeatsWords: false, isShort: false)
    /// A replay's first round, as an index into the content's order.
    var startSegment = 0
}

struct PuzzleCommitResult: Equatable {
    let pieces: Int
    let waitingPieces: Int
    let canReplay: Bool
}

enum PuzzleReplayGrant: String {
    case ad
    case adUnavailable = "ad_unavailable"
}

/// Where turns, commits and pieces come from: the Lab's own on-device rules, or the server.
@MainActor
protocol PuzzleSource: AnyObject {
    func snapshot() async throws -> PuzzleSnapshot
    /// Opens the ready turn, or returns the attempt still open.
    func openTurn() async throws -> PuzzleTurnPlan
    func replay(turnID: String, grant: PuzzleReplayGrant?) async throws -> PuzzleTurnPlan
    /// `body` is sent as is: a retry repeats the first bytes. `run` is the Lab's only source of truth.
    func commit(attemptID: String, body: Data, run: DailyChallengeRun) async throws -> PuzzleCommitResult
    /// The tray of the current picture afterwards.
    func place(setID: String, picture: Int, piece: Int) async throws -> [Int]
    /// Every set begun, newest first.
    func collection() async throws -> [PuzzleBoard]
}

// MARK: - Server

@MainActor
final class LivePuzzleSource: PuzzleSource {
    private let api: VocabAPI

    init(api: VocabAPI) {
        self.api = api
    }

    func snapshot() async throws -> PuzzleSnapshot {
        let overview = try await api.puzzleOverview()
        return PuzzleSnapshot(
            state: overview.state,
            wordsNeeded: overview.wordsNeeded ?? 0,
            studyDaysNeeded: overview.studyDaysNeeded,
            studyTodayCounts: overview.studyTodayCounts ?? false,
            turnID: overview.turnId,
            replayRequiresAd: overview.replayRequiresAd ?? false,
            replaySegment: overview.state == .replay ? overview.replaySegment : nil,
            waitingPieces: overview.waitingPieces ?? 0,
            board: overview.set.map { PuzzleBoard($0) }
        )
    }

    func openTurn() async throws -> PuzzleTurnPlan {
        Self.plan(try await api.openPuzzleTurn())
    }

    func replay(turnID: String, grant: PuzzleReplayGrant?) async throws -> PuzzleTurnPlan {
        Self.plan(try await api.replayPuzzleTurn(turnID: turnID, grant: grant?.rawValue))
    }

    func commit(attemptID: String, body: Data, run: DailyChallengeRun) async throws -> PuzzleCommitResult {
        let result = try await api.commitPuzzleAttempt(attemptID: attemptID, body: body).result
        return PuzzleCommitResult(pieces: result.pieces, waitingPieces: result.waitingPieces, canReplay: result.canReplay)
    }

    func place(setID: String, picture: Int, piece: Int) async throws -> [Int] {
        try await api.placePuzzlePiece(setID: setID, picture: picture + 1, piece: piece).current?.tray ?? []
    }

    func collection() async throws -> [PuzzleBoard] {
        try await api.puzzleCollection().sets.map { PuzzleBoard($0) }
    }

    private static func plan(_ plan: PuzzleAttemptPlan) -> PuzzleTurnPlan {
        PuzzleTurnPlan(
            turnID: plan.turnId, attemptID: plan.attemptId, isReplay: plan.isReplay, content: plan.content,
            rules: plan.rules, reward: plan.reward, notice: plan.notice, startSegment: plan.startIndex
        )
    }
}

// MARK: - Practice Lab

/// The Lab's trial: the bundled sets one after another, no study days, a sample ad, and one demo painting cut into the set's pictures.
@MainActor
final class LabPuzzleSource: PuzzleSource {
    private struct Saved: Codable {
        var turnsPlayed = 0
        var canReplay = false
        /// The round the last first try ran out of hearts in. Optional: older saves lack it.
        var replaySegment: DailyChallengeSet.Segment?
        var isPremium = false
        var openAttempt: String?
        var progress: PuzzleProgress
    }

    let puzzle: PuzzleSet
    private let sets: [DailyChallengeSet]
    private let defaults: UserDefaults?
    private var saved: Saved
    private static let key = "puzzleChallenge.lab"

    init(sets: [DailyChallengeSet], puzzle: PuzzleSet, defaults: UserDefaults? = .standard) {
        self.sets = sets
        self.puzzle = puzzle
        self.defaults = defaults
        saved = defaults?.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
            ?? Saved(progress: PuzzleProgress(set: puzzle))
    }

    var isAvailable: Bool { !sets.isEmpty && !puzzle.pictures.isEmpty }

    var isPremium: Bool {
        get { saved.isPremium }
        set {
            saved.isPremium = newValue
            save()
        }
    }

    var board: PuzzleBoard {
        PuzzleBoard(
            id: puzzle.id,
            pictures: puzzle.pictures.enumerated().map { index, picture in
                let placed = saved.progress.placed(in: index)
                let reached = index <= saved.progress.completedCount(of: puzzle)
                return PuzzleBoard.Picture(
                    pieces: picture.pieces, placed: placed, art: reached ? .demo(picture.crop) : nil,
                    names: placed.count == picture.pieces ? picture.names : nil
                )
            },
            tray: saved.progress.tray
        )
    }

    func snapshot() async throws -> PuzzleSnapshot {
        let state: PuzzleState = saved.progress.waiting > 0 ? .piece : saved.canReplay ? .replay : .ready
        return PuzzleSnapshot(
            state: state, turnID: "lab-\(saved.turnsPlayed - (saved.canReplay ? 1 : 0))", replayRequiresAd: !saved.isPremium,
            replaySegment: saved.canReplay ? saved.replaySegment : nil, waitingPieces: saved.progress.waiting, board: board
        )
    }

    func openTurn() async throws -> PuzzleTurnPlan {
        guard let content = content(turn: saved.turnsPlayed) else { throw APIError.invalidResponse }
        saved.canReplay = false
        saved.openAttempt = "lab-\(saved.turnsPlayed)-first"
        save()
        return PuzzleTurnPlan(
            turnID: "lab-\(saved.turnsPlayed)", attemptID: saved.openAttempt ?? "", isReplay: false, content: content,
            rules: DailyChallengeRun.Rules(), reward: reward(first: true)
        )
    }

    func replay(turnID: String, grant: PuzzleReplayGrant?) async throws -> PuzzleTurnPlan {
        guard saved.canReplay, let content = content(turn: saved.turnsPlayed - 1)?.reordered() else { throw APIError.invalidResponse }
        saved.canReplay = false
        saved.openAttempt = "lab-\(saved.turnsPlayed - 1)-replay"
        save()
        // From the round the hearts ran out in; the rounds before it stay cleared.
        return PuzzleTurnPlan(
            turnID: turnID, attemptID: saved.openAttempt ?? "", isReplay: true, content: content,
            rules: DailyChallengeRun.Rules(), reward: reward(first: false),
            startSegment: saved.replaySegment.flatMap { content.order.firstIndex(of: $0) } ?? 0
        )
    }

    func commit(attemptID: String, body: Data, run: DailyChallengeRun) async throws -> PuzzleCommitResult {
        guard saved.openAttempt == attemptID else { throw APIError.invalidResponse }
        saved.openAttempt = nil
        saved.progress.earn(run.pieces, in: puzzle)
        if !run.isReplay {
            saved.turnsPlayed += 1
            saved.canReplay = run.outcome == .outOfHearts && run.earnsPieces
            saved.replaySegment = saved.canReplay ? run.lostSegment : nil
        }
        save()
        return PuzzleCommitResult(pieces: run.pieces, waitingPieces: saved.progress.waiting, canReplay: saved.canReplay)
    }

    func place(setID: String, picture: Int, piece: Int) async throws -> [Int] {
        guard saved.progress.place(piece, at: piece, in: puzzle) == true else { throw APIError.invalidResponse }
        save()
        return saved.progress.tray
    }

    func collection() async throws -> [PuzzleBoard] { [board] }

    /// Lets the second try go: the next turn is open at once.
    func skipReplay() {
        saved.canReplay = false
        save()
    }

    /// One place left in the current picture, or in the whole set, and a piece to put there.
    func skipAhead(wholeSet: Bool) {
        saved.progress.skipAhead(wholeSet: wholeSet, in: puzzle)
        save()
    }

    /// Clears pieces and turns.
    func startOver() {
        saved = Saved(isPremium: saved.isPremium, progress: PuzzleProgress(set: puzzle))
        save()
    }

    func content(turn: Int) -> DailyChallengeSet? {
        sets.isEmpty ? nil : sets[turn % sets.count]
    }

    private func reward(first: Bool) -> DailyChallengeRun.Reward {
        let left = saved.progress.remaining(in: puzzle)
        return DailyChallengeRun.Reward(pieces: min(1, left), wagerPieces: first && left >= 2 ? 2 : 0)
    }

    private func save() {
        guard let defaults, let data = try? JSONEncoder().encode(saved) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
