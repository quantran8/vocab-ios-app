import Foundation
import Observation

/// Where the learner is in one part of a session.
struct SessionPartProgress: Equatable {
    let part: SessionPart.Kind
    let current: Int
    let total: Int
}

/// Runs one planned session: renders steps in order, scores instantly with each task's answer key,
/// and commits the recorded events at the end. Nothing counts until the commit succeeds.
/// The commit goes out silently as soon as the last task is answered, so the results follow the last step without a wait.
@Observable
@MainActor
final class PracticeSessionStore {
    enum Stage: Equatable {
        case idle
        case planning
        /// Nothing to learn or review right now.
        case empty
        /// Before the first step of each daily part, shown until the learner starts it.
        case opening(PartOpening)
        case running
        /// The saving screen: a retried save. A first save is waited for on the last step (`isFinishing`).
        case committing
        case finished(CommitSummary)
        case failed(Failure)
    }

    enum Failure: Equatable {
        case planning(String)
        /// Unknown outcome or a passing outage: retrying resends the same bytes.
        case commit(String)
        /// The session can't be saved any more; only a new plan helps.
        case sessionLost(String)
    }

    enum RecordingStage: Equatable {
        case idle
        case recording
        case uploading
        case assessed(RecordingAssessment)
        /// Can retry the same audio; a persistent failure ends in `unavailable`.
        case uploadFailed
        /// Can't record at all. The reason goes into the `unavailable` event.
        case blocked(reason: String)
    }

    /// Where the shell goes after a session screen closes, when the learner picked a next step there.
    enum FollowUp: Equatable {
        case chooseTopics, randomPractice
        /// The free plan's new words ran out: open Premium.
        case upgrade
    }

    enum UnavailableReason {
        static let micDenied = "micPermissionDenied"
        static let recorderFailed = "recorderFailed"
        static let assessmentFailed = "assessmentFailed"
        static let speechUnavailable = "speechProviderUnavailable"
        /// Free tier: on-device recognition can't run (or the task has no text to check), and uploads need Premium.
        static let onDeviceUnavailable = "onDeviceRecognitionUnavailable"
        static let skipped = "userSkipped"
    }

    private(set) var stage: Stage = .idle {
        // A part's opening screen is not time spent on the task.
        didSet { if stage == .running, oldValue != .running { stepShownAt = now() } }
    }
    private(set) var steps: [PlanStep] = [] {
        didSet { parts = SessionPart.split(steps) }
    }
    private(set) var parts: [SessionPart] = []
    private var reviewWords: [ReviewWord] = []
    /// While the opening screen still counts the words of the part before it.
    private(set) var isCountingFinishedPart = false
    private(set) var stepIndex = 0 {
        didSet { stepShownAt = now() }
    }
    /// When the current step appeared; events carry the time since.
    private var stepShownAt: ContinuousClock.Instant?
    private let now: () -> ContinuousClock.Instant
    private(set) var attempts: [String: TaskAttempt] = [:]
    private(set) var recording: RecordingStage = .idle
    /// New for every session; keys the route so screens never carry over.
    private(set) var sessionToken = UUID()
    private(set) var audioFailed = false
    /// Practice Lab: tasks are scored locally and nothing is planned, assessed or committed.
    private(set) var isSandbox = false
    var onSandboxEnd: (() -> Void)?
    /// The last daily plan's new-word figures: why it had fewer new words than the goal, if it did.
    private(set) var newWords: NewWordsIssue?
    /// From the last commit; set only by the commit that used up a topic, the scope or the collection.
    private(set) var scopeEvents: ScopeEvents?
    /// LP and Tier from every commit since the session screen opened (review, then new words). Nil from an old backend.
    private(set) var effort: SessionEffort?
    /// A word milestone this session reached, in either commit of a daily chain.
    private(set) var wordMilestone: WordMilestone?
    /// Read and cleared by the shell once the session screen is gone.
    private(set) var followUp: FollowUp?
    /// A daily chain's first commit (the review), kept for the results screen once the new words are saved.
    private(set) var pendingReviewSummary: ReviewSummary?
    /// Backend (Azure) by default. `.onDevice` is opt-in and falls back to the backend when the task has no reference text or recognition can't run.
    /// `.onDeviceOnly` is the free tier, `.quotaUsedUp` Premium out of scoring minutes. Re-read from `scoringForSession` whenever a session starts.
    var recordingScoring: RecordingScoring
    /// Set by the app: who scores recordings in the next session (the learner's plan can change between sessions).
    var scoringForSession: (@MainActor () -> RecordingScoring)?
    /// The server ran out of this learner's scoring minutes; nil `details` when the body had none.
    var onSpeechQuotaUsedUp: (@MainActor (SpeechAllowance?) -> Void)?
    /// A session was saved and its results are on screen (not the Lab). The ads count these.
    var onSessionFinished: (@MainActor () -> Void)?
    /// Every saved commit, so a daily chain fires twice, and once if it is left after the review.
    var onCommitted: (@MainActor () -> Void)?
    /// Set by the app: the Daily's chosen length, read when one ends. Nil (or returning nil) offers no rating.
    var loadContextForSession: (@MainActor () -> SessionLoadContext?)?
    /// A finished Daily's rating: whether the server asks, and the answer it kept.
    private(set) var loadFeedback: SessionLoadFeedback?
    /// The last commit's `loadFeedback.ask`: a daily chain's second commit decides.
    private var serverAsksLoad = false

    let audio: AudioClipPlaying
    let haptics: FeedbackProviding
    private let sounds: SoundEffectsPlaying

    private let api: VocabAPI
    private let recorder: VoiceRecording
    private let transcriber: SpeechTranscribing
    private var sessionID: String?
    private var lastRequest: Request?
    private var completedLearnIDs: Set<String> = []
    private var knownChecks: [String: KnownCheck] = [:]
    /// Known-check tasks the learner declined, and the tasks a passed check made unnecessary. Never committed.
    private var skippedTaskIDs: Set<String> = []
    /// Learn steps a passed known check skipped.
    private var knownLearnIDs: Set<String> = []

    private struct Request {
        var mode: SessionMode
        var challengeID: String? = nil
        var filter: PracticeFilter? = nil
        var reviewOnly = false
    }
    /// Encoded once: a retried commit must be byte-identical or the backend reports a conflict.
    private var commitBody: Data?
    private enum SaveOutcome {
        case ended(CommitSummary)
        /// A saved review, with the plan of the new words after it.
        case continues(CommitSummary, SessionPlan)
        case failed(Failure)
    }
    private var isSaving = false
    /// The server has this session: leaving it loses nothing any more.
    private(set) var isSaved = false
    /// "Continue" on the last step before the commit answered: the step stays, frozen, its Continue loading, so the
    /// results open once with the scene the server's answer calls for.
    private(set) var isFinishing = false
    /// How the silent save ended, until the learner leaves the last step.
    private var saveOutcome: SaveOutcome?
    private var pendingAudio: RecordedAudio?
    private var latestReceiptID: String?
    /// Decided on a task's first take: its events can't mix receipts and transcripts.
    private var canTranscribe: Bool?
    /// Starting waits on permissions and the audio session; a second tap in that gap must not start a second recorder.
    private var isStartingRecording = false

    init(
        api: VocabAPI,
        audio: AudioClipPlaying,
        recorder: VoiceRecording,
        haptics: FeedbackProviding,
        sounds: SoundEffectsPlaying = SilentSoundEffects(),
        recordingScoring: RecordingScoring = .backend,
        transcriber: SpeechTranscribing? = nil,
        now: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now }
    ) {
        self.now = now
        self.api = api
        self.audio = audio
        self.recorder = recorder
        self.haptics = haptics
        self.sounds = sounds
        self.recordingScoring = recordingScoring
        self.transcriber = transcriber ?? OnDeviceSpeechTranscriber()
        recorder.onLimitReached = { [weak self] in
            Task { await self?.stopRecording() }
        }
    }

    var isActive: Bool { stage != .idle }
    var currentStep: PlanStep? { steps.indices.contains(stepIndex) ? steps[stepIndex] : nil }

    var currentAttempt: TaskAttempt? {
        guard case .practice(_, let task) = currentStep else { return nil }
        return attempts[task.id]
    }

    /// The check step is never answered: it shows its word's Learn card, offering "I know this meaning".
    var knownCheckOffer: LearnCard? {
        guard case .practice(.knownCheck, let task)? = currentStep,
              let learnID = knownChecks[task.id]?.learnStepID else { return nil }
        for case .learn(learnID, let card) in steps { return card }
        return nil
    }

    /// Words passed with "I know this" so far in this session.
    var knownWordCount: Int { knownLearnIDs.count }

    private var currentPart: SessionPart? { parts.first { $0.range.contains(stepIndex) } }

    /// Each part counts from its own beginning.
    var partProgress: SessionPartProgress {
        guard let part = currentPart else { return SessionPartProgress(part: .practice, current: 1, total: 1) }
        return SessionPartProgress(part: part.kind, current: stepIndex - part.range.lowerBound + 1, total: part.range.count)
    }

    /// Whether leaving now loses something: answers or cards that haven't been saved.
    var hasUnsavedProgress: Bool {
        !completedLearnIDs.isEmpty || !knownLearnIDs.isEmpty || attempts.values.contains { !$0.events.isEmpty }
    }

    var firstTryCount: Int {
        attempts.values.filter(\.isRightFirstTime).count
    }

    var isWeakPractice: Bool { lastRequest?.mode == .weakWordsPractice }
    var isSpeakingPractice: Bool { lastRequest?.mode == .speakingPractice }
    var isDaily: Bool { lastRequest?.mode == .daily }
    var isReviewOnly: Bool { lastRequest?.reviewOnly == true }
    var practiceFilter: PracticeFilter? { lastRequest?.filter }
    /// Random, Weak and Speaking end with "Practice again", which plans the same request anew.
    var canPracticeAgain: Bool { lastRequest.map { [.randomPractice, .weakWordsPractice, .speakingPractice].contains($0.mode) } ?? false }

    /// What the results screen shows for `summary`, the summary in `.finished`.
    func result(for summary: CommitSummary) -> PracticeResult {
        PracticeResult(mode: lastRequest?.mode ?? .daily, summary: summary)
    }
    /// A denied microphone empties a speaking plan, and only Settings can fix that.
    var canRecord: Bool { recorder.canRecord }

    // MARK: Lifecycle

    func start(_ mode: SessionMode, challengeID: String? = nil) async {
        guard stage == .idle else { return }
        await begin(Request(mode: mode, challengeID: challengeID))
    }

    /// A daily session of due reviews only: no new words and no Journey slot.
    func startReviewOnly() async {
        guard stage == .idle else { return }
        await begin(Request(mode: .daily, reviewOnly: true))
    }

    /// Random practice from `filter` (nil is every learned word).
    func startPractice(filter: PracticeFilter? = nil) async {
        guard stage == .idle else { return }
        await begin(Request(mode: .randomPractice, filter: filter))
    }

    /// From the results of a Random, Weak or Speaking session: a new session with the same source.
    func practiceAgain() async {
        guard case .finished = stage, canPracticeAgain, let request = lastRequest else { return }
        close()
        await begin(request)
    }

    private func begin(_ request: Request) async {
        lastRequest = request
        pendingReviewSummary = nil
        if let scoringForSession { recordingScoring = scoringForSession() }
        await plan(request)
    }

    /// The shell reads this once the session screen is gone.
    func consumeFollowUp() -> FollowUp? {
        defer { followUp = nil }
        return followUp
    }

    func retry() async {
        switch stage {
        case .failed(.planning):
            guard let lastRequest else { return }
            await plan(lastRequest)
        case .failed(.commit):
            stage = .committing
            await save()
        default:
            break
        }
    }

    func startPart() {
        guard case .opening = stage else { return }
        isCountingFinishedPart = false
        stage = .running
    }

    /// The count is complete: one quiet cue, deliberately not the right-answer one, as some words may have been missed.
    func finishedPartCounted() {
        guard case .opening(let opening) = stage, opening.finished != nil else { return }
        haptics.selectionChanged()
        sounds.playCue(Self.partDoneCue)
    }

    /// The count has played, was skipped or isn't shown (reduced motion, VoiceOver): the screen rests on the next part.
    func endFinishedPartCount() {
        isCountingFinishedPart = false
    }

    private static let partDoneCue = "part_done"

    /// Opens the current part, or starts it straight away when there is nothing to list.
    private func openPart(after finished: FinishedPart?) {
        guard let opening = currentPart.flatMap({
            PartOpening($0, after: finished, steps: steps, reviewWords: reviewWords)
        }) else {
            stage = .running
            return
        }
        isCountingFinishedPart = finished?.words.isEmpty == false
        if finished != nil { sounds.prepareCues([Self.partDoneCue]) }
        stage = .opening(opening)
    }

    private func finishedPart(_ part: SessionPart) -> FinishedPart {
        guard part.kind != .review else { return FinishedPart(kind: .review, words: reviewWords.map(\.lemma)) }
        var finished = FinishedPart(kind: part.kind)
        for case .learn(let id, let card) in steps[part.range] {
            if knownLearnIDs.contains(id) {
                finished.knownCount += 1
            } else if completedLearnIDs.contains(id) {
                finished.words.append(card.word)
            }
        }
        return finished
    }

    /// Plays bundled tasks with no backend. Ends through `onSandboxEnd` instead of committing.
    func startSandbox(_ tasks: [PracticeTask]) {
        guard stage == .idle, !tasks.isEmpty else { return }
        isSandbox = true
        sessionID = "sandbox"
        steps = tasks.map { .practice(phase: .randomPractice, task: $0) }
        stepIndex = 0
        completedLearnIDs = []
        commitBody = nil
        attempts = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, TaskAttempt(task: $0, phase: .randomPractice)) })
        resetStepState()
        stage = .running
        let steps = steps
        Task { await preloadAudio(for: steps) }
    }

    /// Nothing is written: words stay unlearned until a session commits.
    /// `followUp` is where the learner asked to go next (choose topics, practise).
    func close(followUp: FollowUp? = nil) {
        audio.stop()
        recorder.cancel()
        steps = []
        reviewWords = []
        attempts = [:]
        stepIndex = 0
        completedLearnIDs = []
        knownChecks = [:]
        skippedTaskIDs = []
        knownLearnIDs = []
        isCountingFinishedPart = false
        self.followUp = followUp
        sessionID = nil
        commitBody = nil
        isSaving = false
        isSaved = false
        isFinishing = false
        saveOutcome = nil
        isSandbox = false
        // A chain left halfway has no results screen; its review must not show up under the next session.
        pendingReviewSummary = nil
        loadFeedback = nil
        serverAsksLoad = false
        resetStepState()
        stage = .idle
        sessionToken = UUID()
    }

    /// Sends the learner's rating of the finished Daily; returns the answer the server kept (the first one sent).
    @discardableResult
    func rateSession(_ load: SessionLoad) async throws -> SessionLoad {
        guard let feedback = loadFeedback else { return load }
        let kept = try await api.sendSessionFeedback(sessionID: feedback.sessionID, load: load)
        if loadFeedback?.sessionID == feedback.sessionID { loadFeedback?.answer = kept }
        return kept
    }

    /// Auto mode only: the learner can always rate it; the chips show only when the server asks.
    private func offerLoadFeedback() {
        guard isDaily, !isSandbox, let sessionID, let context = loadContextForSession?() else { return }
        loadFeedback = SessionLoadFeedback(sessionID: sessionID, asks: serverAsksLoad, context: context)
    }

    func advance() {
        guard stage == .running, !isFinishing, let step = currentStep else { return }
        switch step {
        case .learn(let id, _):
            completedLearnIDs.insert(id)
        case .practice(_, let task):
            guard attempts[task.id]?.isFinished == true else { return }
        }
        moveForward()
    }

    /// "Continue" on the offered card: the word is learned from it, and the check is never answered.
    func declineKnownCheck() {
        guard stage == .running, case .practice(.knownCheck, let task)? = currentStep,
              let learnID = knownChecks[task.id]?.learnStepID else { return }
        skippedTaskIDs.insert(task.id)
        completedLearnIDs.insert(learnID)
        moveForward()
    }

    /// "I know this meaning": no recall; the learn step goes out in `knownLearnSteps`, its card and own tasks are skipped.
    func markKnown() {
        guard stage == .running, case .practice(.knownCheck, let task)? = currentStep,
              let check = knownChecks[task.id] else { return }
        knownLearnIDs.insert(check.learnStepID)
        skippedTaskIDs.insert(task.id)
        skippedTaskIDs.formUnion(check.skippableTaskIDs)
        moveForward()
    }

    private func isSkipped(_ step: PlanStep) -> Bool {
        switch step {
        case .learn(let id, _): knownLearnIDs.contains(id) || completedLearnIDs.contains(id)
        case .practice(_, let task): skippedTaskIDs.contains(task.id)
        }
    }

    private var nextStepIndex: Int? {
        steps.indices.first { $0 > stepIndex && !isSkipped(steps[$0]) }
    }

    /// Every step is done and only "Continue" is left: the session is being saved, or already is.
    var isFullyAnswered: Bool {
        stage == .running && !isSandbox && currentAttempt?.isFinished == true && nextStepIndex == nil
    }

    private func moveForward() {
        audio.stop()
        // The last step stays on screen while the save is waited for, so its state is kept.
        guard let next = nextStepIndex else { return isSandbox ? endSandbox() : leaveLastStep() }
        resetStepState()
        let finished = currentPart
        stepIndex = next
        if let finished, currentPart != finished { openPart(after: finishedPart(finished)) }
    }

    private func endSandbox() {
        resetStepState()
        onSandboxEnd?()
    }

    // MARK: Answers

    func submitOption(_ id: Int) { score { $0.submitOption(id) } }
    func submitText(_ text: String) { score { $0.submitText(text) } }
    func submitTiles() { score { $0.submitTiles() } }

    func submitRepair(edits: [Int: String]) {
        score { $0.submitRepair(edits: edits) }
    }

    func submitPair(leftID: Int, rightID: Int) {
        score { $0.submitPair(leftID: leftID, rightID: rightID) }
    }

    func tapTile(_ id: Int) { update(click: true) { $0.tapTile(id) } }
    func removeTile(_ id: Int) { update(click: true) { $0.removeTile(id) } }
    func moveTile(_ id: Int, to index: Int) { update(click: true) { $0.moveTile(id, to: index) } }
    func useHint() { update { $0.useHint() } }
    func reveal() { update { $0.reveal() } }
    func tryAgain() { mutate { $0.tryAgain() } }

    // MARK: Audio

    func playPromptAudio() async {
        guard let attempt = currentAttempt, case .audio(let clip)? = attempt.task.prompt else { return }
        let succeeded = await audio.play(clip.url)
        attempts[attempt.task.id]?.recordAudioPlayback(succeeded: succeeded)
        if currentAttempt?.task.id == attempt.task.id {
            audioFailed = !succeeded
        }
    }

    func playClip(_ clip: AudioClip) {
        Task { _ = await audio.play(clip.url) }
    }

    // MARK: Recording

    func startRecording() async {
        guard !isFinishing, recording != .recording, !isStartingRecording, currentAttempt?.canRecordAgain == true else { return }
        isStartingRecording = true
        defer { isStartingRecording = false }
        let taskID = currentAttempt?.task.id
        audio.stop()
        guard await recorder.requestAccess() else {
            recording = .blocked(reason: UnavailableReason.micDenied)
            return
        }
        if canTranscribe == nil {
            canTranscribe = transcriptTarget != nil ? await transcriber.requestAccess() : false
        }
        if mustScoreOnDevice, canTranscribe != true {
            // Nothing could check the take; don't ask the learner to read for nothing.
            recording = .blocked(reason: UnavailableReason.onDeviceUnavailable)
            return
        }
        do {
            try await recorder.start()
            // The learner may have left the task meanwhile; don't leave the mic running behind them.
            guard currentAttempt?.task.id == taskID else {
                recorder.cancel()
                return
            }
            recording = .recording
        } catch is CancellationError {
            // Stopped or cancelled while the audio hardware was starting; nothing failed.
        } catch {
            recording = .blocked(reason: UnavailableReason.recorderFailed)
        }
    }

    func inputLevel() -> Double {
        recording == .recording ? recorder.inputLevel() : 0
    }

    func stopRecording() async {
        guard recording == .recording else { return }
        guard let captured = recorder.stop() else {
            recording = .blocked(reason: UnavailableReason.recorderFailed)
            return
        }
        pendingAudio = captured
        if canTranscribe == true, let transcriptTarget {
            await assessOnDevice(against: transcriptTarget)
        } else if mustScoreOnDevice {
            recording = .blocked(reason: UnavailableReason.onDeviceUnavailable)
        } else {
            await upload()
        }
    }

    /// The free tier, or Premium out of scoring minutes, outside the Lab: a take is checked on the device or not at all.
    private var mustScoreOnDevice: Bool { recordingScoring.neverUploads && !isSandbox }

    /// A free learner's take: checked on the device, with no pronunciation score. Drives the Premium hint.
    var isFreeSpeaking: Bool { recordingScoring == .onDeviceOnly && !isSandbox }

    /// When a Premium learner's scoring minutes come back, while they are used up (`.distantFuture` if unknown).
    var speechQuotaResetsAt: Date? {
        guard !isSandbox, case .quotaUsedUp(let resetsAt) = recordingScoring else { return nil }
        return resetsAt ?? .distantFuture
    }

    func retryUpload() async {
        await upload()
    }

    /// Leaves a take's result for the mic. The take stays the one to commit until a new one replaces it.
    func retryRecording() {
        guard !isFinishing, case .assessed = recording, currentAttempt?.canRecordAgain == true else { return }
        recording = .idle
    }

    /// Ends the task with the last assessment. An invalid one still counts as this task's attempt.
    func acceptRecording() {
        guard !isFinishing else { return }
        if let latestReceiptID {
            mutate { $0.finishRecording(receiptID: latestReceiptID) }
        } else if currentAttempt?.hasTranscripts == true {
            mutate { $0.finishTranscribed() }
        } else {
            let reason: String
            switch recording {
            case .blocked(let blocked): reason = blocked
            case .uploadFailed: reason = UnavailableReason.speechUnavailable
            default: reason = UnavailableReason.skipped
            }
            mutate { $0.markRecordingUnavailable(reason: reason) }
        }
        advance()
    }

    /// The current take is checked by the device's transcript, not scored by the backend (no score to show).
    var scoresOnDevice: Bool { canTranscribe == true && transcriptTarget != nil }

    private var transcriptTarget: String? {
        guard recordingScoring != .backend, case .recording(let accepted)? = currentAttempt?.task.body else { return nil }
        return accepted.first
    }

    private func assessOnDevice(against target: String) async {
        guard let pendingAudio, let taskID = currentAttempt?.task.id else { return }
        recording = .uploading
        let candidates = await transcriber.transcribe(pendingAudio)
        guard currentAttempt?.task.id == taskID else { return }
        let assessment = TranscriptMatcher.assess(candidates, target: target)
        mutate { $0.recordTranscript(assessment.heard ?? "", passed: assessment.passed == true) }
        recording = .assessed(assessment)
        assessmentFeedback(passed: assessment.passed == true)
    }

    /// Every way a take gets scored ends with the same cue as an answered task.
    private func assessmentFeedback(passed: Bool) {
        if passed {
            haptics.success()
            sounds.playCorrect()
        } else {
            haptics.error()
            sounds.playWrong()
        }
    }

    private func upload() async {
        guard let pendingAudio, let sessionID, let taskID = currentAttempt?.task.id else { return }
        recording = .uploading
        if isSandbox {
            // No speech scoring in the Lab; any take counts as a pass so the flow can be tried end to end.
            latestReceiptID = "sandbox"
            mutate { $0.countAssessment(passed: true) }
            recording = .assessed(RecordingAssessment(assessmentReceiptId: "sandbox", validity: "valid", passed: true, accuracyScore: nil))
            assessmentFeedback(passed: true)
            return
        }
        do {
            let assessment = try await api.assessRecording(sessionID: sessionID, taskID: taskID, audio: pendingAudio)
            guard currentAttempt?.task.id == taskID else { return }
            latestReceiptID = assessment.assessmentReceiptId
            mutate { $0.countAssessment(passed: assessment.passed == true) }
            recording = .assessed(assessment)
            assessmentFeedback(passed: assessment.passed == true)
        } catch {
            guard currentAttempt?.task.id == taskID else { return }
            let failure = error.asAPIError
            if Self.endsSession(failure) {
                stage = .failed(.sessionLost(String(localized: "This session is no longer available. Start a new one to keep going.", bundle: .appLanguage)))
            } else if failure.code == "PREMIUM_REQUIRED" {
                // Premium lapsed mid-session: score this and later takes on the device instead.
                await fallBackToDevice(.onDeviceOnly, taskID: taskID)
            } else if failure.code == "SPEECH_QUOTA_EXCEEDED" {
                let allowance = SpeechAllowance(failure)
                onSpeechQuotaUsedUp?(allowance)
                await fallBackToDevice(.quotaUsedUp(resetsAt: allowance?.resetsAt), taskID: taskID)
            } else if failure.isRetryable || failure.code == "PAYLOAD_TOO_LARGE" {
                recording = .uploadFailed
            } else {
                recording = .blocked(reason: UnavailableReason.assessmentFailed)
            }
        }
    }

    private func fallBackToDevice(_ scoring: RecordingScoring, taskID: String) async {
        recordingScoring = scoring
        // A task whose earlier take has a receipt keeps it: its events can't mix receipts and transcripts.
        if latestReceiptID == nil, transcriptTarget != nil, await transcriber.requestAccess(),
           let transcriptTarget, currentAttempt?.task.id == taskID {
            canTranscribe = true
            await assessOnDevice(against: transcriptTarget)
        } else {
            recording = .blocked(reason: UnavailableReason.onDeviceUnavailable)
        }
    }

    // MARK: Private

    /// The longest a session waits for its audio before showing the first step; clips still loading keep going.
    private static let audioPreloadLimit: Duration = .seconds(6)

    /// Every clip the plan can play (new words' Learn cards and audio prompts), fetched before the session starts.
    private func preloadAudio(for steps: [PlanStep]) async {
        let urls = steps.compactMap { step -> URL? in
            switch step {
            case .learn(_, let card):
                return card.audio?.url
            case .practice(_, let task):
                guard case .audio(let clip)? = task.prompt else { return nil }
                return clip.url
            }
        }
        guard !urls.isEmpty else { return }
        let audio = audio
        let download = Task { await audio.preload(urls) }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await download.value }
            group.addTask { try? await Task.sleep(for: Self.audioPreloadLimit) }
            await group.next()
            group.cancelAll()
        }
    }

    private func plan(_ request: Request) async {
        stage = .planning
        serverAsksLoad = false
        scopeEvents = nil
        effort = nil
        wordMilestone = nil
        do {
            let plan = try await api.planSession(planRequest(request))
            guard stage == .planning else { return }
            newWords = plan.newWords
            guard let id = plan.sessionID, !plan.steps.isEmpty else {
                stage = .empty
                return
            }
            async let preloaded: Void = preloadAudio(for: plan.steps)
            let reviewWords = await loadReviewWords(for: plan)
            await preloaded
            guard stage == .planning else { return }
            load(plan, id: id, reviewWords: reviewWords)
            openPart(after: nil)
        } catch let error as APIError where error.code == "NOT_FOUND" {
            // `checkpointChallenge` answers 404 when no challenge is open.
            if stage == .planning { stage = .empty }
        } catch {
            if stage == .planning { stage = .failed(.planning(error.asAPIError.userMessage)) }
        }
    }

    private var capabilities: PlanRequest.Capabilities {
        PlanRequest.Capabilities(audioPlayback: audio.canPlay, microphone: recorder.canRecord)
    }

    private func planRequest(_ request: Request) -> PlanRequest {
        let isDaily = request.mode == .daily
        return PlanRequest(
            mode: request.mode,
            capabilities: capabilities,
            challengeId: request.challengeID,
            reviewOnly: isDaily && request.reviewOnly ? true : nil,
            knownCheck: isDaily && !request.reviewOnly ? true : nil,
            filter: request.filter
        )
    }

    private func load(_ plan: SessionPlan, id: String, reviewWords: [ReviewWord] = []) {
        sessionID = id
        self.reviewWords = reviewWords
        steps = plan.steps
        stepIndex = 0
        completedLearnIDs = []
        knownChecks = plan.knownChecks
        skippedTaskIDs = []
        knownLearnIDs = []
        commitBody = nil
        isSaved = false
        attempts = [:]
        for case .practice(let phase, let task) in plan.steps {
            attempts[task.id] = TaskAttempt(task: task, phase: phase)
        }
        resetStepState()
    }

    /// The opening screen is only informational, so a failed lookup goes straight to practice.
    /// A current backend names the reviewed words with their topic; an older one leaves the library guess.
    private func loadReviewWords(for plan: SessionPlan) async -> [ReviewWord] {
        guard plan.steps.contains(where: \.isDueReview) else { return [] }
        if let planned = plan.reviewWords {
            var seen = Set<String>()
            return planned.filter { seen.insert($0.wordId).inserted }.map {
                ReviewWord(id: $0.wordId, lemma: $0.lemma, dueAt: .now, topic: $0.sourceTopic?.name)
            }
        }
        guard let words = try? await api.allWords() else { return [] }
        return ReviewWord.due(in: words, on: .now)
    }

    /// Sends the session while the learner is still on its last answer, so the results are usually there by "Continue".
    /// Nothing on screen changes until `leaveLastStep`.
    private func startSaving() {
        guard !isSaving, saveOutcome == nil else { return }
        isSaving = true
        Task { await save() }
    }

    /// Sends the commit and keeps how it ended for whoever is waiting: the last step, the results or the saving screen.
    private func save() async {
        let token = sessionToken
        guard let sessionID else { return }
        isSaving = true
        let outcome = await commit(sessionID: sessionID, token: token)
        // Closed meanwhile: the session is gone from the screen and nothing here may touch the next one.
        guard token == sessionToken else { return }
        isSaving = false
        saveOutcome = outcome
        if stage == .committing || isFinishing { showOutcome() }
    }

    private func commit(sessionID: String, token: UUID) async -> SaveOutcome {
        let response: CommitResponse
        do {
            let body = try commitBody ?? JSONEncoder().encode(makeCommitBody())
            commitBody = body
            response = try await api.commitSession(sessionID: sessionID, body: body)
        } catch {
            let error = error.asAPIError
            // Already committed with other data: the saved result is the one that stands.
            guard error.code == "SESSION_PAYLOAD_CONFLICT",
                  let saved = try? await api.commitStatus(sessionID: sessionID).response
            else { return .failed(Self.commitFailure(error)) }
            response = saved
        }
        guard token == sessionToken else { return .ended(response.summary) }
        isSaved = true
        record(response)
        if let next = await planNewWords() { return .continues(response.summary, next) }
        return .ended(response.summary)
    }

    /// "Continue" on the last step: the results at once if the commit has answered, else once it does.
    private func leaveLastStep() {
        if case .failed(.commit)? = saveOutcome { saveOutcome = nil }
        guard saveOutcome == nil else { return showOutcome() }
        isFinishing = true
        startSaving()
    }

    private func showOutcome() {
        guard let outcome = saveOutcome else { return }
        saveOutcome = nil
        isFinishing = false
        switch outcome {
        case .ended(let summary):
            finish(summary)
        case .continues(let summary, let plan):
            guard let id = plan.sessionID else { return finish(summary) }
            pendingReviewSummary = summary.review
            newWords = plan.newWords
            // Read before `load` clears the words that were reviewed.
            let review = currentPart.map(finishedPart) ?? FinishedPart(kind: .review)
            load(plan, id: id)
            openPart(after: review)
        case .failed(let failure):
            stage = .failed(failure)
        }
    }

    private func makeCommitBody() -> CommitBody {
        let results = steps.compactMap { step -> TaskResult? in
            guard case .practice(_, let task) = step, !skippedTaskIDs.contains(task.id) else { return nil }
            return attempts[task.id]?.result
        }
        let learnIDs = steps.compactMap { step -> String? in
            guard case .learn(let id, _) = step else { return nil }
            return id
        }
        let known = learnIDs.filter(knownLearnIDs.contains)
        return CommitBody(
            learnStepsCompleted: learnIDs.filter(completedLearnIDs.contains),
            knownLearnSteps: known.isEmpty ? nil : known,
            taskResults: results
        )
    }

    private static func commitFailure(_ error: APIError) -> Failure {
        if error.isRetryable { return .commit(error.userMessage) }
        if endsSession(error) || error.code == "SESSION_PAYLOAD_CONFLICT" {
            return .sessionLost(String(localized: "This session is no longer available. Start a new one to keep going.", bundle: .appLanguage))
        }
        return .sessionLost(error.userMessage)
    }

    private func record(_ response: CommitResponse) {
        onCommitted?()
        serverAsksLoad = response.loadFeedback?.ask == true
        scopeEvents = response.scopeEvents
        wordMilestone = response.wordMilestone ?? wordMilestone
        guard let lp = response.lp else { return }
        var total = effort ?? SessionEffort()
        total.add(lp: lp, tier: response.tier)
        effort = total
    }

    private func finish(_ summary: CommitSummary) {
        // A daily chain: the review came with the first commit, the new words with this one.
        var merged = summary
        if let pendingReviewSummary { merged.review = pendingReviewSummary }
        pendingReviewSummary = nil
        offerLoadFeedback()
        haptics.success()
        stage = .finished(merged)
        onSessionFinished?()
    }

    /// A daily session goes straight from review to new words, even when the plan held only review.
    /// Only when the plan held back nothing: any `withheldReason` means asking again would loop on the same answer.
    private var mayContinueToNewWords: Bool {
        guard let request = lastRequest else { return false }
        return request.mode == .daily && !request.reviewOnly && newWords?.withheldReason == nil && steps.allSatisfy(\.isDueReview)
    }

    /// The review is already saved; if this plan fails or is more review, the session just ends.
    private func planNewWords() async -> SessionPlan? {
        guard mayContinueToNewWords, let request = lastRequest,
              let plan = try? await api.planSession(planRequest(request)),
              plan.sessionID != nil, plan.steps.first?.isDueReview == false
        else { return nil }
        // Not waited for: the part's opening screen gives the clips time, and a clip that isn't there yet loads when played.
        Task { await preloadAudio(for: plan.steps) }
        return plan
    }

    private static func endsSession(_ error: APIError) -> Bool {
        ["SESSION_STALE", "SESSION_EXPIRED", "SESSION_NOT_OWNED", "TASK_DATA_INVALID"].contains(error.code)
    }

    private func resetStepState() {
        recording = .idle
        pendingAudio = nil
        latestReceiptID = nil
        canTranscribe = nil
        audioFailed = false
    }

    private static func milliseconds(_ duration: Duration) -> Int {
        let components = duration.components
        return max(Int(components.seconds) * 1000 + Int(components.attoseconds / 1_000_000_000_000_000), 0)
    }

    @discardableResult
    private func mutate<Result>(_ body: (inout TaskAttempt) -> Result) -> Result? {
        guard stage == .running, !isFinishing, let id = currentAttempt?.task.id, attempts[id] != nil else { return nil }
        attempts[id]!.elapsedMs = stepShownAt.map { Self.milliseconds(now() - $0) }
        let result = body(&attempts[id]!)
        if isFullyAnswered { startSaving() }
        return result
    }

    /// Feedback for picking an answer in a task view. Buttons outside the answer area stay silent.
    func answerPicked() {
        haptics.selectionChanged()
        sounds.playClick()
    }

    private func update(click: Bool = false, _ body: (inout TaskAttempt) -> Void) {
        let before = currentAttempt?.events.count
        mutate(body)
        guard currentAttempt?.events.count != before else { return }
        if click { answerPicked() } else { haptics.selectionChanged() }
    }

    private func score(_ body: (inout TaskAttempt) -> Bool?) {
        switch mutate(body) ?? nil {
        case true?:
            haptics.success()
            sounds.playCorrect()
        case false?:
            haptics.error()
            sounds.playWrong()
        default: break
        }
    }
}

// MARK: - Content reports

extension PracticeSessionStore {
    /// What the flag in the header reports right now; nil where reporting is off (Practice Lab, checkpoint challenge)
    /// or while the mic is busy. Captured once when the sheet opens, so a later step never changes it.
    var contentReportTarget: ContentReportTarget? {
        guard !isSandbox, let sessionID, lastRequest?.mode != .checkpointChallenge,
              let step = currentStep else { return nil }
        switch step {
        case .learn(let id, let card):
            return Self.learnTarget(sessionID: sessionID, learnStepID: id, card: card)
        case .practice(.knownCheck, let task):
            // The check step shows its word's Learn card, so a report is about that card.
            guard let learnID = knownChecks[task.id]?.learnStepID, let card = knownCheckOffer else { return nil }
            return Self.learnTarget(sessionID: sessionID, learnStepID: learnID, card: card)
        case .practice(_, let task):
            let attempt = attempts[task.id]
            let canAppeal = attempt?.canAppealAnswer ?? false
            return ContentReportTarget(
                context: .practiceTask(sessionID: sessionID, taskID: task.id, excerpt: canAppeal ? attempt?.reportExcerpt : nil),
                subtitle: task.question,
                reasons: ContentReportTarget.taskReasons(
                    canAppeal: canAppeal,
                    hasAudio: task.template == .recording || task.prompt?.isAudio == true
                ),
                isRecording: task.template == .recording
            )
        }
    }

    /// The flag is shown but off while recording or uploading: the sheet must never open over a live mic.
    var canOpenContentReport: Bool {
        switch recording {
        case .recording, .uploading: false
        default: true
        }
    }

    private static func learnTarget(sessionID: String, learnStepID: String, card: LearnCard) -> ContentReportTarget {
        ContentReportTarget(
            context: .learnCard(sessionID: sessionID, learnStepID: learnStepID),
            subtitle: card.word,
            reasons: ContentReportTarget.meaningReasons(
                hasDefinition: !(card.definition ?? "").isEmpty,
                hasExample: !(card.examples ?? []).isEmpty,
                hasAudio: card.audio != nil
            )
        )
    }
}
