import XCTest
@testable import Syll

@MainActor
final class PlacementTestStoreTests: XCTestCase {
    private let api = StubVocabAPI()

    /// Option "a" is the right one.
    private func question(_ id: String, _ level: CEFRLevel) -> PlacementQuestion {
        PlacementQuestion(
            id: id,
            prompt: .init(text: "word-\(id)"),
            question: "?",
            level: level,
            correctOptionId: "\(id)-a",
            options: [.init(id: "\(id)-a", text: "a"), .init(id: "\(id)-b", text: "b")]
        )
    }

    private func level(_ level: CEFRLevel) -> [PlacementQuestion] {
        (1...4).map { question("\(level.rawValue)-\($0)", level) }
    }

    private func makeStore() -> PlacementTestStore {
        PlacementTestStore(api: api, haptics: NoOpFeedback())
    }

    private func startedStore(savesLevel: Bool = true, levels: [CEFRLevel] = [.a1, .a2, .b1]) async -> PlacementTestStore {
        api.placementQuestions = .success(levels.flatMap(level))
        let store = makeStore()
        await store.start(savesLevel: savesLevel).value
        return store
    }

    private func answer(_ store: PlacementTestStore, _ answers: [Bool]) async {
        for isRight in answers {
            guard let question = store.currentQuestion else { return }
            store.select(isRight ? question.correctOptionId : "\(question.id)-b")
            await store.confirmAnswer()
        }
    }

    private func finished(_ level: CEFRLevel, _ correct: Int, of total: Int) -> PlacementTestStore.Stage {
        .finished(PlacementResult(proficiencyLevel: level, correctCount: correct, totalCount: total))
    }

    func testDecodesTheTestWithItsAnswerKey() throws {
        let json = """
        {"minCorrectRatio":0.75,"questions":[{"id":"q1","template":"select","variant":"gloss",
         "prompt":{"type":"text","text":"clarify"},"question":"Từ này có nghĩa là gì?","level":"B2",
         "correctOptionId":"0190-a","options":[{"id":"0190-a","text":"làm rõ"},{"id":"0190-b","text":"x"}]}]}
        """
        let test = try APIClient.decoder.decode(PlacementTest.self, from: Data(json.utf8))
        XCTAssertEqual(test.minCorrectRatio, 0.75)
        XCTAssertEqual(test.questions.first?.level, .b2)
        XCTAssertEqual(test.questions.first?.correctOptionId, "0190-a")
        XCTAssertEqual(test.questions.first?.options.map(\.id), ["0190-a", "0190-b"])
    }

    func testStartShowsLoadingRightAway() {
        let store = makeStore()
        store.start()
        XCTAssertEqual(store.stage, .loading)
    }

    func testNoQuestionsMeansNoContent() async {
        let store = makeStore()
        await store.start().value
        XCTAssertEqual(store.stage, .noContent)
    }

    func testLoadFailureIsReported() async {
        api.placementQuestions = .failure(.transport)
        let store = makeStore()
        await store.start().value
        XCTAssertEqual(store.stage, .loadFailed(APIError.transport.userMessage))
    }

    func testRetryingAFailedLoadInOnboardingStaysOnThePublicRoute() async {
        api.placementQuestions = .failure(.transport)
        let store = makeStore()
        await store.start(savesLevel: false).value
        api.placementQuestions = .success(level(.a1))
        await store.retryLoad().value
        XCTAssertEqual(store.stage, .answering)
        XCTAssertEqual(api.publicPlacementCalls, 2)
        await answer(store, [false, false])
        XCTAssertTrue(api.levelUpdates.isEmpty)
    }

    func testCannotConfirmWithoutAChoice() async {
        let store = await startedStore()
        await store.confirmAnswer()
        XCTAssertEqual(store.index, 0)
        XCTAssertEqual(store.stage, .answering)
    }

    func testASecondConfirmDoesNotAnswerTheNextQuestion() async {
        let store = await startedStore()
        store.select("A1-1-a")
        await store.confirmAnswer()
        await store.confirmAnswer()
        XCTAssertEqual(store.index, 1)
        XCTAssertNil(store.selectedOptionID)
    }

    func testTheSecondMissInALevelEndsTheTest() async {
        let store = await startedStore()
        await answer(store, [true, true, true, true])
        await answer(store, [false])
        XCTAssertEqual(store.stage, .answering)
        await answer(store, [false])
        XCTAssertEqual(store.stage, finished(.a1, 4, of: 6))
    }

    func testOneMissStillPassesALevel() async {
        let store = await startedStore()
        await answer(store, [true, true, true, false])
        await answer(store, [false, false])
        XCTAssertEqual(store.stage, finished(.a1, 3, of: 6))
    }

    func testSkippingCountsAsAMiss() async {
        let store = await startedStore()
        store.select("A1-1-a")
        await store.skipQuestion()
        XCTAssertNil(store.selectedOptionID)
        await store.skipQuestion()
        XCTAssertEqual(store.stage, finished(.a1, 0, of: 2))
    }

    func testPassingEveryLevelGivesTheTopOne() async {
        let store = await startedStore()
        await answer(store, Array(repeating: true, count: 12))
        XCTAssertEqual(store.stage, finished(.b1, 12, of: 12))
        XCTAssertEqual(api.levelUpdates, [.b1])
    }

    func testFinishingTellsTheAppALevelWasSaved() async {
        let store = await startedStore()
        var notified = false
        store.onPlaced = { notified = true }
        await answer(store, [false, false])
        XCTAssertTrue(notified)
    }

    func testAFailedSaveCanBeRetried() async {
        api.levelError = .transport
        let store = await startedStore()
        await answer(store, [false, false])
        XCTAssertEqual(store.stage, .saveFailed(APIError.transport.userMessage, canRetry: true))
        api.levelError = nil
        await store.retrySave()
        XCTAssertEqual(store.stage, finished(.a1, 0, of: 2))
        XCTAssertEqual(api.levelUpdates, [.a1])
    }

    func testARejectedSaveCannotBeRetried() async {
        api.levelError = .server(status: 400, code: "VALIDATION_FAILED", message: "No", retryable: false, requestID: nil)
        let store = await startedStore()
        await answer(store, [false, false])
        XCTAssertEqual(store.stage, .saveFailed("No", canRetry: false))
        api.levelError = nil
        await store.retrySave()
        XCTAssertTrue(api.levelUpdates.isEmpty)
    }

    func testRetakingStartsFresh() async {
        let store = await startedStore()
        await answer(store, [true, true, true, true, false, false])
        await store.start().value
        XCTAssertEqual(store.index, 0)
        await answer(store, [false, false])
        XCTAssertEqual(store.stage, finished(.a1, 0, of: 2))
    }

    func testAnAnswerForACancelledTestIsIgnored() async {
        api.placementQuestions = .success(level(.a1))
        let store = makeStore()
        let release = AsyncStream<Void>.makeStream()
        api.onPlacementTest = {
            for await _ in release.stream { break }
        }
        let load = store.start()
        store.cancel()
        release.continuation.yield()
        await load.value
        XCTAssertEqual(store.stage, .loading)
        XCTAssertTrue(store.questions.isEmpty)
    }

    func testOnboardingRunsOnThePublicRouteAndSavesNothing() async {
        var placed = false
        let store = await startedStore(savesLevel: false)
        store.onPlaced = { placed = true }
        await answer(store, [false, false])
        XCTAssertEqual(store.stage, finished(.a1, 0, of: 2))
        XCTAssertEqual(api.publicPlacementCalls, 1)
        XCTAssertTrue(api.levelUpdates.isEmpty)
        XCTAssertFalse(placed, "Nothing was saved, so nothing has to catch up")
    }
}
