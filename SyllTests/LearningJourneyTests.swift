import XCTest
@testable import Syll

@MainActor
final class LearningJourneyTests: XCTestCase {
    // Wednesday 2026-11-25 in the learner's zone: Monday and Wednesday studied, Thursday on ahead.
    static let json = #"""
    {"asOf":"2026-11-25T04:00:00.000Z","timezone":"Asia/Ho_Chi_Minh","historyAvailableFrom":"2026-08-01","historyComplete":true,
     "week":{"startDate":"2026-11-23","endDateExclusive":"2026-11-30","newWords":7,"completedSessions":3,"activeDays":2,"weeklySessionGoal":3,"recentWords":[{"wordId":"w1","lemma":"resilient"},{"wordId":"w2","lemma":"thrive"}],
       "days":[{"date":"2026-11-23","completed":true,"completedSessions":2,"newWords":5},
               {"date":"2026-11-24","completed":false,"completedSessions":0,"newWords":0},
               {"date":"2026-11-25","completed":true,"completedSessions":1,"newWords":2},
               {"date":"2026-11-26","completed":null,"completedSessions":null,"newWords":null},
               {"date":"2026-11-27","completed":null,"completedSessions":null,"newWords":null},
               {"date":"2026-11-28","completed":null,"completedSessions":null,"newWords":null},
               {"date":"2026-11-29","completed":null,"completedSessions":null,"newWords":null}]},
     "period":{"kind":"week","startDate":"2026-11-23","endDateExclusive":"2026-11-30","bucketGranularity":"day",
       "wordsAtStart":241,"wordsAtEnd":248,"newWords":7,"activeDays":2,"completedSessions":3,"reviewedMeanings":12,
       "points":[{"date":"2026-11-23","cumulativeWords":246},{"date":"2026-11-24","cumulativeWords":246},{"date":"2026-11-25","cumulativeWords":248}]}}
    """#

    static func journey() throws -> LearningJourney {
        try APIClient.decoder.decode(LearningJourney.self, from: Data(json.utf8))
    }

    func testDecodesTheWeekAndTellsTodayFromTheDaysAhead() throws {
        let week = try Self.journey().week
        XCTAssertEqual(week.today?.date, "2026-11-25")
        XCTAssertEqual(week.studiedDays.map(\.date), ["2026-11-23", "2026-11-25"])
        XCTAssertFalse(week.goalReached, "three sessions over two days is 2/3 study days")
        XCTAssertEqual(week.recentWords?.map(\.lemma), ["resilient", "thrive"])
        XCTAssertEqual(week.otherNewWords, 5)
        XCTAssertTrue(week.days[3].isFuture)
    }

    func testStudiedTodayIsTheLearnersLocalDayNotTheLastLoadedOne() throws {
        let journey = try Self.journey()
        let iso = ISO8601DateFormatter()
        // 2026-11-25 07:00 in Ho Chi Minh (UTC+7): Wednesday, studied.
        XCTAssertTrue(journey.hasStudied(on: try XCTUnwrap(iso.date(from: "2026-11-25T00:00:00Z"))))
        // 2026-11-24 23:00 UTC is already Wednesday there.
        XCTAssertTrue(journey.hasStudied(on: try XCTUnwrap(iso.date(from: "2026-11-24T23:00:00Z"))))
        // Tuesday was a day off.
        XCTAssertFalse(journey.hasStudied(on: try XCTUnwrap(iso.date(from: "2026-11-24T05:00:00Z"))))
        // Past midnight the summary still ends on Wednesday: Thursday isn't studied yet.
        XCTAssertFalse(journey.hasStudied(on: try XCTUnwrap(iso.date(from: "2026-11-25T18:00:00Z"))))
        // Outside the week loaded: unknown, so not studied.
        XCTAssertFalse(journey.hasStudied(on: try XCTUnwrap(iso.date(from: "2026-12-02T05:00:00Z"))))
    }

    func testTheGoalCountsStudyDaysNotSessions() throws {
        let json = Self.json.replacingOccurrences(of: #""weeklySessionGoal":3"#, with: #""weeklySessionGoal":2"#)
        XCTAssertTrue(try APIClient.decoder.decode(LearningJourney.self, from: Data(json.utf8)).week.goalReached)
    }

    func testWithoutTopicsFromAnOlderBackendTheBreakdownIsNil() throws {
        XCTAssertNil(try Self.journey().period.newWordsByTopic)
    }

    func testDecodesNewWordsByTopic() throws {
        let json = Self.json.replacingOccurrences(of: #""reviewedMeanings":12,"#, with: #"""
        "reviewedMeanings":12,"newWordsByTopic":[
          {"topicId":"t-travel","title":"Travel","iosIcon":"airplane","color":"#3E68DB","count":5,"recentLemmas":["itinerary","layover","customs"],"finishedInPeriod":true},
          {"topicId":null,"title":null,"iosIcon":null,"count":2,"recentLemmas":["serendipity","thrive"],"finishedInPeriod":false},
          {"topicId":"t-food","title":"Food","count":1}],
        """#)
        let topics = try XCTUnwrap(try APIClient.decoder.decode(LearningJourney.self, from: Data(json.utf8)).period.newWordsByTopic)
        XCTAssertEqual(topics.map(\.key), ["t-travel", "none", "t-food"])
        XCTAssertTrue(topics[0].finishedInPeriod)
        XCTAssertEqual(topics[0].colorHex, 0x3E68DB)
        XCTAssertTrue(topics[1].isOwnWords)
        XCTAssertEqual(topics[2].recentLemmas, [], "missing fields fall back")
        XCTAssertFalse(topics[2].finishedInPeriod)
        XCTAssertNil(topics[2].colorHex)
    }

    func testTopicColourFallsBackForOwnWordsAndBadValues() {
        let topic = { (id: String?, color: String?) in TopicNewWords(topicId: id, title: nil, iosIcon: nil, color: color, count: 1) }
        XCTAssertEqual(topic("t", "#22387D").colorHex, 0x22387D)
        XCTAssertNil(topic("t", "22387D").colorHex)
        XCTAssertNil(topic("t", "#22387G").colorHex)
        XCTAssertNil(topic("t", "#+2387D").colorHex)
        XCTAssertNil(topic(nil, "#22387D").colorHex, "own words are always Ink 300")
    }

    func testDecodesTheActivityHighlights() throws {
        let json = Self.json.replacingOccurrences(of: #""reviewedMeanings":12,"#, with: #"""
        "reviewedMeanings":12,"reviewedWords":9,"studySessions":2,"peakDay":{"date":"2026-11-23","sessions":2},"typicalDaySessions":1,"goalWeeks":{"reached":0,"total":0},
        """#)
        let period = try APIClient.decoder.decode(LearningJourney.self, from: Data(json.utf8)).period
        XCTAssertEqual(period.reviewedWords, 9)
        XCTAssertEqual(period.studySessions, 2)
        XCTAssertEqual(period.peakDay, .init(date: "2026-11-23", sessions: 2))
        XCTAssertEqual(period.typicalDaySessions, 1)
        XCTAssertEqual(period.goalWeeks, .init(reached: 0, total: 0))
        let older = try Self.journey().period
        XCTAssertNil(older.reviewedWords, "an older backend sends none: the row is left out")
        XCTAssertNil(older.peakDay)
        XCTAssertNil(older.goalWeeks)
    }

    func testTheWeekHasOneBarPerDayAndNoneAhead() throws {
        let bars = JourneyBar.make(try Self.journey().period, kind: .week)
        XCTAssertEqual(bars.count, 7)
        XCTAssertEqual(bars.map(\.words), [5, 0, 2, nil, nil, nil, nil], "241 at the start, 246 on Monday, 248 on Wednesday")
        XCTAssertEqual(bars.map(\.isCurrent), [false, false, true, false, false, false, false])
    }

    func testTheScaleUsesRoundWholeSteps() {
        XCTAssertEqual(JourneyScale.ticks(max: 0), [0])
        XCTAssertEqual(JourneyScale.ticks(max: 1), [0, 1])
        XCTAssertEqual(JourneyScale.ticks(max: 3), [0, 1, 2, 3])
        XCTAssertEqual(JourneyScale.ticks(max: 5), [0, 2, 4, 6])
        XCTAssertEqual(JourneyScale.ticks(max: 40), [0, 10, 20, 30, 40])
        XCTAssertEqual(JourneyScale.ticks(max: 310), [0, 100, 200, 300, 400])
        XCTAssertEqual(JourneyScale.ticks(max: 12_345), [0, 5_000, 10_000, 15_000])
    }

    func testTheMonthHasOneBarPerWeek() throws {
        // November 2026 starts on a Sunday: weeks 1, 2–8, 9–15, 16–22, 23–29, 30; today is the 25th.
        let json = #"""
        {"kind":"month","startDate":"2026-11-01","endDateExclusive":"2026-12-01","bucketGranularity":"day",
         "wordsAtStart":100,"wordsAtEnd":130,"newWords":30,"activeDays":3,"completedSessions":3,"reviewedMeanings":0,
         "points":[{"date":"2026-11-01","cumulativeWords":104},{"date":"2026-11-10","cumulativeWords":120},{"date":"2026-11-25","cumulativeWords":130}]}
        """#
        let period = try APIClient.decoder.decode(LearningJourney.Period.self, from: Data(json.utf8))
        let bars = JourneyBar.make(period, kind: .month)
        XCTAssertEqual(bars.map(\.start), ["2026-11-01", "2026-11-02", "2026-11-09", "2026-11-16", "2026-11-23", "2026-11-30"])
        XCTAssertEqual(bars.map(\.words), [4, 0, 16, 0, 10, nil])
        XCTAssertEqual(bars.firstIndex { $0.isCurrent }, 4)
        XCTAssertEqual(bars.reduce(0) { $0 + ($1.words ?? 0) }, period.newWords)
    }

    func testAllLabelsOnlyEachYearsFirstBarWhenThereAreMany() throws {
        let points = (0..<12).map { quarter -> String in
            let year = 2024 + quarter / 4, month = (quarter % 4) * 3 + 3
            let day = [3: 31, 6: 30, 9: 30, 12: 31][month]!
            return #"{"date":"\#(year)-\#(String(format: "%02d", month))-\#(day)","cumulativeWords":\#((quarter + 1) * 10)}"#
        }.joined(separator: ",")
        let json = #"{"kind":"all","startDate":"2024-01-01","endDateExclusive":"2027-01-01","bucketGranularity":"quarter","wordsAtStart":0,"wordsAtEnd":120,"newWords":120,"points":[\#(points)]}"#
        let bars = JourneyBar.make(try APIClient.decoder.decode(LearningJourney.Period.self, from: Data(json.utf8)), kind: .all)
        XCTAssertEqual(bars.count, 12)
        XCTAssertEqual(bars.map(\.words), Array(repeating: 10, count: 12))
        XCTAssertEqual(bars.map(\.label), ["2024", "", "", "", "2025", "", "", "", "2026", "", "", ""])
        XCTAssertTrue(bars.last!.isCurrent)
    }

    func testAllDropsAYearLabelThatWouldTouchTheNextOne() throws {
        // December 2025 to December 2026, one bar per month: "2025" would sit right beside "2026".
        let ends = ["2025-12-31", "2026-01-31", "2026-02-28", "2026-03-31", "2026-04-30", "2026-05-31", "2026-06-30",
                    "2026-07-31", "2026-08-31", "2026-09-30", "2026-10-31", "2026-11-30", "2026-12-13"]
        let points = ends.enumerated().map { #"{"date":"\#($1)","cumulativeWords":\#(($0 + 1) * 10)}"# }.joined(separator: ",")
        let json = #"{"kind":"all","startDate":"2025-12-14","endDateExclusive":"2026-12-14","bucketGranularity":"month","wordsAtStart":0,"wordsAtEnd":130,"newWords":130,"points":[\#(points)]}"#
        let bars = JourneyBar.make(try APIClient.decoder.decode(LearningJourney.Period.self, from: Data(json.utf8)), kind: .all)
        XCTAssertEqual(bars.map(\.label), ["", "2026"] + Array(repeating: "", count: 11))
    }

    func testWordsGroupByWeekInAMonthAndByMonthInAll() {
        let word = { (id: String, day: String) in JourneyWord(wordId: id, lemma: id, meaningTexts: [], learnedOn: day) }
        let words = [word("a", "2026-11-26"), word("b", "2026-11-23"), word("c", "2026-11-22"), word("d", "2026-10-31")]
        XCTAssertEqual(JourneyWordGroup.make(words, kind: .month).map(\.start), ["2026-11-23", "2026-11-16", "2026-10-26"])
        XCTAssertEqual(JourneyWordGroup.make(words, kind: .month).map { $0.words.map(\.wordId) }, [["a", "b"], ["c"], ["d"]])
        XCTAssertEqual(JourneyWordGroup.make(words, kind: .all).map(\.start), ["2026-11-01", "2026-10-01"])
        XCTAssertEqual(JourneyWordGroup.make(words, kind: .week).count, 4)
    }

    func testTheWholePeriodsWordsAskForNoTopic() async {
        let api = StubVocabAPI()
        api.journeyWordPages = [JourneyWordsPage(total: 1, items: [JourneyWord(wordId: "a", lemma: "a", meaningTexts: [], learnedOn: "2026-11-26")])]
        let store = LearningJourneyStore(api: api)
        await store.loadTopicWords(.month, topic: nil)
        XCTAssertEqual(store.topicWords[.init(period: .month, topic: nil)]?.map(\.wordId), ["a"])
        XCTAssertNil(api.journeyWordRequests.first?.topic ?? nil)
    }

    func testTopicIconsAreDarkenedAQuarter() {
        XCTAssertEqual(JourneyTopicStyle.darkened(0xFFB800), 0xBF8A00)
        XCTAssertEqual(JourneyTopicStyle.darkened(0x000000), 0x000000)
    }

    func testMeaningsJoinWithADotAndKeepTheirCommas() throws {
        let page = try APIClient.decoder.decode(JourneyWordsPage.self, from: Data(#"""
        {"total":2,"items":[
          {"wordId":"a","lemma":"in","meaningTexts":["trong, ở trong","bằng"],"learnedOn":"2026-11-26"},
          {"wordId":"b","lemma":"clarify","meaningTexts":[],"learnedOn":"2026-11-24"}]}
        """#.utf8))
        XCTAssertEqual(page.items[0].glossary, "trong, ở trong · bằng")
        XCTAssertEqual(page.items[1].glossary, "")
    }

    func testTopicWordsPageByTopicAndPeriod() async throws {
        let api = StubVocabAPI()
        let word = { (id: String) in JourneyWord(wordId: id, lemma: id, meaningTexts: [], learnedOn: "2026-11-26") }
        api.journeyWordPages = [
            JourneyWordsPage(total: 3, items: [word("a"), word("b")]),
            JourneyWordsPage(total: 3, items: [word("c")]),
        ]
        let store = LearningJourneyStore(api: api)
        await store.loadTopicWords(.month, topic: "t-travel")
        await store.loadTopicWords(.month, topic: "t-travel", more: true)
        let key = LearningJourneyStore.TopicWordsKey(period: .month, topic: "t-travel")
        XCTAssertEqual(store.topicWords[key]?.map(\.wordId), ["a", "b", "c"])
        XCTAssertEqual(api.journeyWordRequests.map { $0.offset }, [0, 2])
        XCTAssertEqual(api.journeyWordRequests.map { $0.topic }, ["t-travel", "t-travel"])
        XCTAssertEqual(api.journeyWordRequests.map { $0.limit }, [LearningJourneyStore.wordPage, LearningJourneyStore.wordPage])
        await store.loadTopicWords(.month, topic: "t-travel", more: true)
        XCTAssertEqual(api.journeyWordRequests.count, 2, "nothing left to load")
        await store.loadTopicWords(.month, topic: "t-travel")
        XCTAssertEqual(api.journeyWordRequests.count, 2, "a loaded topic isn't asked for again unless forced")

        XCTAssertNil(store.topicWords[.init(period: .week, topic: "t-travel")], "each period keeps its own pages")
        XCTAssertNil(store.topicWords[.init(period: .month, topic: TopicNewWords.ownWordsKey)])
    }

    func testAFailedPageKeepsTheLoadedWords() async throws {
        let api = StubVocabAPI()
        api.journeyWordPages = [JourneyWordsPage(total: 3, items: [JourneyWord(wordId: "a", lemma: "a", meaningTexts: [], learnedOn: "2026-11-26")])]
        let store = LearningJourneyStore(api: api)
        let key = LearningJourneyStore.TopicWordsKey(period: .all, topic: "none")
        await store.loadTopicWords(.all, topic: "none")
        await store.loadTopicWords(.all, topic: "none", more: true)
        XCTAssertEqual(store.topicWords[key]?.map(\.wordId), ["a"])
        guard case .failed = store.topicWordLoads[key] else { return XCTFail("expected a failed load") }
        store.reset()
        XCTAssertTrue(store.topicWords.isEmpty)
    }

    func testAGoallessWeekIsNeverReached() throws {
        let json = Self.json.replacingOccurrences(of: #""weeklySessionGoal":3"#, with: #""weeklySessionGoal":null"#)
        let week = try APIClient.decoder.decode(LearningJourney.self, from: Data(json.utf8)).week
        XCTAssertNil(week.weeklySessionGoal)
        XCTAssertFalse(week.goalReached)
    }

    func testANewLearnerHasNoHistory() throws {
        let json = Self.json.replacingOccurrences(of: #""historyAvailableFrom":"2026-08-01""#, with: #""historyAvailableFrom":null"#)
        XCTAssertFalse(try APIClient.decoder.decode(LearningJourney.self, from: Data(json.utf8)).hasHistory)
    }

    func testKeepsTheLastSummaryWhenARefreshFails() async throws {
        let api = StubVocabAPI()
        api.journeyResults[.week] = .success(try Self.journey())
        let store = LearningJourneyStore(api: api)
        await store.refreshSummary()
        XCTAssertNotNil(store.summary)

        api.journeyResults[.week] = .failure(.transport)
        await store.refreshSummary(force: true)
        XCTAssertNotNil(store.summary, "a failed refresh must not blank the card")
        guard case .failed = store.summaryLoad else { return XCTFail("expected a failed load") }
    }

    func testAFreshSummaryIsNotReloaded() async throws {
        let api = StubVocabAPI()
        api.journeyResults[.week] = .success(try Self.journey())
        let store = LearningJourneyStore(api: api)
        await store.refreshSummary()
        await store.refreshSummary()
        XCTAssertEqual(api.journeyPeriodsRequested, [.week])
        await store.refreshSummary(force: true)
        XCTAssertEqual(api.journeyPeriodsRequested, [.week, .week])
    }

    func testACommitMakesAFreshPeriodReloadButKeepsItOnScreen() async throws {
        let api = StubVocabAPI()
        api.journeyResults[.month] = .success(try Self.journey())
        let store = LearningJourneyStore(api: api)
        await store.load(.month)
        await store.load(.month)
        XCTAssertEqual(api.journeyPeriodsRequested, [.month])
        store.invalidate()
        XCTAssertNotNil(store.periods[.month])
        await store.load(.month)
        XCTAssertEqual(api.journeyPeriodsRequested, [.month, .month])
    }

    func testResetDropsEverythingForTheNextAccount() async throws {
        let api = StubVocabAPI()
        api.journeyResults[.month] = .success(try Self.journey())
        let store = LearningJourneyStore(api: api)
        await store.load(.month)
        XCTAssertNotNil(store.periods[.month])
        store.reset()
        XCTAssertNil(store.summary)
        XCTAssertTrue(store.periods.isEmpty)
    }
}

@MainActor
final class ContentReportTests: XCTestCase {
    private let target = ContentReportTarget(
        context: .practiceTask(sessionID: "s1", taskID: "t1", excerpt: ReportAttemptExcerpt(submittedText: "resilient")),
        subtitle: nil,
        reasons: ContentReportTarget.taskReasons(canAppeal: true, hasAudio: false)
    )

    private func json(_ request: ContentReportRequest) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(request)) as! [String: Any]
    }

    func testOnlyTheAppealCarriesTheAnswer() throws {
        let appeal = ContentReportRequest(clientReportId: "k", source: .practiceTask, reason: .answerShouldBeAccepted, context: target.context, note: nil)
        let context = try json(appeal)["context"] as! [String: Any]
        XCTAssertEqual(context["taskId"] as? String, "t1")
        XCTAssertEqual((context["attemptExcerpt"] as? [String: Any])?["submittedText"] as? String, "resilient")

        let question = ContentReportRequest(clientReportId: "k", source: .practiceTask, reason: .incorrectQuestion, context: target.context, note: nil)
        XCTAssertNil((try json(question)["context"] as! [String: Any])["attemptExcerpt"])
    }

    func testReasonsFollowWhatTheContentHas() {
        XCTAssertEqual(ContentReportTarget.meaningReasons(hasDefinition: false, hasExample: true, hasAudio: false),
                       [.incorrectMeaning, .incorrectExample, .other])
        XCTAssertFalse(ContentReportTarget.taskReasons(canAppeal: false, hasAudio: true).contains(.answerShouldBeAccepted))
        XCTAssertEqual(ContentReportTarget.taskReasons(canAppeal: true, hasAudio: true).last, .other)
    }

    func testARetryReusesTheKeyAndAnAnswerSpendsIt() async {
        let api = StubVocabAPI()
        var ids = ["k1", "k2", "k3"]
        let store = ContentReportStore(api: api, makeID: { ids.removeFirst() })
        api.contentReportResults = [.failure(.transport), .success(ContentReportReceipt(reportId: "r", duplicate: false))]

        let first = await store.submit(target, reason: .incorrectQuestion, note: " typo ")
        XCTAssertFalse(first)
        let second = await store.submit(target, reason: .incorrectQuestion, note: "typo")
        XCTAssertTrue(second)
        XCTAssertEqual(api.contentReports.map(\.clientReportId), ["k1", "k1"])
        XCTAssertEqual(api.contentReports.last?.note, "typo")

        _ = await store.submit(target, reason: .incorrectQuestion, note: "typo")
        XCTAssertEqual(api.contentReports.last?.clientReportId, "k3", "a new send after success is a new report")
    }

    func testAChangedReportGetsANewKey() async {
        let api = StubVocabAPI()
        var ids = ["k1", "k2"]
        let store = ContentReportStore(api: api, makeID: { ids.removeFirst() })
        api.contentReportResults = [.failure(.transport)]
        _ = await store.submit(target, reason: .incorrectQuestion, note: "")
        _ = await store.submit(target, reason: .incorrectMeaning, note: "")
        XCTAssertEqual(api.contentReports.map(\.clientReportId), ["k1", "k2"])
    }

    func testAnOwnEditIsExplained() async {
        let api = StubVocabAPI()
        let store = ContentReportStore(api: api)
        api.contentReportResults = [.failure(.server(status: 422, code: "REPORT_TARGET_OVERRIDDEN", message: "", retryable: false, requestID: nil))]
        let sent = await store.submit(target, reason: .incorrectMeaning, note: "")
        XCTAssertFalse(sent)
        XCTAssertEqual(store.phase, .failed(ContentReportStore.message(for: .server(status: 422, code: "REPORT_TARGET_OVERRIDDEN", message: "", retryable: false, requestID: nil))))
    }

    func testAJudgedWrongAnswerCanBeAppealed() {
        var attempt = TaskAttempt(task: PracticeFixtures.typing(), phase: .dueReview)
        XCTAssertFalse(attempt.canAppealAnswer, "no appeal before an answer")
        _ = attempt.submitText("clarifyy")
        XCTAssertTrue(attempt.canAppealAnswer)
        XCTAssertEqual(attempt.reportExcerpt?.submittedText, "clarifyy")

        var solved = TaskAttempt(task: PracticeFixtures.typing(), phase: .dueReview)
        _ = solved.submitText("clarify")
        XCTAssertFalse(solved.canAppealAnswer, "an accepted answer has nothing to appeal")
    }
}
