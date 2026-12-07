import SwiftUI

/// Fixtures for Settings → Year in Review: a full year, a learner who started in late November, a very large year, and
/// the 2028 sample issue. The live year comes from `GET /me/year-review` (`YearReviewStore`).
extension YearReview {
    enum Sample: CaseIterable, Identifiable {
        case full, little, huge, edition2028

        var id: Self { self }

        var title: LocalizedStringKey {
            switch self {
            case .full: "2027 · Full year"
            case .little: "2027 · Little data"
            case .huge: "2027 · Lots of data"
            case .edition2028: "2028 · Sample issue"
            }
        }

        var review: YearReview {
            switch self {
            case .full: .full2027
            case .little: .little2027
            case .huge: .huge2027
            case .edition2028: .sample2028
            }
        }
    }

    private static func day(_ day: Int, _ month: Int, _ year: Int = 2027) -> Date {
        YearDay.date(year: year, month: month, day: day)
    }

    private static let lemmaPool = ["itinerary", "layover", "customs", "souvenir", "deadline", "salary", "recipe", "harvest",
                                    "resilient", "ambiguous", "commute", "invoice", "fragile", "thrive", "meticulous", "genuine",
                                    "remedy", "sincere", "venture", "abundant", "compromise", "curious", "diligent", "embrace",
                                    "frugal", "gratitude", "hesitate", "journey", "landmark", "negotiate", "outcome", "patience",
                                    "quarrel", "rehearse", "scenery", "tolerate", "urgent", "vivid", "wander", "yearn"]

    private static let topics2027: [Topic] = [
        Topic(title: "Du lịch", words: 214, color: .markEveryday, systemImage: "airplane"),
        Topic(title: "Công việc", words: 188, color: .markBusiness, systemImage: "briefcase"),
        Topic(title: "Ẩm thực", words: 141, color: .markTOEIC, systemImage: "fork.knife"),
        Topic(title: "Sức khoẻ", words: 120, color: .markIELTS, systemImage: "heart"),
        Topic(title: "Mua sắm", words: 96, color: .sun500, systemImage: "cart"),
        Topic(title: "Cảm xúc", words: 88, color: .green400, systemImage: "face.smiling"),
    ]

    private static let hours: [Int] = [1, 0, 0, 0, 0, 1, 4, 8, 6, 3, 2, 3, 5, 4, 2, 2, 3, 6, 9, 12, 16, 20, 24, 10]

    /// Crops of the bundled demo painting, as the Practice Lab's puzzle sets use it.
    private static let demoPictures: [PuzzleArt] = [
        PuzzleSet.Crop(x: 0, y: 0, side: 1), PuzzleSet.Crop(x: 0.03, y: 0.58, side: 0.36),
        PuzzleSet.Crop(x: 0.6, y: 0.48, side: 0.26), PuzzleSet.Crop(x: 0.34, y: 0.68, side: 0.32),
        PuzzleSet.Crop(x: 0.54, y: 0.04, side: 0.45),
    ].map { .demo($0) }

    /// `count` pictures from the five demo crops.
    private static func pictures(_ count: Int) -> [PuzzleArt] { (0..<count).map { demoPictures[$0 % demoPictures.count] } }

    static let full2027 = YearReview(
        year: 2027, edition: .y2027, period: YearPeriod(year: 2027), firstDay: day(14, 3), newWords: 1248, extraMeanings: 154,
        monthlyWords: [nil, nil, nil, 62, 148, 131, 176, 170, 188, 121, 140, 112], peakMonth: 8,
        first: Word(lemma: "itinerary", meaning: "lịch trình", date: day(14, 3)),
        latest: Word(lemma: "resilient", meaning: "kiên cường", date: day(28, 11)), wordsBetween: 1246,
        lemmas: lemmaPool, topics: topics2027, topicCount: 18, otherTopics: 12, otherTopicWords: 389, ownWords: 12,
        finishedTopics: ["Du lịch", "Mua sắm"],
        comeback: Comeback(lemma: "meticulous", meaning: "tỉ mỉ", misses: [day(3, 4), day(18, 6), day(2, 7), day(9, 9)],
                           remembered: day(2, 11)),
        reviewedWords: 1031, reviews: 6870, mastered: 486, studyDays: 164, sessions: 231, weeksStudied: 38,
        goalWeeks: (31, 42), busiestDay: BusiestDay(date: day(14, 8), sessions: 5), sessionsByHour: hours,
        speaking: Speaking(words: 86, fluent: 23, best: .init(lemma: "comfortable", score: 97)),
        effort: Effort(lp: 18240, bestWeekStart: day(9, 6), bestWeekLP: 1020, tierLevel: 4, tierKey: .steadyEffort,
                       rank: Rank(rank: 12, listed: 340, weekStart: day(9, 6))),
        puzzle: Puzzle(completed: 12, pictures: pictures(12), pieces: 104)
    )

    static let little2027 = YearReview(
        year: 2027, edition: .y2027, period: YearPeriod(year: 2027), firstDay: day(20, 11), newWords: 9, extraMeanings: 0,
        monthlyWords: [Int?](repeating: nil, count: 11) + [9], peakMonth: 11,
        first: Word(lemma: "itinerary", meaning: "lịch trình", date: day(20, 11)),
        latest: Word(lemma: "souvenir", meaning: "quà lưu niệm", date: day(27, 11)), wordsBetween: 7,
        lemmas: Array(lemmaPool.prefix(9)), topics: [Topic(title: "Du lịch", words: 9, color: .markEveryday, systemImage: "airplane")],
        topicCount: 1, otherTopics: 0, otherTopicWords: 0, ownWords: 0, finishedTopics: [],
        comeback: nil, reviewedWords: 0, reviews: 0, mastered: 0, studyDays: 2, sessions: 2, weeksStudied: 1,
        goalWeeks: nil, busiestDay: nil, sessionsByHour: [],
        speaking: nil, effort: Effort(lp: 120, bestWeekStart: day(15, 11), bestWeekLP: 120, tierLevel: nil, tierKey: nil, rank: nil),
        puzzle: nil
    )

    static let huge2027 = YearReview(
        year: 2027, edition: .y2027, period: YearPeriod(year: 2027), firstDay: day(1, 12, 2026), newWords: 12480, extraMeanings: 1920,
        monthlyWords: [935, 820, 760, 1104, 990, 1210, 1015, 1180, 1302, 1048, 1120, 996], peakMonth: 8,
        first: Word(lemma: "commute", meaning: "đi làm hằng ngày", date: day(1, 12, 2026)),
        latest: Word(lemma: "serendipity", meaning: "sự tình cờ may mắn", date: day(30, 11)), wordsBetween: 12478,
        lemmas: lemmaPool,
        topics: [Topic(title: "Du lịch và khám phá thế giới", words: 1820, color: .markEveryday, systemImage: "airplane"),
                 Topic(title: "Công việc", words: 1610, color: .markBusiness, systemImage: "briefcase"),
                 Topic(title: "Ẩm thực", words: 1380, color: .markTOEIC, systemImage: "fork.knife"),
                 Topic(title: "Sức khoẻ", words: 1205, color: .markIELTS, systemImage: "heart"),
                 Topic(title: "Mua sắm", words: 990, color: .sun500, systemImage: "cart"),
                 Topic(title: "Cảm xúc", words: 940, color: .green400, systemImage: "face.smiling")],
        topicCount: 60, otherTopics: 54, otherTopicWords: 4415, ownWords: 120,
        finishedTopics: ["Du lịch", "Mua sắm", "Ẩm thực", "Nhà cửa", "Thời tiết", "Gia đình", "Thể thao", "Âm nhạc", "Phim ảnh"],
        comeback: Comeback(lemma: "conscientious", meaning: "tận tâm", misses: [day(2, 2), day(20, 3), day(5, 5), day(1, 7), day(30, 8)],
                           remembered: day(12, 11)),
        reviewedWords: 11804, reviews: 98450, mastered: 9120, studyDays: 365, sessions: 1204, weeksStudied: 52,
        goalWeeks: (52, 52), busiestDay: BusiestDay(date: day(7, 3), sessions: 11), sessionsByHour: hours.map { $0 * 9 },
        speaking: Speaking(words: 4210, fluent: 1880, best: .init(lemma: "extraordinarily", score: 100)),
        effort: Effort(lp: 248_900, bestWeekStart: day(4, 10), bestWeekLP: 8400, tierLevel: 7, tierKey: .lastingMark,
                       rank: Rank(rank: 1, listed: 12840, weekStart: day(4, 10))),
        puzzle: Puzzle(completed: 18, pictures: pictures(18), pieces: 160)
    )

    static let sample2028 = YearReview(
        year: 2028, edition: .y2028, period: YearPeriod(year: 2028), firstDay: day(2, 12), newWords: 1906, extraMeanings: 210,
        monthlyWords: [132, 140, 122, 181, 166, 150, 173, 205, 190, 160, 148, 139], peakMonth: 7,
        first: Word(lemma: "commute", meaning: "đi làm hằng ngày", date: day(2, 12)),
        latest: Word(lemma: "negotiate", meaning: "đàm phán", date: day(28, 11, 2028)), wordsBetween: 1904,
        lemmas: Array(lemmaPool.reversed()),
        topics: [Topic(title: "Công việc", words: 402, color: .markBusiness, systemImage: "briefcase")] + Array(topics2027.prefix(5)),
        topicCount: 24, otherTopics: 18, otherTopicWords: 845, ownWords: 0, finishedTopics: ["Công việc"],
        comeback: Comeback(lemma: "conscientious", meaning: "tận tâm", misses: [day(4, 2, 2028), day(9, 4, 2028), day(1, 6, 2028)],
                           remembered: day(20, 11, 2028)),
        reviewedWords: 1650, reviews: 9420, mastered: 902, studyDays: 201, sessions: 288, weeksStudied: 47,
        goalWeeks: (40, 49), busiestDay: BusiestDay(date: day(22, 7, 2028), sessions: 6), sessionsByHour: Array(hours.reversed()),
        speaking: Speaking(words: 142, fluent: 61, best: .init(lemma: "opportunity", score: 98)),
        effort: Effort(lp: 26100, bestWeekStart: day(17, 7, 2028), bestWeekLP: 1340, tierLevel: 5, tierKey: .committed,
                       rank: Rank(rank: 8, listed: 910, weekStart: day(17, 7, 2028))),
        puzzle: Puzzle(completed: 9, pictures: pictures(9), pieces: 74)
    )
}
