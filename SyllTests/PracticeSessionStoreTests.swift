import XCTest
@testable import Syll

@MainActor
final class PracticeSessionStoreTests: XCTestCase {
    private let summary = CommitSummary(newWordGoalSlots: 1, reviewedMeanings: 0, practiceTasks: 2)
    private lazy var committed = CommitResponse(sessionId: "s1", summary: summary)
    private let api = StubVocabAPI()
    private let recorder = StubRecorder()
    private let transcriber = StubTranscriber()

    private func makeStore(steps: [PlanStep], scoring: RecordingScoring = .backend,
                           sounds: SoundEffectsPlaying = SilentSoundEffects()) -> PracticeSessionStore {
        api.plan = .success(SessionPlan(sessionID: "s1", mode: .daily, steps: steps))
        return PracticeSessionStore(api: api, audio: SilentAudioClips(), recorder: recorder, haptics: NoOpFeedback(), sounds: sounds, recordingScoring: scoring, transcriber: transcriber)
    }

    private func waitForStage(_ store: PracticeSessionStore, where matches: (PracticeSessionStore.Stage) -> Bool) async {
        for _ in 0..<1000 where !matches(store.stage) {
            await Task.yield()
        }
    }

    private func runToCommit(_ store: PracticeSessionStore) async {
        await store.start(.daily)
        store.startPart()
        store.advance()
        store.submitOption(3)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
    }

    private let learnAndChoice: [PlanStep] = [
        .learn(id: "l1", card: PracticeFixtures.card),
        .practice(phase: .newPractice, task: PracticeFixtures.choice()),
    ]

    func testEmptyPlanHasNoSession() async {
        let store = makeStore(steps: [])
        api.plan = .success(SessionPlan(sessionID: nil, mode: .daily, steps: []))
        await store.start(.daily)
        XCTAssertEqual(store.stage, .empty)
    }

    func testDueReviewListsWordsUntilTheLearnerContinues() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        api.library = [
            PracticeFixtures.word("later", nextReviewAt: .distantFuture),
            PracticeFixtures.word("clarify", nextReviewAt: .distantPast),
        ]
        await store.start(.daily)
        guard case .opening(let opening) = store.stage else {
            return XCTFail("Expected the review's opening, got \(store.stage)")
        }
        XCTAssertNil(opening.finished)
        XCTAssertEqual(opening.groups.map(\.kind), [.review])
        XCTAssertEqual(opening.groups[0].words.map(\.text), ["clarify"])
        XCTAssertFalse(store.hasUnsavedProgress)

        store.submitOption(3)
        XCTAssertEqual(store.currentAttempt?.submitCount, 0)

        store.startPart()
        XCTAssertEqual(store.stage, .running)
    }

    func testReviewAndNewWordsCountProgressSeparately() async {
        let store = makeStore(steps: [
            .practice(phase: .dueReview, task: PracticeFixtures.choice(id: "r1")),
            .practice(phase: .dueReview, task: PracticeFixtures.choice(id: "r2")),
            .learn(id: "l1", card: PracticeFixtures.card),
            .practice(phase: .newPractice, task: PracticeFixtures.choice(id: "n1")),
            .practice(phase: .newPractice, task: PracticeFixtures.choice(id: "n2")),
        ])
        await store.start(.daily)
        XCTAssertEqual(store.partProgress, SessionPartProgress(part: .review, current: 1, total: 2))

        store.submitOption(3)
        store.advance()
        XCTAssertEqual(store.partProgress, SessionPartProgress(part: .review, current: 2, total: 2))

        store.submitOption(3)
        store.advance()
        assertOpening(store, [.newWords], after: .review)
        store.startPart()
        XCTAssertEqual(store.partProgress, SessionPartProgress(part: .newWords, current: 1, total: 3))

        store.advance()
        XCTAssertEqual(store.partProgress, SessionPartProgress(part: .newWords, current: 2, total: 3))
    }

    func testSessionWithoutReviewOrNewWordsIsOnePracticePart() async {
        let store = makeStore(steps: [
            .practice(phase: .randomPractice, task: PracticeFixtures.choice(id: "p1")),
            .practice(phase: .randomPractice, task: PracticeFixtures.choice(id: "p2")),
        ])
        await store.start(.daily)
        XCTAssertEqual(store.partProgress, SessionPartProgress(part: .practice, current: 1, total: 2))
    }

    func testSessionWithoutReviewOpensWithItsNewWords() async {
        let store = makeStore(steps: learnAndChoice)
        api.library = [PracticeFixtures.word("clarify", nextReviewAt: .distantPast)]
        await store.start(.daily)
        assertOpening(store, [.newWords], after: nil)
        store.startPart()
        XCTAssertEqual(store.stage, .running)
        XCTAssertEqual(store.stepIndex, 0)
    }

    func testNewMeaningsGetTheirOwnPartAfterTheNewWords() async {
        let store = makeStore(steps: learnAndChoice + meaningAndChoice)
        await store.start(.daily)
        store.startPart()
        store.advance()
        store.submitOption(3)
        store.advance()
        assertOpening(store, [.newMeanings], after: .newWords)
        XCTAssertTrue(store.hasUnsavedProgress)
        store.startPart()
        XCTAssertEqual(store.partProgress, SessionPartProgress(part: .newMeanings, current: 1, total: 3))
    }

    func testKnowingEveryNewWordStillOpensTheNewMeanings() async {
        let store = makeStore(steps: [])
        api.plan = .success(SessionPlan(
            sessionID: "s1", mode: .daily,
            steps: [.practice(phase: .knownCheck, task: PracticeFixtures.typing(id: "check"))] + learnAndChoice + meaningAndChoice,
            knownChecks: ["check": KnownCheck(learnStepID: "l1", skippableTaskIDs: ["t-choice"])]
        ))
        await store.start(.daily)
        store.startPart()
        store.markKnown()
        assertOpening(store, [.newMeanings], after: .newWords)
        guard case .opening(let opening) = store.stage else { return }
        XCTAssertEqual(opening.finished, FinishedPart(kind: .newWords, knownCount: 1))
        XCTAssertFalse(store.isCountingFinishedPart, "Nothing was learned, so there is nothing to count")
    }

    func testFinishedReviewCountsItsWordsUntilTheCountEnds() async {
        let sounds = CueRecorder()
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice(id: "r1"))] + learnAndChoice, sounds: sounds)
        api.library = [PracticeFixtures.word("clarify", nextReviewAt: .distantPast)]
        await store.start(.daily)
        XCTAssertFalse(store.isCountingFinishedPart)
        store.startPart()
        // A wrong answer still counts as reviewed.
        store.submitOption(7)
        store.tryAgain()
        store.submitOption(3)
        store.advance()
        guard case .opening(let opening) = store.stage else { return XCTFail("Expected an opening, got \(store.stage)") }
        XCTAssertEqual(opening.finished, FinishedPart(kind: .review, words: ["clarify"]))
        XCTAssertTrue(store.isCountingFinishedPart)

        store.finishedPartCounted()
        XCTAssertEqual(sounds.cues, ["part_done"])
        store.endFinishedPartCount()
        XCTAssertFalse(store.isCountingFinishedPart)
        XCTAssertEqual(store.stage, .opening(opening))
    }

    func testLearnedWordsAreCounted() async {
        let store = makeStore(steps: learnAndChoice + meaningAndChoice)
        await store.start(.daily)
        store.startPart()
        store.advance()
        store.submitOption(3)
        store.advance()
        guard case .opening(let opening) = store.stage else { return XCTFail("Expected an opening, got \(store.stage)") }
        XCTAssertEqual(opening.finished, FinishedPart(kind: .newWords, words: [PracticeFixtures.card.word]))
        XCTAssertTrue(store.isCountingFinishedPart)
    }

    /// An older backend puts the last new word and the meanings in one batch; a screen inside it would cut it in two.
    func testMixedBatchIsOnePartListingBothKinds() async {
        let store = makeStore(steps: [
            .learn(id: "l1", card: PracticeFixtures.card),
            .practice(phase: .knownCheck, task: PracticeFixtures.typing(id: "check")),
            .learn(id: "m1", card: meaningCard),
            .practice(phase: .newPractice, task: PracticeFixtures.choice()),
        ])
        await store.start(.daily)
        assertOpening(store, [.newWords, .newMeanings], after: nil)
        XCTAssertEqual(store.parts.map(\.kind), [.newWords])
    }

    private var meaningCard: LearnCard {
        LearnCard(word: "get", meaning: "trở nên", definition: nil, ipa: nil, audio: nil, examples: nil, newItemKind: .expansion)
    }

    private var meaningAndChoice: [PlanStep] {
        [.practice(phase: .knownCheck, task: PracticeFixtures.typing(id: "m-check")),
         .learn(id: "m1", card: meaningCard),
         .practice(phase: .newPractice, task: PracticeFixtures.choice(id: "m-choice"))]
    }

    private func assertOpening(_ store: PracticeSessionStore, _ kinds: [SessionPart.Kind], after finished: SessionPart.Kind?,
                               file: StaticString = #filePath, line: UInt = #line) {
        guard case .opening(let opening) = store.stage else {
            return XCTFail("Expected an opening screen, got \(store.stage)", file: file, line: line)
        }
        XCTAssertEqual(opening.groups.map(\.kind), kinds, file: file, line: line)
        XCTAssertEqual(opening.finished?.kind, finished, file: file, line: line)
    }

    func testFailedWordLookupGoesStraightToPractice() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        api.wordsError = .transport
        await store.start(.daily)
        XCTAssertEqual(store.stage, .running)
    }

    func testReviewWordsTakeTheLongestOverdueUpToTheCap() {
        let now = Date()
        let words = (1...(ReviewWord.sessionCap + 2)).map { day in
            PracticeFixtures.word("w\(day)", nextReviewAt: now.addingTimeInterval(TimeInterval(-day * 86_400)))
        }
        let due = ReviewWord.due(in: words, on: now)
        XCTAssertEqual(due.count, ReviewWord.sessionCap)
        XCTAssertEqual(due.first?.lemma, "w\(ReviewWord.sessionCap + 2)")
    }

    func testReviewWordWithTwoDueMeaningsAppearsOnce() {
        let now = Date()
        let word = PracticeFixtures.word("order", nextReviewAt: .distantPast)
        let twoMeanings = WordProgress(
            wordId: word.wordId, lemma: word.lemma, meanings: word.meanings + word.meanings
        )
        XCTAssertEqual(ReviewWord.due(in: [twoMeanings], on: now).map(\.lemma), ["order"])
    }

    func testNewWordsWaitUntilTheLearnerLeavesTheReviewEnd() async {
        let store = makeStore(steps: [
            .practice(phase: .dueReview, task: PracticeFixtures.choice()),
            .learn(id: "l1", card: PracticeFixtures.card),
        ])
        await store.start(.daily)
        store.startPart()
        store.submitOption(3)
        store.advance()
        assertOpening(store, [.newWords], after: .review)

        store.startPart()
        XCTAssertEqual(store.stage, .running)
        XCTAssertEqual(store.stepIndex, 1)
    }

    func testReviewOnlyPlanCommitsWithoutTheReviewEnd() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        api.commitResults = [.success(committed)]
        await store.start(.daily)
        store.submitOption(3)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        XCTAssertEqual(store.stage, .finished(summary))
    }

    func testReviewOnlyPlanContinuesToNewWordsAfterSaving() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        api.commitResults = [.success(committed)]
        await store.start(.daily)
        store.startPart()
        store.submitOption(3)
        api.plan = .success(SessionPlan(sessionID: "s2", mode: .daily, steps: learnAndChoice))
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }

        assertOpening(store, [.newWords], after: .review)
        XCTAssertEqual(api.commitBodies.count, 1)
        store.startPart()
        XCTAssertEqual(store.stage, .running)
        XCTAssertEqual(store.currentStep, learnAndChoice[0])
    }

    func testFailedNextPlanStillShowsTheReviewResults() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        api.commitResults = [.success(committed)]
        await store.start(.daily)
        store.submitOption(3)
        api.plan = .failure(.transport)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        XCTAssertEqual(store.stage, .finished(summary))
    }

    func testMissingCheckpointChallengeIsEmptyNotAnError() async {
        let store = makeStore(steps: [])
        api.plan = .failure(.server(status: 404, code: "NOT_FOUND", message: "", retryable: false, requestID: nil))
        await store.start(.checkpointChallenge)
        XCTAssertEqual(store.stage, .empty)
    }

    func testCapabilitiesReflectTheDevice() async {
        let store = makeStore(steps: learnAndChoice)
        recorder.canRecord = false
        await store.start(.checkpointChallenge, challengeID: "c1")
        let request = api.planRequests.first
        XCTAssertEqual(request?.capabilities, PlanRequest.Capabilities(audioPlayback: false, microphone: false))
        XCTAssertEqual(request?.challengeId, "c1")
    }

    func testRandomPracticeIsMixedPractice() async {
        let store = makeStore(steps: learnAndChoice)
        await store.startPractice()
        XCTAssertEqual(api.planRequests.first?.mode, .randomPractice)
        XCTAssertNil(api.planRequests.first?.filter)
    }

    func testRetryingAFailedRandomPlanKeepsTheSource() async {
        let store = makeStore(steps: learnAndChoice)
        api.plan = .failure(.transport)
        await store.startPractice(filter: .topics(["t1"]))
        await store.retry()
        XCTAssertEqual(api.planRequests.map(\.filter), [.topics(["t1"]), .topics(["t1"])])
    }

    func testEmptyRandomPlanEndsAtTheEmptyStage() async {
        let store = makeStore(steps: [])
        api.plan = .success(SessionPlan(sessionID: nil, mode: .randomPractice, steps: []))
        await store.startPractice()
        XCTAssertEqual(store.stage, .empty)
    }

    func testCannotAdvancePastAnUnfinishedTask() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        await store.start(.daily)
        store.advance()
        XCTAssertEqual(store.stepIndex, 0)
        XCTAssertEqual(store.stage, .running)
    }

    func testCommitIncludesLearnStepsAndEveryTask() async throws {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.success(committed)]
        await runToCommit(store)

        XCTAssertEqual(store.stage, .finished(summary))
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: api.commitBodies[0]) as? [String: Any])
        XCTAssertEqual(body["learnStepsCompleted"] as? [String], ["l1"])
        let results = try XCTUnwrap(body["taskResults"] as? [[String: Any]])
        XCTAssertEqual(results.map { $0["taskId"] as? String }, ["t-choice"])
    }

    func testCommitRetryResendsTheSameBytes() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.failure(.transport), .success(committed)]
        await runToCommit(store)
        guard case .failed(.commit) = store.stage else { return XCTFail("Expected a retryable failure") }

        await store.retry()
        XCTAssertEqual(store.stage, .finished(summary))
        XCTAssertEqual(api.commitBodies.count, 2)
        XCTAssertEqual(api.commitBodies[0], api.commitBodies[1])
    }

    /// Lets the silent save finish without leaving the last step.
    private func settle() async {
        for _ in 0..<200 { await Task.yield() }
    }

    private func answerLastTask(_ store: PracticeSessionStore) async {
        await store.start(.daily)
        store.startPart()
        store.advance()
        store.submitOption(3)
    }

    func testTheLastAnswerSavesSilentlyAndContinueShowsTheResults() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.success(committed)]
        var finished = 0
        store.onSessionFinished = { finished += 1 }
        await answerLastTask(store)
        XCTAssertFalse(store.isSaved)
        await settle()
        XCTAssertEqual(store.stage, .running, "Nothing moves until the learner continues")
        XCTAssertTrue(store.isSaved)
        XCTAssertEqual(finished, 0)

        store.advance()
        XCTAssertEqual(store.stage, .finished(summary))
        XCTAssertFalse(store.celebratesEarly)
        XCTAssertEqual(api.commitBodies.count, 1)
        XCTAssertEqual(finished, 1)
    }

    func testContinueCelebratesBeforeTheSaveAnswers() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.success(committed)]
        await answerLastTask(store)
        store.advance()
        XCTAssertEqual(store.stage, .celebrating)
        await settle()
        XCTAssertEqual(store.stage, .finished(summary))
        XCTAssertTrue(store.celebratesEarly)
        XCTAssertEqual(api.commitBodies.count, 1)
    }

    func testAFailedSilentSaveIsSentAgainOnContinue() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.failure(.transport), .success(committed)]
        await answerLastTask(store)
        await settle()
        XCTAssertEqual(store.stage, .running)
        XCTAssertFalse(store.isSaved)

        store.advance()
        await settle()
        XCTAssertEqual(store.stage, .finished(summary))
        XCTAssertEqual(api.commitBodies.count, 2)
        XCTAssertEqual(api.commitBodies[0], api.commitBodies[1])
    }

    func testPayloadConflictAdoptsTheSavedResult() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.failure(.server(status: 409, code: "SESSION_PAYLOAD_CONFLICT", message: "", retryable: false, requestID: nil))]
        api.status = CommitStatus(status: "committed", response: committed)
        await runToCommit(store)
        XCTAssertEqual(store.stage, .finished(summary))
    }

    func testExpiredSessionCannotBeRetried() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.failure(.server(status: 410, code: "SESSION_EXPIRED", message: "", retryable: false, requestID: nil))]
        await runToCommit(store)
        guard case .failed(.sessionLost) = store.stage else { return XCTFail("Expected a lost session") }
    }

    func testPassingRecordingCommitsTheLastReceipt() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())])
        api.commitResults = [.success(committed)]
        api.assessResult = .success(RecordingAssessment(assessmentReceiptId: "r1", validity: "valid", passed: false, accuracyScore: 50))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()

        api.assessResult = .success(RecordingAssessment(assessmentReceiptId: "r2", validity: "valid", passed: true, accuracyScore: 90))
        await store.startRecording()
        await store.stopRecording()
        store.acceptRecording()

        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.assessed(receiptID: "r2")])
    }

    func testRetryRecordingReturnsToTheMicOnlyWhileTriesRemain() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())], scoring: .onDevice)
        transcriber.candidates = ["apricot"]
        await store.start(.daily)
        var tries = 0
        while store.currentAttempt?.canRecordAgain == true {
            await store.startRecording()
            await store.stopRecording()
            tries += 1
            guard case .assessed = store.recording else { return XCTFail("Expected an assessment") }
            if store.currentAttempt?.canRecordAgain == true {
                store.retryRecording()
                XCTAssertEqual(store.recording, .idle)
            }
        }
        XCTAssertGreaterThan(tries, 0)

        store.retryRecording()
        guard case .assessed = store.recording else { return XCTFail("Out of tries keeps the result") }
    }

    func testOnDeviceScoringCommitsTheTranscriptWithoutUploading() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())], scoring: .onDevice)
        transcriber.candidates = ["Clarify."]
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()

        guard case .assessed(let assessment) = store.recording else { return XCTFail("Expected an assessment") }
        XCTAssertEqual(assessment.passed, true)
        store.acceptRecording()
        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.transcribed("clarify")])
        XCTAssertEqual(store.attempts["t-recording"]?.status, .recorded)
    }

    func testOnDeviceScoringFallsBackToTheBackendWithoutRecognition() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())], scoring: .onDevice)
        transcriber.hasAccess = false
        api.assessResult = .success(RecordingAssessment(assessmentReceiptId: "r1", validity: "valid", passed: true, accuracyScore: 90))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()
        store.acceptRecording()
        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.assessed(receiptID: "r1")])
    }

    func testRecordingStopsAtTheLimitAndKeepsTheLastReceipt() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording(maxRetries: 0))])
        api.commitResults = [.success(committed)]
        api.assessResult = .success(RecordingAssessment(assessmentReceiptId: "r1", validity: "invalid", passed: nil, accuracyScore: nil))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()

        await store.startRecording()
        XCTAssertNotEqual(store.recording, .recording, "A further upload would answer 422")
        store.acceptRecording()
        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.assessed(receiptID: "r1")])
    }

    func testSpeechOutageDoesNotUseATry() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording(maxRetries: 0))])
        api.assessResult = .failure(.server(status: 503, code: "SPEECH_PROVIDER_UNAVAILABLE", message: "", retryable: true, requestID: nil))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()
        XCTAssertEqual(store.currentAttempt?.canRecordAgain, true)
    }

    func testBackendLimitFallsBackToTheLastReceipt() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())])
        api.commitResults = [.success(committed)]
        api.assessResult = .success(RecordingAssessment(assessmentReceiptId: "r1", validity: "valid", passed: false, accuracyScore: 50))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()

        api.assessResult = .failure(.server(status: 422, code: "INVALID_SUBMISSION", message: "", retryable: false, requestID: nil))
        await store.startRecording()
        await store.stopRecording()
        store.acceptRecording()
        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.assessed(receiptID: "r1")])
    }

    func testDeniedMicrophoneReportsUnavailable() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())])
        api.commitResults = [.success(committed)]
        recorder.hasAccess = false
        await store.start(.daily)
        await store.startRecording()
        XCTAssertEqual(store.recording, .blocked(reason: "micPermissionDenied"))
        store.acceptRecording()
        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.unavailable(reason: "micPermissionDenied")])
    }

    func testSpeechOutageCanBeSkippedAsUnavailable() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())])
        api.commitResults = [.success(committed)]
        api.assessResult = .failure(.server(status: 503, code: "SPEECH_PROVIDER_UNAVAILABLE", message: "", retryable: true, requestID: nil))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()
        XCTAssertEqual(store.recording, .uploadFailed)
        store.acceptRecording()
        XCTAssertEqual(store.attempts["t-recording"]?.events.map(\.action), [.unavailable(reason: "speechProviderUnavailable")])
    }

    func testAssessOnAnExpiredSessionEndsIt() async {
        let store = makeStore(steps: [.practice(phase: .newPractice, task: PracticeFixtures.recording())])
        api.assessResult = .failure(.server(status: 410, code: "SESSION_EXPIRED", message: "", retryable: false, requestID: nil))
        await store.start(.daily)
        await store.startRecording()
        await store.stopRecording()
        guard case .failed(.sessionLost) = store.stage else { return XCTFail("Expected a lost session") }
    }

    func testCloseWritesNothing() async {
        let store = makeStore(steps: learnAndChoice)
        await store.start(.daily)
        store.startPart()
        store.close()
        XCTAssertEqual(store.stage, .idle)
        XCTAssertTrue(api.commitBodies.isEmpty)
    }

    // MARK: Results (Session Result Statistics)

    private let reviewed = ReviewSummary(total: 1, groups: ResultGroups([.solid: [ResultItem(meaningId: "m-review", lemma: "endure")]]))
    private let learned = NewWordSummary(total: 1, groups: ResultGroups([.smooth: [ResultItem(meaningId: "m-new", lemma: "symptom")]]))

    func testDailyChainShowsTheFirstCommitsReviewWithTheNewWords() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        let reviewCommit = CommitResponse(sessionId: "s1", summary: CommitSummary(review: reviewed, newWords: NewWordSummary()),
                                          wordMilestone: WordMilestone(words: 100))
        let newWordsCommit = CommitResponse(sessionId: "s2", summary: CommitSummary(review: ReviewSummary(), newWords: learned))
        api.commitResults = [.success(reviewCommit), .success(newWordsCommit)]
        var commits = 0
        store.onCommitted = { commits += 1 }
        await store.start(.daily)
        store.startPart()
        store.submitOption(3)
        api.plan = .success(SessionPlan(sessionID: "s2", mode: .daily, steps: learnAndChoice))
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        assertOpening(store, [.newWords], after: .review)
        XCTAssertEqual(store.pendingReviewSummary, reviewed)
        XCTAssertEqual(commits, 1, "the review is saved even if the learner leaves here")

        store.startPart()
        store.advance()
        store.submitOption(3)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }

        guard case .finished(let summary) = store.stage else { return XCTFail("Expected results, got \(store.stage)") }
        XCTAssertEqual(summary.review, reviewed)
        XCTAssertEqual(summary.newWords, learned)
        XCTAssertNil(store.pendingReviewSummary)
        XCTAssertEqual(commits, 2)
        XCTAssertEqual(store.wordMilestone, WordMilestone(words: 100), "a milestone of either commit is celebrated")
        XCTAssertEqual(store.result(for: summary).kind, .daily)
    }

    func testAChainLeftHalfwayDoesNotCarryItsReviewIntoTheNextSession() async {
        let store = makeStore(steps: [.practice(phase: .dueReview, task: PracticeFixtures.choice())])
        api.commitResults = [.success(CommitResponse(sessionId: "s1", summary: CommitSummary(review: reviewed)))]
        await store.start(.daily)
        store.startPart()
        store.submitOption(3)
        api.plan = .success(SessionPlan(sessionID: "s2", mode: .daily, steps: learnAndChoice))
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        XCTAssertEqual(store.pendingReviewSummary, reviewed)

        store.close()
        XCTAssertNil(store.pendingReviewSummary)

        let next = CommitSummary(review: ReviewSummary(), newWords: learned)
        api.commitResults = [.success(CommitResponse(sessionId: "s2", summary: next))]
        await store.start(.daily)
        store.startPart()
        store.advance()
        store.submitOption(3)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        XCTAssertEqual(store.stage, .finished(next))
    }

    func testPracticeAgainPlansTheSameSource() async {
        let store = makeStore(steps: [.practice(phase: .randomPractice, task: PracticeFixtures.choice())])
        api.plan = .success(SessionPlan(sessionID: "s1", mode: .randomPractice, steps: [.practice(phase: .randomPractice, task: PracticeFixtures.choice())]))
        api.commitResults = [.success(committed)]
        await store.startPractice(filter: .topics(["t1"]))
        store.submitOption(3)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        guard case .finished(let summary) = store.stage else { return XCTFail("Expected results, got \(store.stage)") }
        XCTAssertTrue(store.canPracticeAgain)
        XCTAssertEqual(store.result(for: summary).kind, .randomPractice)
        let firstToken = store.sessionToken

        await store.practiceAgain()
        XCTAssertEqual(store.stage, .running)
        XCTAssertNotEqual(store.sessionToken, firstToken)
        XCTAssertEqual(api.planRequests.count, 2)
        XCTAssertEqual(api.planRequests.last, api.planRequests.first)
    }

    func testSpeakingPracticeAsksForItsModeAndCanRunAgain() async {
        let store = makeStore(steps: [.practice(phase: .speakingPractice, task: PracticeFixtures.choice())])
        api.plan = .success(SessionPlan(sessionID: "s1", mode: .speakingPractice, steps: [.practice(phase: .speakingPractice, task: PracticeFixtures.choice())]))
        api.commitResults = [.success(committed)]
        await store.start(.speakingPractice)
        XCTAssertEqual(api.planRequests.first?.mode, .speakingPractice)
        XCTAssertTrue(store.isSpeakingPractice)
        store.submitOption(3)
        store.advance()
        await waitForStage(store) { ![.running, .committing, .celebrating].contains($0) }
        guard case .finished(let summary) = store.stage else { return XCTFail("Expected results, got \(store.stage)") }
        XCTAssertTrue(store.canPracticeAgain)
        XCTAssertEqual(store.result(for: summary).kind, .speakingPractice)
    }

    func testDailyHasNoPracticeAgain() async {
        let store = makeStore(steps: learnAndChoice)
        api.commitResults = [.success(committed)]
        await runToCommit(store)
        XCTAssertFalse(store.canPracticeAgain)
        await store.practiceAgain()
        XCTAssertEqual(store.stage, .finished(summary))
    }
}

@MainActor
private final class CueRecorder: SoundEffectsPlaying {
    var cues: [String] = []

    func playCorrect() {}
    func playWrong() {}
    func playClick() {}
    func prepareCues(_ names: [String]) {}
    func playCue(_ name: String) { cues.append(name) }
    func stopCue(_ name: String) {}
}
