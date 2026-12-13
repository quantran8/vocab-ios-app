import Foundation
import Observation
import OSLog

/// The Puzzle Challenge (docs/daily-challenge.md; flow 10 of design/ui-design-mockup/ui-mockup.html). The rules of a run are in `DailyChallengeRun`;
/// turns, commits and pieces come from a `PuzzleSource`: the server, or the Practice Lab's on-device trial. This adds the screens,
/// pacing, sound and speech, and keeps an unfinished run and an unsent commit on the device.
@Observable
@MainActor
final class DailyChallengeStore {
    enum Screen: Equatable {
        /// `collection` is a screen only when the game opens on it (from the Profile); from the main screen it is a sheet.
        case home, playing, saving, placing, setComplete, results, collection
    }

    /// What the learner can do next, most urgent first.
    enum Status: Equatable {
        case hidden
        case locked(wordsNeeded: Int)
        case placePiece
        case inProgress
        case ready
        case replay(needsAd: Bool)
        /// `days` is nil when nothing is counted (the challenge turned off).
        case waiting(days: Int?, studyTodayCounts: Bool)
    }

    /// `notSaved`: the server refused a piece shown as placed, which is back in the tray.
    enum PlacingHint { case wrongPlace, shownPlace, notSaved }

    /// A piece placed on screen whose placement hasn't reached the server yet.
    private struct Placement: Codable, Equatable {
        let setID: String
        /// From 0, as on screen.
        let picture: Int
        let piece: Int
    }

    private static let log = Logger(subsystem: "Syll", category: "Puzzle")

    /// A finished run whose result hasn't reached the server yet.
    enum Saving: Equatable { case sending, failed }

    /// One finished run, kept for the Lab trial's log.
    struct Entry: Codable, Equatable {
        let setID: Int
        let isReplay: Bool
        let date: Date
        let outcome: DailyChallengeRun.Outcome
        let pieces: Int
        let heartsLeft: Int
        /// Letters that were wrong in the wagered word; nil when it wasn't played.
        let wagerErrors: Int?
        let missed: [DailyChallengeSet.Missed]
        let segmentSeconds: [String: Double]
    }

    private struct ActiveRun: Codable {
        var run: DailyChallengeRun
        let attemptID: String
        var segmentSeconds: [String: Double] = [:]
    }

    /// Encoded once: a retry sends the same bytes.
    private struct Pending: Codable {
        let attemptID: String
        let body: Data
        let run: DailyChallengeRun
    }

    private struct Saved: Codable {
        var active: ActiveRun?
        var pending: Pending?
        var entries: [Entry] = []
        /// Kept until the server answers, so a placement is never undone by a lost connection. Optional: older saves lack it.
        var unsentPlacements: [Placement]?
    }

    private(set) var screen: Screen = .home
    /// Nil until the first load answers.
    private(set) var snapshot: PuzzleSnapshot?
    private(set) var loadFailed = false
    /// The questions of the ready turn, fetched when the main screen opens (that freezes them on the server).
    private(set) var prepared: PuzzleTurnPlan?
    private(set) var isOpening = false
    private(set) var openFailed = false
    private(set) var saving: Saving?
    /// Every set begun, newest first, for the collection.
    private(set) var collection: [PuzzleBoard]?
    private(set) var collectionFailed = false
    /// The collection's year chip; nil shows the newest set.
    var collectionYear: String?
    /// The collection as a full-screen sheet over the main screen ("See all").
    var isCollectionPresented = false
    /// The run behind the results screen.
    private(set) var finishedRun: DailyChallengeRun?
    /// A first try that ran out of hearts, its last answer still on screen while the result is saved and the replay offered
    /// (flow 10.8a).
    private(set) var frozenRun: DailyChallengeRun?
    /// The replay sheet over the last answer: shown once, right after the first try runs out of hearts.
    private(set) var offersReplay = false
    /// The run as shown before its last `advance`, which may finish it.
    @ObservationIgnored private var lastShownRun: DailyChallengeRun?
    /// The Lab's stand-in for the rewarded ad.
    private(set) var isShowingAd = false
    /// Bumped when the stressed syllable should swell: with the word being read, or at once if it was heard before.
    private(set) var stressCueCount = 0
    /// The last word read, so only its own sound button moves.
    private var spokenWord: String?
    /// Bumped by `say` and `stopVoice`: a recording called off while it loads also answers "not played", which is no
    /// reason to read the word with the device's voice.
    @ObservationIgnored private var voiceRequest = 0

    // Placing
    /// Face-down pieces where they lie; nil is a place freed by the last piece, until the next one arrives.
    private(set) var tray: [Int?] = []
    private(set) var hint: PlacingHint?
    /// The piece turning over, or the last one that did.
    private(set) var freshPiece: Int?
    /// A picture just finished, on screen until "Continue".
    private(set) var completedPicture: Int?
    private(set) var celebratesPicture = false
    private(set) var placedCount = 0
    private var lastPicture = 0
    private var misses: [Int: Int] = [:]
    @ObservationIgnored private var isSendingPlacements = false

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

        init(run: DailyChallengeRun, correct: Bool) {
            switch run.phase {
            case .wagerAnswered:
                word = run.content.wager?.word
                // A word lost on its spelling shows the learner's letters first, then the right word: read it then.
                let answer = run.lostWagerSpelling ? MotionTokens.wagerAnswerDelay : 0
                readAfter = answer + (correct ? 0.9 : 0.35)
                hold = answer + 1.9
                return
            case .wagerSpelled:
                hold = 0.9
                return
            default:
                break
            }
            switch run.question {
            case .stress(let item):
                word = correct && run.isHeardFirst ? nil : item.word
                hold = correct ? (run.isHeardFirst ? 0.6 : 1.1) : 1.9
            case .spelling(let item):
                word = correct ? nil : item.word
                hold = correct ? 0.75 : 1.9
            case nil:
                hold = 0.7
                return
            }
            readAfter = 0.35
        }
    }

    private static let missesBeforeHelp = 3

    let isLab: Bool
    private let source: PuzzleSource
    private var saved: Saved
    private let haptics: FeedbackProviding
    private let sounds: SoundEffectsPlaying
    private let speech: SpeechProviding
    private let ads: RewardedAdProviding
    /// The server's recordings of each word; the device's voice when there is none or it fails.
    private let audio: AudioClipPlaying?
    private let defaults: UserDefaults?
    private let key: String
    private let now: () -> Date
    private var segmentStartedAt: Date?
    /// The timed step in progress (intro, reading a word, the wager's pulse). At most one.
    @ObservationIgnored private var flow: Task<Void, Never>?
    /// The wagered word (or its syllable) is judged, but the result is held back for a short silence and one sweep: the
    /// drama of a bet is in waiting for its result, not in a timer (docs/daily-challenge.md, "Câu cược").
    private(set) var isHoldingWager = false

    init(
        source: PuzzleSource,
        haptics: FeedbackProviding,
        sounds: SoundEffectsPlaying,
        speech: SpeechProviding,
        ads: RewardedAdProviding? = nil,
        audio: AudioClipPlaying? = nil,
        defaults: UserDefaults? = .standard,
        now: @escaping () -> Date = Date.init
    ) {
        self.source = source
        isLab = source is LabPuzzleSource
        self.haptics = haptics
        self.sounds = sounds
        self.speech = speech
        self.ads = ads ?? NoRewardedAds()
        self.audio = audio
        self.defaults = defaults
        self.now = now
        key = source is LabPuzzleSource ? "puzzleChallenge.trial" : "puzzleChallenge.live"
        saved = defaults?.data(forKey: key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
    }

    // MARK: State

    var lab: LabPuzzleSource? { source as? LabPuzzleSource }
    var run: DailyChallengeRun? { saved.active?.run }
    var board: PuzzleBoard? { snapshot?.board }
    var entries: [Entry] { saved.entries }
    var canSpeak: Bool { speech.isAvailable || audio?.canPlay == true }
    /// Whether this word is heard right now, read by the game itself or after a tap.
    func isSpeaking(_ word: String) -> Bool {
        spokenWord == word && (speech.isSpeaking || audio?.isPlaying == true)
    }

    var status: Status {
        guard let snapshot else { return saved.active == nil ? .hidden : .inProgress }
        if snapshot.waitingPieces > 0 { return .placePiece }
        if saved.active != nil { return .inProgress }
        switch snapshot.state {
        case .hidden: return .hidden
        // The last piece was just placed here and the server's next state hasn't arrived yet: nothing is left to place.
        case .piece:
            return snapshot.studyDaysNeeded == 0
                ? .ready : .waiting(days: snapshot.studyDaysNeeded, studyTodayCounts: snapshot.studyTodayCounts)
        case .ready: return snapshot.turnID == nil ? .ready : .inProgress
        case .replay: return .replay(needsAd: snapshot.replayRequiresAd)
        case .locked: return .locked(wordsNeeded: snapshot.wordsNeeded)
        case .waiting: return .waiting(days: snapshot.studyDaysNeeded, studyTodayCounts: snapshot.studyTodayCounts)
        }
    }

    var isSetComplete: Bool { board?.isComplete ?? false }

    /// The picture on the main screen: the one in progress, or the last once the set is complete.
    var currentPicture: Int { board?.current ?? max(0, (board?.pictures.count ?? 1) - 1) }

    /// The picture on the placing screen: it stays after its last piece, until the learner goes on.
    var shownPicture: Int { completedPicture ?? ((snapshot?.waitingPieces ?? 0) == 0 ? lastPicture : currentPicture) }

    /// The questions of the turn in progress, or of the ready one.
    var upcoming: DailyChallengeSet? { saved.active?.run.content ?? prepared?.content }
    var upcomingHasWager: Bool {
        if let run = saved.active?.run { return run.content.wager != nil && run.reward.wagerPieces > 0 && !run.isReplay }
        return prepared.map { $0.content.wager != nil && $0.reward.wagerPieces > 0 } ?? false
    }

    var notice: PuzzleAttemptPlan.Notice? { prepared?.notice }

    /// The round a replay starts at; nil when the whole turn is replayed (an older backend).
    var replaySegment: DailyChallengeSet.Segment? {
        guard case .replay = status else { return nil }
        return snapshot?.replaySegment
    }

    /// The place to light up: the learner has missed with this piece often enough.
    var shownPlace: Int? {
        tray.compactMap { $0 }.first { misses[$0, default: 0] >= Self.missesBeforeHelp }
    }

    var isPremium: Bool {
        get { lab?.isPremium ?? false }
        set {
            lab?.isPremium = newValue
            Task { await refresh() }
        }
    }

    /// Plain JSON for a tester to send back; it holds no account data.
    var trialLog: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return (try? encoder.encode(saved.entries)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    // MARK: Loading

    /// For Home and the Profile: sends a waiting result first, then reads the state. A failed load keeps what was shown.
    func refresh() async {
        if saved.pending != nil, saving == nil { await sendPending() }
        await sendPlacements()
        do {
            let next = try await source.snapshot()
            apply(withUnsentPlacements(next))
            loadFailed = false
        } catch {
            loadFailed = snapshot == nil
        }
    }

    private func apply(_ next: PuzzleSnapshot) {
        let pictureChanged = next.board?.current != snapshot?.board?.current || next.board?.id != snapshot?.board?.id
        snapshot = next
        tray = pictureChanged ? (next.board?.tray ?? []) : Self.steady(tray, next.board?.tray ?? [])
    }

    /// Pieces stay where they lie; a new one takes the first free place.
    private static func steady(_ old: [Int?], _ new: [Int]) -> [Int?] {
        var tray = old.map { piece in piece.flatMap { new.contains($0) ? $0 : nil } }
        for piece in new where !tray.contains(piece) {
            if let free = tray.firstIndex(where: { $0 == nil }) { tray[free] = piece } else { tray.append(piece) }
        }
        while tray.last == .some(nil) { tray.removeLast() }
        return tray
    }

    // MARK: Opening and leaving

    /// The main screen opened: a ready turn is fetched now, which freezes its questions.
    func open(at screen: Screen = .home) async {
        sounds.prepareCues(Cue.all)
        goHome()
        if screen == .collection { showCollection() }
        await refresh()
        // Only the main screen freezes a turn; looking at the collection doesn't.
        if screen == .home { await prepare() }
    }

    private func prepare() async {
        guard status == .ready || (status == .inProgress && saved.active == nil), prepared == nil else { return }
        do {
            prepared = try await source.openTurn()
            openFailed = false
        } catch {
            await handle(error)
        }
    }

    func show(_ screen: Screen) {
        self.screen = screen
    }

    func goHome() {
        stopFlow()
        finishedRun = nil
        frozenRun = nil
        offersReplay = false
        celebratesPicture = false
        screen = .home
    }

    /// "See all" on the main screen: the collection as a full-screen sheet over it.
    func presentCollection() {
        isCollectionPresented = true
        loadCollection()
    }

    /// The game opened on the collection (from the Profile).
    func showCollection() {
        screen = .collection
        loadCollection()
    }

    /// Opens on the newest set.
    private func loadCollection() {
        collectionYear = nil
        Task {
            do {
                collection = try await source.collection()
                collectionFailed = false
            } catch {
                collectionFailed = collection == nil
            }
        }
    }

    /// The main screen's action when there is something to play.
    func play() async {
        switch status {
        case .ready, .inProgress:
            break
        case .hidden, .locked, .placePiece, .replay, .waiting:
            return
        }
        isOpening = true
        defer { isOpening = false }
        do {
            let plan: PuzzleTurnPlan
            if let prepared { plan = prepared } else { plan = try await source.openTurn() }
            prepared = nil
            if saved.active?.attemptID == plan.attemptID {
                // Answers already given are counted, so a run left on one goes on to what follows.
                saved.active?.run.advance()
            } else {
                saved.active = ActiveRun(run: Self.run(plan), attemptID: plan.attemptID)
            }
            openFailed = false
            startPlaying()
        } catch {
            await handle(error)
        }
    }

    private static func run(_ plan: PuzzleTurnPlan) -> DailyChallengeRun {
        DailyChallengeRun(
            content: plan.content, rules: plan.rules, reward: plan.reward, isReplay: plan.isReplay, startSegment: plan.startSegment
        )
    }

    /// The word's own recording when there is one, else the device's voice.
    private func say(_ word: String) {
        spokenWord = word
        voiceRequest += 1
        let request = voiceRequest
        let content = saved.active?.run.content ?? finishedRun?.content
        guard let url = content?.audioURL(for: word), let audio, audio.canPlay else {
            _ = speech.speak(word)
            return
        }
        Task {
            guard request == voiceRequest else { return }
            let played = await audio.play(url)
            guard !played, request == voiceRequest else { return }
            _ = speech.speak(word)
        }
    }

    private func stopVoice() {
        voiceRequest += 1
        speech.stop()
        audio?.stop()
    }

    private func startPlaying() {
        if let urls = saved.active?.run.content.audioURLs, !urls.isEmpty, let audio {
            Task { await audio.preload(urls) }
        }
        finishedRun = nil
        frozenRun = nil
        offersReplay = false
        save()
        screen = .playing
        enterPhase()
    }

    /// Keeps the place.
    func leave() {
        stopSegmentClock()
        save()
        goHome()
    }

    /// The server said no: its state moved on (another device, a new day), so read it again.
    private func handle(_ error: Error) async {
        let api = error.asAPIError
        if api.code == "PUZZLE_NOT_FOUND" { saved.active = nil }
        openFailed = api.code == nil
        prepared = nil
        if api.code != nil { await refresh() }
    }

    // MARK: A second try

    func askForReplay() async {
        guard case .replay(let needsAd) = status else { return }
        guard needsAd else { return await replay(grant: nil) }
        if isLab {
            isShowingAd = true
            return
        }
        switch await ads.present() {
        case .earned: await replay(grant: .ad)
        case .unavailable: await replay(grant: .adUnavailable)
        case .dismissed: return
        }
    }

    /// The Lab's sample ad is over.
    func closeAd() async {
        guard isShowingAd else { return }
        isShowingAd = false
        await replay(grant: .ad)
    }

    private func replay(grant: PuzzleReplayGrant?) async {
        guard let turnID = snapshot?.turnID else { return }
        isOpening = true
        defer { isOpening = false }
        do {
            let plan = try await source.replay(turnID: turnID, grant: grant)
            saved.active = ActiveRun(run: Self.run(plan), attemptID: plan.attemptID)
            startPlaying()
        } catch {
            await handle(error)
        }
    }

    /// "Later" on the replay sheet, or swiping it away: the results, which keep the offer.
    func declineReplay() {
        guard offersReplay else { return }
        offersReplay = false
        frozenRun = nil
        screen = .results
    }

    /// Lab only: lets the second try go, and the next turn opens.
    func skipReplay() async {
        lab?.skipReplay()
        offersReplay = false
        frozenRun = nil
        await refresh()
        await prepare()
    }

    // MARK: Lab tools

    /// One place left in the current picture, or in the whole set, and a piece to put there.
    func skipAhead(wholeSet: Bool) async {
        lab?.skipAhead(wholeSet: wholeSet)
        // The turn prepared before was rewarded for the pieces left then: with fewer left now it may promise a wager of two
        // pieces when one is all there is room for. Plan it again.
        prepared = nil
        await refresh()
        await prepare()
    }

    /// Clears pieces, turns and the log.
    func startOver() async {
        lab?.startOver()
        saved = Saved()
        prepared = nil
        save()
        goHome()
        await refresh()
        await prepare()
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

    func tapWagerLetter(_ index: Int) {
        answer { $0.tapWagerLetter(index) }
    }

    func pickWagerFix(_ fix: String) {
        answer { $0.pickWagerFix(fix) }
    }

    func confirmWagerWord() {
        answer { $0.confirmWagerWord() }
    }

    /// Takes back the wagered word's latest change. Returns the letter's index, for the screen to light it up.
    @discardableResult
    func undoWagerEdit() -> Int? {
        guard var run, let index = run.undoWagerEdit() else { return nil }
        saved.active?.run = run
        save()
        picked()
        return index
    }

    func decideWager(plays: Bool) {
        guard run?.phase == .wagerOffer else { return }
        stopFlow()
        picked()
        saved.active?.run.decideWager(plays: plays)
        save()
        enterPhase()
    }

    func hear(_ word: String) {
        stopVoice()
        say(word)
    }

    @discardableResult
    private func answer(_ apply: (inout DailyChallengeRun) -> Bool?) -> Bool? {
        guard var run else { return nil }
        let before = run
        guard let correct = apply(&run) else { return nil }
        saved.active?.run = run
        save()

        // A wrong letter found, the fix still to come; or a letter of the wagered word changed, which is judged only at the end.
        if (run.foundLetter && !before.foundLetter && run.phase == .question) || run.phase == .wagerSpelling {
            picked()
            return correct
        }
        if before.isWager, isSettled(run.phase) {
            holdWager(run, correct: correct, isStress: before.phase == .wagerStress)
            return correct
        }
        sound(run, correct: correct)
        if isSettled(run.phase) { settle(run, correct: correct) }
        return correct
    }

    private func sound(_ run: DailyChallengeRun, correct: Bool) {
        if correct {
            haptics.success()
            if run.phase == .wagerAnswered(correct: true) { sounds.playCue(Cue.wagerWin) } else { sounds.playCorrect() }
        } else {
            haptics.error()
            sounds.playWrong()
        }
    }

    /// Locks the wager's answer in, beats once, and shows the result after the silence and the sweep.
    private func holdWager(_ run: DailyChallengeRun, correct: Bool, isStress: Bool) {
        isHoldingWager = true
        haptics.selectionChanged()
        let wait = isStress
            ? MotionTokens.wagerStressSilence + MotionTokens.wagerStressSweep
            : MotionTokens.wagerSpellingSilence + MotionTokens.wagerSpellingSweep
        startFlow { store in
            store.sounds.playCue(Cue.pulse)
            try await Task.sleep(for: .seconds(wait))
            store.sounds.stopCue(Cue.pulse)
            store.isHoldingWager = false
            store.sound(run, correct: correct)
            store.settle(run, correct: correct)
        }
    }

    private func isSettled(_ phase: DailyChallengeRun.Phase?) -> Bool {
        switch phase {
        case .answered, .wagerSpelled, .wagerAnswered: true
        case .intro, .question, .wagerOffer, .wagerSpelling, .wagerStress, .finished, nil: false
        }
    }

    /// Every answer moves on by itself: a right one almost at once, a wrong one once the right answer has been seen.
    private func settle(_ run: DailyChallengeRun, correct: Bool) {
        let pace = Pace(run: run, correct: correct)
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
        stopVoice()
        say(word)
        if isSettled(run?.phase) { stressCueCount += 1 }
    }

    func advance() {
        guard let before = run else { return }
        lastShownRun = before
        // A recording still loading would be heard over the next question; one already playing may finish.
        if !speech.isSpeaking, audio?.isPlaying != true { stopVoice() }
        saved.active?.run.advance()
        if run?.phase != .question { stopSegmentClock(of: before.segment) }
        save()
        enterPhase()
    }

    private func beginSegment() {
        saved.active?.run.beginSegment()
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
        case .answered, .wagerSpelling, .wagerSpelled, .wagerStress, .wagerAnswered:
            break
        }
    }

    private func finish() {
        guard let active = saved.active, let outcome = active.run.outcome else { return }
        let run = active.run
        finishedRun = run
        saved.active = nil
        segmentStartedAt = nil
        if isLab {
            saved.entries.append(Entry(
                setID: run.content.id, isReplay: run.isReplay, date: now(), outcome: outcome, pieces: run.pieces,
                heartsLeft: run.hearts,
                wagerErrors: outcome == .wagerWon || outcome == .wagerLost ? run.content.wager?.errors.count : nil,
                missed: run.missed, segmentSeconds: active.segmentSeconds
            ))
        }
        let body = PuzzleCommitBody(endedAt: now(), segmentSeconds: active.segmentSeconds, events: run.events)
        saved.pending = (try? body.encoded()).map { Pending(attemptID: active.attemptID, body: $0, run: run) }
        save()
        stopFlow()
        // A first try out of hearts keeps its last answer on screen: the replay is offered over it once the result is saved.
        if outcome == .outOfHearts, !run.isReplay, run.earnsPieces, let shown = lastShownRun {
            frozenRun = shown
        } else {
            screen = .saving
        }
        lastShownRun = nil
        Task { await sendPending() }
    }

    /// Sends the waiting result; on a network failure it stays on the device for the next try.
    func sendPending() async {
        guard let pending = saved.pending, saving != .sending else { return }
        saving = .sending
        do {
            let result = try await source.commit(attemptID: pending.attemptID, body: pending.body, run: pending.run)
            saved.pending = nil
            save()
            saving = nil
            await refresh()
            if frozenRun != nil, screen == .playing {
                if result.canReplay, case .replay = status { offersReplay = true } else { frozenRun = nil; screen = .results }
                return
            }
            guard screen == .saving else { return }
            if result.waitingPieces > 0 { startPlacing() } else { screen = .results }
        } catch {
            let code = error.asAPIError.code
            guard code == "PUZZLE_INVALID_EVENTS" || code == "PUZZLE_COMMIT_CONFLICT" || code == "PUZZLE_NOT_FOUND" else {
                saving = .failed
                // Not saved: the saving screen offers to try again; its results keep the replay offer.
                if frozenRun != nil, screen == .playing {
                    frozenRun = nil
                    screen = .saving
                }
                return
            }
            // The server won't take this result again; it already settled the turn.
            saved.pending = nil
            save()
            saving = nil
            await refresh()
            if frozenRun != nil, screen == .playing { frozenRun = nil; screen = .results }
            if screen == .saving { screen = .results }
        }
    }

    // MARK: Placing pieces

    func startPlacing() {
        guard (snapshot?.waitingPieces ?? 0) > 0 else { return }
        misses = [:]
        hint = nil
        freshPiece = nil
        completedPicture = nil
        placedCount = 0
        screen = .placing
    }

    /// False when the piece doesn't fit: it goes back to the tray and nothing is lost.
    @discardableResult
    func place(_ piece: Int, at place: Int) -> Bool {
        guard completedPicture == nil, var snapshot, var board = snapshot.board, let picture = board.current,
              snapshot.waitingPieces > 0, let slot = tray.firstIndex(of: piece),
              !board.pictures[picture].placed.contains(place) else { return false }
        guard piece == place else {
            misses[piece, default: 0] += 1
            hint = shownPlace == nil ? .wrongPlace : .shownPlace
            haptics.selectionChanged()
            return false
        }
        // At once on screen; the server is told in the background.
        board.pictures[picture].placed.append(piece)
        board.tray.removeAll { $0 == piece }
        snapshot.board = board
        snapshot.waitingPieces -= 1
        self.snapshot = snapshot
        tray[slot] = nil
        misses = [:]
        hint = nil
        freshPiece = piece
        lastPicture = picture
        placedCount += 1
        haptics.success()
        sounds.playCue(Cue.piece)
        if board.pictures[picture].isComplete {
            completedPicture = picture
            tray = []
            celebratePicture()
        }
        // Saved first: until the server has it, the piece stays placed here and is sent again on the next refresh.
        saved.unsentPlacements = (saved.unsentPlacements ?? []) + [Placement(setID: board.id, picture: picture, piece: piece)]
        save()
        Task {
            await sendPlacements()
            await refreshAfterLastPiece()
        }
        return true
    }

    /// Once the server has the last waiting piece, its state moves on (next turn, study days): read it again.
    private func refreshAfterLastPiece() async {
        guard let snapshot, snapshot.state == .piece, snapshot.waitingPieces == 0,
              saved.unsentPlacements?.isEmpty ?? true else { return }
        await refresh()
        // The learner may already be back on the main screen, which shows what a ready turn holds.
        if screen == .home { await prepare() }
    }

    /// Sends the placements the server hasn't confirmed, in order. A lost connection or a server failure keeps them for the
    /// next refresh; a refusal drops the piece back into the tray and says so, rather than undoing it silently.
    private func sendPlacements() async {
        guard !isSendingPlacements else { return }
        isSendingPlacements = true
        defer { isSendingPlacements = false }
        while let placement = saved.unsentPlacements?.first {
            do {
                let next = try await source.place(setID: placement.setID, picture: placement.picture, piece: placement.piece)
                saved.unsentPlacements?.removeFirst()
                save()
                applyTray(next, setID: placement.setID, picture: placement.picture)
            } catch {
                let error = error.asAPIError
                Self.log.error("Placing piece \(placement.piece) of picture \(placement.picture) failed: \(String(describing: error), privacy: .public)")
                if error.isRetryable { return }
                saved.unsentPlacements?.removeFirst()
                save()
                do {
                    apply(withUnsentPlacements(try await source.snapshot()))
                    if (snapshot?.waitingPieces ?? 0) > 0 {
                        completedPicture = nil
                        hint = .notSaved
                    }
                } catch {}
                return
            }
        }
    }

    /// The server's tray after a placement; pieces still lying keep their places.
    private func applyTray(_ next: [Int], setID: String, picture: Int) {
        guard var current = snapshot, current.board?.id == setID else { return }
        current.board?.tray = next
        if current.board?.current == picture {
            tray = Self.steady(tray, next)
        } else if completedPicture == nil {
            tray = next
        }
        snapshot = current
    }

    /// The server's state with the placements it hasn't confirmed yet laid over it, so they don't come back to the tray.
    private func withUnsentPlacements(_ next: PuzzleSnapshot) -> PuzzleSnapshot {
        guard let unsent = saved.unsentPlacements, !unsent.isEmpty, var board = next.board else { return next }
        var result = next
        for placement in unsent where placement.setID == board.id && board.pictures.indices.contains(placement.picture)
            && !board.pictures[placement.picture].placed.contains(placement.piece) {
            board.pictures[placement.picture].placed.append(placement.piece)
            board.tray.removeAll { $0 == placement.piece }
            result.waitingPieces = max(0, result.waitingPieces - 1)
        }
        result.board = board
        return result
    }

    private func celebratePicture() {
        startFlow { store in
            try await Task.sleep(for: .seconds(MotionTokens.pieceFlip + 0.3))
            store.celebratesPicture = true
            store.sounds.playCue(Cue.picture)
            try await Task.sleep(for: .seconds(MotionTokens.challengeCelebrationHold))
            store.celebratesPicture = false
        }
    }

    /// From the placing screen: the next piece, the finished set, or the results.
    func continueAfterPlacing() {
        stopFlow()
        celebratesPicture = false
        if (snapshot?.waitingPieces ?? 0) > 0 {
            completedPicture = nil
            freshPiece = nil
            tray = board?.tray ?? []
        } else if completedPicture != nil, isSetComplete {
            completedPicture = nil
            sounds.playCue(Cue.picture)
            screen = .setComplete
        } else {
            showResults()
        }
    }

    /// The results of the turn behind the pieces; there are none when old pieces were placed from the main screen.
    func showResults() {
        completedPicture = nil
        if finishedRun == nil || (screen == .setComplete && finishedRun?.missed.isEmpty == true) {
            goHome()
            Task { await prepare() }
        } else {
            screen = .results
        }
    }

    /// The results screen's "Next turn" (the Lab plays on).
    func playNext() async {
        goHome()
        await prepare()
        await play()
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
        isHoldingWager = false
        stopVoice()
        sounds.stopCue(Cue.pulse)
    }

    private func stopSegmentClock(of segment: DailyChallengeSet.Segment? = nil) {
        guard let start = segmentStartedAt, let name = (segment ?? run?.segment)?.rawValue else { return }
        saved.active?.segmentSeconds[name, default: 0] += now().timeIntervalSince(start)
        segmentStartedAt = nil
    }

    private func save() {
        guard let defaults, let data = try? JSONEncoder().encode(saved) else { return }
        defaults.set(data, forKey: key)
    }
}
