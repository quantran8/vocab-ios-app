import Foundation
import Observation

/// The Practice Lab trial of the Daily Challenge (docs/daily-challenge.md §6), saved on the device only.
/// The rules are in `DailyChallengeRun`; this adds the day, the pacing, sound and speech.
@Observable
@MainActor
final class DailyChallengeStore {
    static let piecesPerPicture = 5

    enum Screen { case home, playing, results }

    enum Status: Equatable {
        case ready
        case inProgress
        case doneToday
        case allPlayed
    }

    /// One played set, kept for the trial's log.
    struct Entry: Codable, Equatable {
        let setID: Int
        let day: String
        let score: Int
        let heartsLeft: Int
        let wager: DailyChallengeRun.Wager?
        let segmentSeconds: [String: Double]
        /// False when the day ended first: no picture piece.
        let isCompleted: Bool
    }

    struct ActiveRun: Codable, Equatable {
        let day: String
        var run: DailyChallengeRun
        var segmentSeconds: [String: Double] = [:]
    }

    private struct Saved: Codable {
        var entries: [Entry] = []
        var active: ActiveRun?
    }

    private(set) var screen: Screen = .home
    private(set) var active: ActiveRun?
    private(set) var entries: [Entry] = []
    /// The run on the results screen.
    private(set) var finishedRun: DailyChallengeRun?
    /// The last run was still open when its day ended.
    private(set) var closedAtMidnight = false
    /// The new piece has dropped into the picture.
    private(set) var pieceLanded = false
    private(set) var celebratesPicture = false
    /// Bumped when the stressed syllable should swell: with the word being read, or at once if it was heard before.
    private(set) var stressCueCount = 0
    private(set) var gain: (points: Int, count: Int) = (0, 0)

    private enum Cue {
        static let segment = "challenge_segment"
        static let pulse = "challenge_pulse"
        static let wagerWin = "challenge_wager_win"
        static let piece = "challenge_piece"
        static let picture = "challenge_picture"
        static let all = [segment, pulse, wagerWin, piece, picture]
    }

    /// How long an answer stays on screen, in seconds (docs/daily-challenge.md §2).
    private struct Pace {
        /// Read after the answer's sound has faded; nil when hearing it adds nothing.
        var word: String?
        var readAfter = 0.0
        let hold: Double

        init(run: DailyChallengeRun, correct: Bool, wonWager: Bool) {
            switch run.question {
            case .stress(let item):
                word = correct && run.isHeardFirst ? nil : item.word
                hold = wonWager ? 1.9 : (correct ? (run.isHeardFirst ? 0.6 : 1.1) : 1.9)
            case .spelling(let item):
                word = correct ? nil : item.word
                hold = wonWager ? 1.9 : (correct ? 0.75 : 1.9)
            case nil:
                hold = 0.7
                return
            }
            readAfter = wonWager ? 0.9 : 0.35
        }
    }

    private static let key = "dailyChallenge.trial"

    /// The rule of the real game. Off in the Lab, where the sets follow one another.
    let isOneSetADay: Bool
    private let sets: [DailyChallengeSet]
    private let haptics: FeedbackProviding
    private let sounds: SoundEffectsPlaying
    private let speech: SpeechProviding
    private let defaults: UserDefaults?
    private let now: () -> Date
    private let calendar: Calendar
    private var segmentStartedAt: Date?
    /// The timed step in progress (intro, reading a word, the wager's pulse). At most one.
    @ObservationIgnored private var flow: Task<Void, Never>?

    init(
        sets: [DailyChallengeSet],
        haptics: FeedbackProviding,
        sounds: SoundEffectsPlaying,
        speech: SpeechProviding,
        isOneSetADay: Bool = false,
        defaults: UserDefaults? = .standard,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.sets = sets
        self.haptics = haptics
        self.sounds = sounds
        self.speech = speech
        self.isOneSetADay = isOneSetADay
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        if let data = defaults?.data(forKey: Self.key), let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            entries = saved.entries
            active = saved.active
        }
    }

    // MARK: State

    var run: DailyChallengeRun? { active?.run }
    var setCount: Int { sets.count }
    var canSpeak: Bool { speech.isAvailable }

    var status: Status {
        if active != nil { return .inProgress }
        if entries.count >= sets.count { return .allPlayed }
        return isOneSetADay && entries.contains { $0.day == today } ? .doneToday : .ready
    }

    /// 1-based, for the set being played or next up.
    var setNumber: Int { min(entries.count + 1, sets.count) }
    var pieces: Int { entries.filter(\.isCompleted).count }
    var bestScore: Int? { entries.map(\.score).max() }

    var isNewBest: Bool {
        guard let last = entries.last, let previous = entries.dropLast().map(\.score).max() else { return false }
        return last.score > previous
    }

    /// Plain JSON for a tester to send back; it holds no account data.
    var trialLog: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(entries)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    private var today: String {
        let parts = calendar.dateComponents([.year, .month, .day], from: now())
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    // MARK: Opening and leaving

    func open() {
        sounds.prepareCues(Cue.all)
        screen = .home
        closedAtMidnight = false
        closeExpiredRun()
    }

    /// Back in the foreground, maybe on another day.
    func becameActive() {
        if closeExpiredRun() { screen = .home }
    }

    @discardableResult
    private func closeExpiredRun() -> Bool {
        guard isOneSetADay, let active, active.day != today else { return false }
        stopFlow()
        record(active, isCompleted: false)
        closedAtMidnight = true
        return true
    }

    func play() {
        closeExpiredRun()
        switch status {
        case .ready:
            active = ActiveRun(day: today, run: DailyChallengeRun(content: sets[entries.count]))
        case .inProgress:
            // The answer was already given and counted.
            active?.run.advance()
        case .doneToday, .allPlayed:
            return
        }
        closedAtMidnight = false
        save()
        screen = .playing
        enterPhase()
    }

    /// Keeps the place.
    func leave() {
        stopFlow()
        stopSegmentClock()
        save()
        screen = .home
    }

    func closeResults() {
        stopFlow()
        finishedRun = nil
        celebratesPicture = false
        screen = .home
    }

    func playNext() {
        closeResults()
        play()
    }

    /// Back to set 1: clears the pieces, the best score and the log.
    func startOver() {
        stopFlow()
        entries = []
        active = nil
        save()
        open()
    }

    // MARK: Playing

    func picked() {
        haptics.selectionChanged()
        sounds.playClick()
    }

    func skipIntro() {
        guard run?.phase == .intro else { return }
        stopFlow()
        beginSegment()
    }

    @discardableResult
    func match(wordSlot: Int, meaningSlot: Int) -> Bool? {
        answer { $0.match(wordSlot: wordSlot, meaningSlot: meaningSlot) }
    }

    func answerStress(_ index: Int) {
        answer { $0.answerStress(index) }
    }

    func tapLetter(_ index: Int) {
        answer { $0.tapLetter(index) }
    }

    func pickFix(_ fix: String) {
        answer { $0.pickFix(fix) }
    }

    func decideWager(plays: Bool) {
        guard run?.phase == .wagerOffer else { return }
        stopFlow()
        picked()
        active?.run.decideWager(plays: plays)
        save()
        enterPhase()
    }

    func hear(_ word: String) {
        _ = speech.speak(word)
    }

    private var isAnswered: Bool {
        switch run?.phase {
        case .answered, .wagerAnswered: true
        default: false
        }
    }

    @discardableResult
    private func answer(_ apply: (inout DailyChallengeRun) -> Bool?) -> Bool? {
        guard var run else { return nil }
        let before = run
        guard let correct = apply(&run) else { return nil }
        active?.run = run
        save()
        let earned = run.score - before.score
        if earned > 0 { gain = (earned, gain.count + 1) }

        // The right letter found: the fix is still to come.
        if run.phase == before.phase, run.foundLetter, !before.foundLetter {
            picked()
            return correct
        }
        let wonWager = run.phase == .wagerAnswered(correct: true)
        if correct {
            haptics.success()
            if wonWager { sounds.playCue(Cue.wagerWin) } else { sounds.playCorrect() }
        } else {
            haptics.error()
            sounds.playWrong()
        }
        if isAnswered { settle(run, correct: correct, wonWager: wonWager) }
        return correct
    }

    /// Every answer moves on by itself: a right one almost at once, a wrong one once the right answer has been seen.
    private func settle(_ run: DailyChallengeRun, correct: Bool, wonWager: Bool) {
        let pace = Pace(run: run, correct: correct, wonWager: wonWager)
        // The word was heard before answering, so the syllable swells without another reading.
        if correct, run.isHeardFirst { stressCueCount += 1 }
        startFlow { store in
            if let word = pace.word {
                try await Task.sleep(for: .seconds(pace.readAfter))
                store.read(word)
            }
            try await Task.sleep(for: .seconds(pace.hold - (pace.word == nil ? 0 : pace.readAfter)))
            store.advance()
        }
    }

    private func read(_ word: String) {
        speech.stop()
        _ = speech.speak(word)
        if isAnswered { stressCueCount += 1 }
    }

    func advance() {
        guard let before = run else { return }
        active?.run.advance()
        if run?.phase != .question { stopSegmentClock(of: before.segment) }
        save()
        enterPhase()
    }

    private func beginSegment() {
        active?.run.beginSegment()
        save()
        enterPhase()
    }

    private func enterPhase() {
        guard let run else { return }
        switch run.phase {
        case .intro:
            sounds.playCue(Cue.segment)
            startFlow { store in
                try await Task.sleep(for: .seconds(1.4))
                store.beginSegment()
            }
        case .question:
            if segmentStartedAt == nil { segmentStartedAt = now() }
            guard run.isHeardFirst, case .stress(let item)? = run.question else { return }
            startFlow { store in
                try await Task.sleep(for: .seconds(0.4))
                store.read(item.word)
            }
        case .wagerOffer:
            startFlow { store in
                while true {
                    store.sounds.playCue(Cue.pulse)
                    try await Task.sleep(for: .seconds(MotionTokens.wagerPulse))
                }
            }
        case .finished:
            finish()
        case .answered, .wagerQuestion, .wagerAnswered:
            break
        }
    }

    private func finish() {
        guard let active else { return }
        finishedRun = active.run
        record(active, isCompleted: true)
        pieceLanded = false
        celebratesPicture = false
        screen = .results
        startFlow { store in
            try await Task.sleep(for: .seconds(0.6))
            store.pieceLanded = true
            store.sounds.playCue(Cue.piece)
            store.haptics.success()
            guard store.pieces.isMultiple(of: Self.piecesPerPicture) else { return }
            try await Task.sleep(for: .seconds(0.6))
            store.celebratesPicture = true
            store.sounds.playCue(Cue.picture)
            try await Task.sleep(for: .seconds(MotionTokens.challengeCelebrationHold))
            store.celebratesPicture = false
        }
    }

    private func record(_ active: ActiveRun, isCompleted: Bool) {
        entries.append(Entry(
            setID: active.run.content.id,
            day: active.day,
            score: active.run.score,
            heartsLeft: active.run.hearts,
            wager: active.run.wager,
            segmentSeconds: active.segmentSeconds,
            isCompleted: isCompleted
        ))
        self.active = nil
        segmentStartedAt = nil
        save()
    }

    // MARK: Timing and storage

    private func startFlow(_ body: @escaping @MainActor (DailyChallengeStore) async throws -> Void) {
        flow?.cancel()
        flow = Task { [weak self] in
            guard let self else { return }
            try? await body(self)
        }
    }

    private func stopFlow() {
        flow?.cancel()
        flow = nil
        speech.stop()
        sounds.stopCue(Cue.pulse)
    }

    private func stopSegmentClock(of segment: DailyChallengeSet.Segment? = nil) {
        guard let start = segmentStartedAt, let name = (segment ?? run?.segment)?.rawValue else { return }
        active?.segmentSeconds[name, default: 0] += now().timeIntervalSince(start)
        segmentStartedAt = nil
    }

    private func save() {
        guard let defaults, let data = try? JSONEncoder().encode(Saved(entries: entries, active: active)) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
