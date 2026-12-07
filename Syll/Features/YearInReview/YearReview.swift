import SwiftUI

/// One learner's year as Year in Review shows it (docs/year-in-review.md, backend FRONTEND_FLOW §20). Every part is
/// optional on purpose: a page with nothing to say is left out, so a short year is a shorter flow, never a different one.
/// Days are the server's local `yyyy-MM-dd` days, kept at UTC midnight and shown in UTC (`YearDay`), like the journey.
struct YearReview: Equatable {
    struct Word: Equatable {
        let lemma: String
        let meaning: String?
        let date: Date
    }

    struct Topic: Equatable {
        let title: String
        let words: Int
        let color: Color
        let systemImage: String
    }

    struct Comeback: Equatable {
        let lemma: String
        let meaning: String?
        let misses: [Date]
        let remembered: Date
    }

    struct BusiestDay: Equatable {
        let date: Date
        let sessions: Int
    }

    struct Speaking: Equatable {
        struct Best: Equatable {
            let lemma: String
            let score: Int
        }

        let words: Int
        let fluent: Int
        /// The best score ever, not this year's: the server keeps no history of takes.
        let best: Best?
    }

    struct Rank: Equatable {
        let rank: Int
        let listed: Int
        let weekStart: Date
    }

    struct Effort: Equatable {
        let lp: Int
        let bestWeekStart: Date?
        let bestWeekLP: Int?
        /// The highest Tier unlocked this year.
        let tierLevel: Int?
        let tierKey: TierKey?
        let rank: Rank?
    }

    struct Puzzle: Equatable {
        let completed: Int
        /// The newest finished pictures, at most five, oldest first.
        let pictures: [PuzzleArt]
        let pieces: Int
    }

    let year: Int
    let edition: YearEdition
    /// What the year counts: 1/12 of the year before to 30/11, the same for every learner and closed before the
    /// season opens, so the numbers never change (docs/year-in-review.md §2).
    let period: YearPeriod
    let firstDay: Date
    let newWords: Int
    /// `newMeanings − newWords`: meanings learned this year that weren't a word's first.
    let extraMeanings: Int
    /// New words per month of the period, December of the year before first; nil for months before the first study day.
    let monthlyWords: [Int?]
    /// Calendar month (1–12) of the busiest column.
    let peakMonth: Int?
    let first: Word?
    let latest: Word?
    let wordsBetween: Int
    /// Some of the year's words, for the cover and the big stamp's weave.
    let lemmas: [String]
    /// At most six, most words first.
    let topics: [Topic]
    let topicCount: Int
    let otherTopics: Int
    let otherTopicWords: Int
    /// Words learned outside every topic (the learner's own).
    let ownWords: Int
    let finishedTopics: [String]
    let comeback: Comeback?
    let reviewedWords: Int
    let reviews: Int
    let mastered: Int
    let studyDays: Int
    let sessions: Int
    let weeksStudied: Int
    let goalWeeks: (reached: Int, total: Int)?
    let busiestDay: BusiestDay?
    /// Sessions by the hour they started, 0–23, in the learner's time zone; empty under five sessions.
    let sessionsByHour: [Int]
    let speaking: Speaking?
    let effort: Effort?
    let puzzle: Puzzle?

    static func == (lhs: YearReview, rhs: YearReview) -> Bool {
        lhs.year == rhs.year && lhs.edition == rhs.edition && lhs.newWords == rhs.newWords && lhs.studyDays == rhs.studyDays
            && lhs.sessions == rhs.sessions
    }

    /// One rule for every page: no data, no page (docs/year-in-review.md §3).
    var pages: [YearReviewPage] {
        var pages: [YearReviewPage] = [.cover]
        if newWords > 0 { pages.append(.words) }
        if first != nil { pages.append(.firstAndLatest) }
        if !topics.isEmpty { pages.append(.topics) }
        if comeback != nil { pages.append(.comeback) }
        if reviews > 0 { pages.append(.review) }
        pages.append(.rhythm)
        if sessionsByHour.count == 24, sessionsByHour.reduce(0, +) >= Self.minimumSessionsForTime { pages.append(.time) }
        if let speaking, speaking.words > 0 { pages.append(.speaking) }
        if let effort, effort.lp > 0 { pages.append(.effort) }
        if puzzle != nil { pages.append(.puzzle) }
        pages.append(.share)
        return pages
    }

    static let minimumSessionsForTime = 5

    /// The part of the day most sessions started in, with its share of all sessions.
    var mainDayPart: (part: DayPart, share: Double)? {
        let total = sessionsByHour.reduce(0, +)
        guard sessionsByHour.count == 24, total > 0,
              let best = DayPart.allCases.max(by: { $0.sessions(in: sessionsByHour) < $1.sessions(in: sessionsByHour) })
        else { return nil }
        return (best, Double(best.sessions(in: sessionsByHour)) / Double(total))
    }

    var busiestHour: Int? {
        sessionsByHour.indices.max { sessionsByHour[$0] < sessionsByHour[$1] }
    }

    /// Named only when the year has more than one month of words.
    var busiestMonth: Int? {
        monthlyWords.compactMap { $0 }.count > 1 ? peakMonth : nil
    }

    enum DayPart: CaseIterable {
        case morning, afternoon, evening, night

        /// Morning 5–12, afternoon 12–18, evening 18–23, night 23–5 (FRONTEND_FLOW §20).
        var hours: [Int] {
            switch self {
            case .morning: Array(5..<12)
            case .afternoon: Array(12..<18)
            case .evening: Array(18..<23)
            case .night: [23, 0, 1, 2, 3, 4]
            }
        }

        func sessions(in byHour: [Int]) -> Int { hours.reduce(0) { $0 + byHour[$1] } }
    }
}

/// The twelve months a year's review counts, the last day included. Every learner has the same one.
struct YearPeriod: Equatable {
    let start: Date
    let end: Date

    /// 1 December of the year before to 30 November (FRONTEND_FLOW §20).
    init(year: Int) {
        start = YearDay.date(year: year - 1, month: 12)
        end = YearDay.date(year: year, month: 11, day: 30)
    }

    /// The server's period, "2026-12-01" … "2027-11-30"; nil when malformed.
    init?(start: String, end: String) {
        guard let start = YearDay.date(start), let end = YearDay.date(end), start <= end else { return nil }
        self.start = start
        self.end = end
    }

    private var startMonth: (year: Int, month: Int) {
        let parts = JourneyDate.calendar.dateComponents([.year, .month], from: start)
        return (parts.year ?? 0, parts.month ?? 1)
    }

    /// Calendar year and month of column `index` (0 = the period's first month).
    func month(at index: Int) -> (year: Int, month: Int) {
        let months = startMonth.year * 12 + startMonth.month - 1 + index
        return (months / 12, months % 12 + 1)
    }

    /// Column of a calendar month, nil outside the period's twelve.
    func index(year: Int, month: Int) -> Int? {
        let index = year * 12 + month - (startMonth.year * 12 + startMonth.month)
        return (0..<12).contains(index) ? index : nil
    }

    /// Column of a "2027-03" month.
    func index(of month: String) -> Int? {
        let parts = month.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        return index(year: parts[0], month: parts[1])
    }

    func index(of date: Date) -> Int? {
        let parts = JourneyDate.calendar.dateComponents([.year, .month], from: date)
        return index(year: parts.year ?? 0, month: parts.month ?? 0)
    }
}

enum YearReviewPage: Hashable {
    case cover, words, firstAndLatest, topics, comeback, review, rhythm, time, speaking, effort, puzzle, share
}

/// The server's days, written in the app's language and in UTC (they are already the learner's local days).
enum YearDay {
    static func date(_ day: String) -> Date? { JourneyDate.date(day) }

    static func date(year: Int, month: Int, day: Int = 1, hour: Int = 0) -> Date {
        JourneyDate.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .now
    }

    /// "14/3", "3/14"…
    static func short(_ date: Date) -> String { date.formatted(style(.dateTime.day().month(.defaultDigits))) }
    /// "14/12/2026", "12/14/2026"…
    static func full(_ date: Date) -> String { date.formatted(style(.dateTime.day().month(.defaultDigits).year())) }
    /// "1/12/2026 – 30/11/2027", in the order and with the dash of the app's language.
    static func period(_ period: YearPeriod) -> String {
        (period.start..<period.end).formatted(Date.IntervalFormatStyle(date: .numeric, time: .omitted, locale: AppLanguage.active.locale,
                                                                       calendar: JourneyDate.calendar, timeZone: JourneyDate.calendar.timeZone))
    }
    /// "Saturday 14/8".
    static func weekdayAndDay(_ date: Date) -> String {
        date.formatted(style(.dateTime.weekday(.wide).day().month(.defaultDigits)))
    }
    static func monthName(_ month: Int, year: Int) -> String { date(year: year, month: month).formatted(style(.dateTime.month(.wide))) }
    static func hour(_ hour: Int) -> String { date(year: 2000, month: 1, hour: hour).formatted(style(.dateTime.hour())) }

    private static func style(_ base: Date.FormatStyle) -> Date.FormatStyle {
        var style = base
        style.locale = AppLanguage.active.locale
        style.calendar = JourneyDate.calendar
        style.timeZone = JourneyDate.calendar.timeZone
        return style
    }
}
