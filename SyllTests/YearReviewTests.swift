import XCTest
@testable import Syll

/// `GET /me/year-review` (backend FRONTEND_FLOW §20) decoded and mapped to the pages.
@MainActor
final class YearReviewTests: XCTestCase {
    static let full = #"""
    {"asOf":"2027-12-05T04:00:00.000Z","timezone":"Asia/Ho_Chi_Minh","today":"2027-12-05","season":{"year":2027},
     "years":[{"year":2027,"edition":"2027","activeDays":120,"newWords":812}],
     "review":{"year":2027,"edition":"2027","complete":false,"pages":{
       "opening":{"firstStudyDay":"2027-03-14"},
       "vocabulary":{"newWords":812,"newMeanings":901,"newMeaningsOfKnownWords":89,
         "months":[{"month":"2027-01","newWords":0},{"month":"2027-02","newWords":0},{"month":"2027-03","newWords":64},
                   {"month":"2027-04","newWords":120},{"month":"2027-05","newWords":0},{"month":"2027-06","newWords":80},
                   {"month":"2027-07","newWords":90},{"month":"2027-08","newWords":100},{"month":"2027-09","newWords":110},
                   {"month":"2027-10","newWords":88},{"month":"2027-11","newWords":90},{"month":"2027-12","newWords":70}],
         "peakMonth":{"month":"2027-04","newWords":120}},
       "firstAndLatestWord":{"first":{"wordId":"a","lemma":"apple","meaningText":"quả táo","learnedOn":"2027-03-14"},
                             "latest":{"wordId":"b","lemma":"resilient","meaningText":"kiên cường","learnedOn":"2027-12-04"},"wordsBetween":810},
       "topics":{"topicCount":8,"top":[{"topicId":"t","title":"Du lịch","iosIcon":"airplane","color":"#2F9BF4","count":120}],
                 "others":{"topics":7,"words":680},"wordsWithoutTopic":12,"finished":[{"topicId":"t","title":"Du lịch","finishedOn":"2027-05-02"}]},
       "comeback":{"wordId":"c","lemma":"ambiguous","meaningText":"mơ hồ","forgottenOn":["2027-02-03","2027-04-10"],"rememberedOn":"2027-06-01"},
       "reviews":{"reviewedWords":640,"reviewedMeanings":3100,"masteredWordsNow":210},
       "rhythm":{"activeDays":120,"studySessions":150,"peakDay":{"date":"2027-03-14","sessions":4},
                 "goalWeeks":{"reached":30,"total":38},"studiedWeeks":36,"weeks":[{"weekStart":"2027-03-08","activeDays":3,"goal":3,"reached":true}]},
       "studyHours":{"sessions":150,"startHours":[0,0,0,0,0,0,5,10,10,5,5,5,5,5,5,5,5,10,20,25,20,10,0,0],
                     "dayParts":{"morning":40,"afternoon":30,"evening":85,"night":0},"topDayPart":{"dayPart":"evening","sessions":85,"percent":57},"peakStartHour":19},
       "speaking":{"practicedWords":80,"fluentWords":25,"bestEver":{"wordId":"d","lemma":"through","score":98.5}},
       "effort":{"earnedLp":9200,"bestWeek":{"weekStart":"2027-03-08","lp":640},
                 "highestTierUnlocked":{"level":4,"key":"steady_effort","unlockedOn":"2027-09-01"},
                 "bestRank":{"weekStart":"2027-05-10","rank":3,"listedCount":41}},
       "puzzle":{"piecesPlaced":60,"completedPictures":7,
                 "pictures":[{"setId":"2027","picture":3,"imageUrl":"https://example.com/3.jpg","names":{"vi":"x"},"completedOn":"2027-06-01"}]}}}}
    """#

    static let short = #"""
    {"today":"2027-12-20","season":{"year":2027},"years":[{"year":2027,"edition":"2027","activeDays":2,"newWords":1}],
     "review":{"year":2027,"edition":"2027","complete":false,"pages":{
       "opening":{"firstStudyDay":"2027-12-20"},
       "vocabulary":{"newWords":1,"newMeaningsOfKnownWords":0,"months":[{"month":"2027-12","newWords":1}],"peakMonth":{"month":"2027-12","newWords":1}},
       "firstAndLatestWord":{"first":{"wordId":"a","lemma":"apple","meaningText":"quả táo","learnedOn":"2027-12-20"},"latest":null,"wordsBetween":0},
       "topics":null,"comeback":null,"reviews":null,
       "rhythm":{"activeDays":2,"studySessions":2,"peakDay":null,"goalWeeks":null,"studiedWeeks":1,"weeks":[]},
       "studyHours":null,"speaking":null,"effort":null,"puzzle":null}}}
    """#

    private func review(_ json: String) throws -> YearReview {
        let response = try APIClient.decoder.decode(YearReviewResponse.self, from: Data(json.utf8))
        return try XCTUnwrap(response.review.flatMap(YearReview.init(wire:)))
    }

    func testAFullYearHasEveryPage() throws {
        let review = try review(Self.full)
        XCTAssertEqual(review.pages, [.cover, .words, .firstAndLatest, .topics, .comeback, .review, .rhythm, .time, .speaking,
                                      .effort, .puzzle, .share])
        XCTAssertFalse(review.isComplete)
        XCTAssertEqual(review.wordsBetween, 810)
        XCTAssertEqual(review.ownWords, 12)
        XCTAssertEqual(review.speaking?.best?.score, 99)
        XCTAssertEqual(review.effort?.tierKey, .steadyEffort)
        XCTAssertEqual(review.puzzle?.completed, 7)
        XCTAssertEqual(review.mainDayPart?.part, .evening)
        XCTAssertEqual(review.busiestHour, 19)
    }

    func testMonthsBeforeTheFirstStudyDayStayEmpty() throws {
        let review = try review(Self.full)
        XCTAssertEqual(review.monthlyWords[0], nil, "January is before 14 March")
        XCTAssertEqual(review.monthlyWords[1], nil)
        XCTAssertEqual(review.monthlyWords[2], 64)
        XCTAssertEqual(review.monthlyWords[4], 0, "a month with study and no new word is 0, not empty")
        XCTAssertEqual(review.busiestMonth, 4)
    }

    func testAShortYearIsTheShortestFlow() throws {
        let review = try review(Self.short)
        XCTAssertEqual(review.pages, [.cover, .words, .firstAndLatest, .rhythm, .share])
        XCTAssertNil(review.latest)
        XCTAssertNil(review.busiestMonth, "one month of words names no busiest month")
        XCTAssertEqual(review.lemmas, ["apple"], "without sample lemmas the weave uses the words the year names")
    }

    func testOutOfSeasonThereIsNoCard() throws {
        let json = #"{"today":"2027-06-01","season":null,"years":[{"year":2026,"edition":"2027","activeDays":3,"newWords":4}],"review":null}"#
        let response = try APIClient.decoder.decode(YearReviewResponse.self, from: Data(json.utf8))
        XCTAssertNil(response.season)
        XCTAssertNil(response.review)
        XCTAssertEqual(response.years.map(\.year), [2026])
    }

    func testAYearThatDidNotLoadKeepsItsStampFromTheAlbumFigures() throws {
        let json = #"{"year":2028,"edition":"2028","activeDays":201,"newWords":1906}"#
        let entry = try APIClient.decoder.decode(YearReviewResponse.YearEntry.self, from: Data(json.utf8))
        let stamp = YearReview(stampOf: entry)
        XCTAssertEqual(stamp.edition, .y2028)
        XCTAssertEqual(stamp.newWords, 1906)
        XCTAssertEqual(stamp.studyDays, 201)
        XCTAssertTrue(stamp.lemmas.isEmpty, "no words of the year to weave")
    }

    func testASmallYearDealsOneCardPerReviewedWord() {
        let plan = YearPile.plan(words: 9)
        XCTAssertEqual(plan.map(\.count), Array(1...9))
        XCTAssertTrue(plan.allSatisfy(\.isSlow))
        XCTAssertLessThanOrEqual(plan.last!.at - plan.first!.at, YearPile.slowSpan, "a small year still deals quickly")
    }

    func testABigYearKeepsThePileShapeAndEndsOnTheTotal() {
        for words in [1_031, 12_480] {
            let plan = YearPile.plan(words: words)
            XCTAssertEqual(plan.count, YearPile.maxCards)
            XCTAssertEqual(plan.prefix(3).map(\.count), [1, 2, 3], "the first cards are counted one by one")
            XCTAssertEqual(plan.last?.count, words)
            XCTAssertEqual(plan.map(\.count), plan.map(\.count).sorted())
            XCTAssertEqual(plan.map(\.at), plan.map(\.at).sorted())
        }
        XCTAssertTrue(YearPile.plan(words: 0).isEmpty)
    }

    func testTheCountReachesEachCardAsItLands() {
        let plan = YearPile.plan(words: 1_031)
        XCTAssertEqual(YearPile.count(at: 0, in: plan), 0)
        for card in plan {
            XCTAssertEqual(YearPile.count(at: card.at, in: plan), card.count)
        }
        XCTAssertEqual(YearPile.count(at: .infinity, in: plan), 1_031)
    }
}
