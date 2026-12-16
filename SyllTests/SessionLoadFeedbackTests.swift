import XCTest
@testable import Syll

/// Rating a Daily's load: the server's ask, what the answers say, and the store's flow.
@MainActor
final class SessionLoadFeedbackTests: XCTestCase {
    private let ten = SessionLoadContext(minutes: 10, loadFactor: 1)

    func testDecodesTheServersAsk() throws {
        let json = #"{"sessionId":"s1","summary":{"newWordGoalSlots":1,"reviewedMeanings":0,"practiceTasks":1},"loadFeedback":{"ask":true,"reason":"overrun"}}"#
        let response = try APIClient.decoder.decode(CommitResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.loadFeedback, LoadAsk(ask: true, reason: "overrun"))
        let older = #"{"sessionId":"s1","summary":{"newWordGoalSlots":1,"reviewedMeanings":0,"practiceTasks":1}}"#
        XCTAssertNil(try APIClient.decoder.decode(CommitResponse.self, from: Data(older.utf8)).loadFeedback)
    }

    // MARK: What the answers say

    func testOutcomesSayWhatChanges() {
        let fresh = SessionLoadFeedback(sessionID: "s", asks: false, context: ten)
        XCTAssertEqual(fresh.outcome(of: .heavy), "Noted. Your next session will be shorter.")
        XCTAssertEqual(fresh.outcome(of: .light), "Noted. Your next session stays about 10 minutes, as you chose.")
        let shortened = SessionLoadFeedback(sessionID: "s", asks: false, context: SessionLoadContext(minutes: 10, loadFactor: 0.7))
        XCTAssertEqual(shortened.outcome(of: .light), "Noted. Your next session will be a little longer.")
        let shortest = SessionLoadFeedback(sessionID: "s", asks: false, context: SessionLoadContext(minutes: 10, loadFactor: 0.5))
        XCTAssertEqual(shortest.outcome(of: .heavy), "Noted. Sessions are as short as they go; for shorter ones, pick 5 minutes in Profile.")
        let fiveShortest = SessionLoadFeedback(sessionID: "s", asks: false, context: SessionLoadContext(minutes: 5, loadFactor: 0.5))
        XCTAssertEqual(fiveShortest.outcome(of: .heavy), "Noted. Sessions are as short as they go.")
    }

    // MARK: The store

    private let api = StubVocabAPI()

    private func finishDaily(context: SessionLoadContext? = SessionLoadContext(minutes: 10, loadFactor: 1),
                             ask: LoadAsk? = nil) async -> PracticeSessionStore {
        api.plan = .success(SessionPlan(sessionID: "s1", mode: .daily, steps: [
            .learn(id: "l1", card: PracticeFixtures.card),
            .practice(phase: .newPractice, task: PracticeFixtures.choice()),
        ]))
        api.commitResults = [.success(CommitResponse(sessionId: "s1", summary: CommitSummary(newWordGoalSlots: 1, reviewedMeanings: 0, practiceTasks: 1),
                                                     loadFeedback: ask))]
        let store = PracticeSessionStore(api: api, audio: SilentAudioClips(), recorder: StubRecorder(), haptics: NoOpFeedback(),
                                         transcriber: StubTranscriber())
        store.loadContextForSession = { context }
        await store.start(.daily)
        store.startPart()
        store.advance()
        store.submitOption(3)
        store.advance()
        for _ in 0..<1000 { if case .finished = store.stage { break }; await Task.yield() }
        return store
    }

    func testAFinishedDailyCanBeRatedOnce() async throws {
        let store = await finishDaily()
        let feedback = try XCTUnwrap(store.loadFeedback)
        XCTAssertEqual(feedback.sessionID, "s1")
        XCTAssertFalse(feedback.asks, "Without the server's ask only the learner's own way in shows")

        api.feedbackResult = .success(.heavy)
        let kept = try await store.rateSession(.light)
        XCTAssertEqual(kept, .heavy, "The server keeps the first answer")
        XCTAssertEqual(store.loadFeedback?.answer, .heavy)
        XCTAssertEqual(api.feedbacks.map { $0.sessionID }, ["s1"])

        store.close()
        XCTAssertNil(store.loadFeedback)
    }

    func testTheServersAskShowsTheChips() async {
        let store = await finishDaily(ask: LoadAsk(ask: true, reason: "calibration"))
        XCTAssertEqual(store.loadFeedback?.asks, true)
    }

    func testFixedModeOffersNoRating() async {
        let store = await finishDaily(context: nil)
        XCTAssertNil(store.loadFeedback)
    }
}
