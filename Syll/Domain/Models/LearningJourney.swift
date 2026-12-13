import Foundation

/// The period the journey detail shows. Home always shows the current week.
enum JourneyPeriod: String, CaseIterable, Identifiable, Sendable {
    case week, month, all

    var id: String { rawValue }
}

/// `GET /me/learning-journey` (backend FRONTEND_FLOW §17): history only, built from committed sessions.
/// Dates are the learner's local days as `yyyy-MM-dd`, in the server's `timezone`.
struct LearningJourney: Decodable, Equatable {
    struct Day: Decodable, Equatable, Identifiable {
        let date: String
        /// Nil for days still ahead.
        let completed: Bool?
        let completedSessions: Int?
        let newWords: Int?
        /// Meanings learned for the first time that day; nil for days ahead or from an older backend.
        var newMeanings: Int? = nil

        var id: String { date }
        var isFuture: Bool { completed == nil }
    }

    struct Week: Decodable, Equatable {
        let startDate: String
        let endDateExclusive: String
        let newWords: Int
        /// Meanings learned for the first time this week (≥ `newWords`); nil from an older backend.
        var newMeanings: Int? = nil
        let completedSessions: Int
        let activeDays: Int
        /// Study days the learner aims for each week (the app sets it to the days they chose); nil when unset.
        let weeklySessionGoal: Int?
        /// The week's newest words, at most three. Nil from an older backend.
        var recentWords: [RecentWord]? = nil
        let days: [Day]

        /// The last day that isn't ahead: today in the learner's time zone.
        var today: Day? { days.last { !$0.isFuture } }
        /// The goal counts study days, never sessions: a Daily split in two still makes one day.
        var goalReached: Bool { weeklySessionGoal.map { activeDays >= $0 } ?? false }
        /// The days that earned a stamp, in order.
        var studiedDays: [Day] { days.filter { $0.completed == true } }
        /// New words beyond the ones named on Home.
        var otherNewWords: Int { max(0, newWords - (recentWords?.count ?? 0)) }
    }

    struct RecentWord: Decodable, Equatable {
        let wordId: String
        let lemma: String
    }

    struct PeakDay: Decodable, Equatable {
        let date: String
        let sessions: Int
    }

    struct GoalWeeks: Decodable, Equatable {
        let reached: Int
        let total: Int
    }

    struct Point: Decodable, Equatable {
        /// The bucket's last day (today for the bucket in progress).
        let date: String
        let cumulativeWords: Int
    }

    struct Period: Decodable, Equatable {
        let kind: String
        let startDate: String
        let endDateExclusive: String
        /// day | month | quarter | year
        let bucketGranularity: String
        let wordsAtStart: Int?
        let wordsAtEnd: Int?
        let newWords: Int?
        /// Meanings learned for the first time in the period; nil from an older backend.
        var newMeanings: Int? = nil
        let activeDays: Int?
        let completedSessions: Int?
        let reviewedMeanings: Int?
        /// Distinct words with a reviewed meaning in the period. Nil from an older backend: the row is left out.
        var reviewedWords: Int? = nil
        /// Sessions as the learner sees them: one per results screen, a Daily's review → new words chain is one.
        var studySessions: Int? = nil
        /// The day with the most sessions; shown only when it beats `typicalDaySessions` (a record that equals an
        /// ordinary day isn't one).
        var peakDay: PeakDay? = nil
        /// The most common sessions-per-day among the period's study days.
        var typicalDaySessions: Int? = nil
        /// Weeks that met the study-day goal; nil without a goal. Ignored for `week` (the week's days say it).
        var goalWeeks: GoalWeeks? = nil
        let points: [Point]
        /// The period's new words per topic, most first. Nil from an older backend: the detail then leaves the
        /// topics card out rather than showing zeros.
        var newWordsByTopic: [TopicNewWords]? = nil
    }

    let asOf: Date
    let timezone: String
    /// The first day with any learning; nil for a learner who hasn't finished a session yet.
    let historyAvailableFrom: String?
    let week: Week
    let period: Period

    var hasHistory: Bool { historyAvailableFrom != nil }

    /// Whether the learner has a study day on `date`'s local day (in the server's `timezone`). Looked up by date,
    /// not `week.today`, so a summary loaded yesterday never says today is done.
    func hasStudied(on date: Date) -> Bool {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: timezone) ?? .current
        formatter.dateFormat = "yyyy-MM-dd"
        let day = formatter.string(from: date)
        return week.days.contains { $0.date == day && $0.completed == true }
    }
}

/// Parses and labels the journey's `yyyy-MM-dd` days. They are calendar days, so they read in UTC whatever the device zone.
enum JourneyDate {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private static let parser: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func date(_ day: String) -> Date? { parser.date(from: day) }
    static func string(_ date: Date) -> String { parser.string(from: date) }

    private static func style(_ base: Date.FormatStyle) -> Date.FormatStyle {
        var style = base
        style.locale = AppLanguage.active.locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return style
    }

    /// "M", "T"… for the day strip.
    static func weekdayInitial(_ day: String) -> String {
        guard let date = date(day) else { return "" }
        return date.formatted(style(Date.FormatStyle().weekday(.narrow)))
    }

    /// "Monday" for VoiceOver.
    static func weekdayName(_ day: String) -> String {
        guard let date = date(day) else { return day }
        return date.formatted(style(Date.FormatStyle().weekday(.wide)))
    }

    /// The day a stamp was earned, short enough for the stamp ("Mon", "T2").
    static func stampLabel(_ day: String) -> String {
        guard let date = date(day) else { return "" }
        return date.formatted(style(Date.FormatStyle().weekday(.abbreviated)))
    }

    /// "23–29/11" for the week on Home.
    static func weekRange(start: String, endExclusive: String) -> String {
        guard let from = date(start), let to = date(endExclusive)?.addingTimeInterval(-86_400) else { return start }
        let formatter = DateIntervalFormatter()
        formatter.locale = AppLanguage.active.locale
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateTemplate = "dM"
        return formatter.string(from: from, to: to)
    }

    /// "Apr – Jun 2025"; both ends included.
    static func monthRange(from: Date, through: Date) -> String {
        let formatter = DateIntervalFormatter()
        formatter.locale = AppLanguage.active.locale
        formatter.timeZone = calendar.timeZone
        formatter.dateTemplate = "yMMM"
        return formatter.string(from: from, to: through)
    }

    /// "Thu, 26 Nov" for a day's group in the word sheet.
    static func dayTitle(_ date: Date) -> String {
        date.formatted(style(Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated)))
    }

    /// "Nov 2026" for a month's group in the word sheet.
    static func monthTitle(_ date: Date) -> String {
        date.formatted(style(Date.FormatStyle().month(.wide).year()))
    }

    /// "12 Nov 2026".
    static func long(_ day: String) -> String {
        guard let date = date(day) else { return day }
        return date.formatted(style(Date.FormatStyle(date: .abbreviated, time: .omitted)))
    }

    /// A chart axis label: day and month for daily buckets, else month and year, or the year alone.
    static func axis(_ date: Date, granularity: String) -> String {
        if granularity == "day" { return date.formatted(style(Date.FormatStyle().day().month(.defaultDigits))) }
        if granularity == "year" { return date.formatted(style(Date.FormatStyle().year())) }
        return date.formatted(style(Date.FormatStyle().month(.abbreviated).year(.twoDigits)))
    }
}

/// One topic's share of the period's new words (`period.newWordsByTopic`): the filter chips of the period's word
/// sheet. Words the learner added themselves come as one group without a topic.
struct TopicNewWords: Equatable, Identifiable {
    let topicId: String?
    let title: String?
    /// An SF Symbol name set by the backend.
    let iosIcon: String?
    /// The topic's fixed `#RRGGBB`; nil (or unparseable) draws Ink 300, as does the own-words group.
    var color: String? = nil
    let count: Int
    /// The topic's newest words in the period, at most three.
    var recentLemmas: [String] = []
    /// The topic's last meaning was learned in this period: an event of the period, not progress.
    var finishedInPeriod: Bool = false

    /// `topicId` for the words endpoint: the literal "none" for the learner's own words.
    static let ownWordsKey = "none"

    var key: String { topicId ?? Self.ownWordsKey }
    var id: String { key }
    var isOwnWords: Bool { topicId == nil }
    /// The parsed `color`, as `0xRRGGBB`; nil for the own-words group or a missing or malformed colour.
    var colorHex: UInt32? { isOwnWords ? nil : TopicCatalog.hex(color) }
}

extension TopicNewWords: Decodable {
    private enum CodingKeys: String, CodingKey {
        case topicId, title, iosIcon, color, count, recentLemmas, finishedInPeriod
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        topicId = try container.decodeIfPresent(String.self, forKey: .topicId)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        iosIcon = try container.decodeIfPresent(String.self, forKey: .iosIcon)
        color = try container.decodeIfPresent(String.self, forKey: .color)
        count = try container.decode(Int.self, forKey: .count)
        recentLemmas = try container.decodeIfPresent([String].self, forKey: .recentLemmas) ?? []
        finishedInPeriod = try container.decodeIfPresent(Bool.self, forKey: .finishedInPeriod) ?? false
    }
}

/// `GET /me/learning-journey/words`: the period's new words (all, or one topic's), newest first (backend FRONTEND_FLOW §17).
struct JourneyWordsPage: Decodable, Equatable {
    let total: Int
    let items: [JourneyWord]
}

struct JourneyWord: Decodable, Equatable, Identifiable {
    let wordId: String
    let lemma: String
    /// The meanings of the word learned in the period, in learned order.
    let meaningTexts: [String]
    /// The local day the word was first learned.
    let learnedOn: String

    var id: String { wordId }

    /// Joins meanings in the glossary; a meaning's own synonyms keep their commas.
    static let meaningSeparator = " · "
    /// Every meaning as one line, for VoiceOver (never clamped).
    var glossary: String { meaningTexts.joined(separator: Self.meaningSeparator) }
}

/// One bar of the vocabulary card: the new words of one bucket of the period. Built from the cumulative `points`
/// so every backend that draws the old line also draws the bars.
struct JourneyBar: Equatable, Identifiable {
    /// The bucket's first day, `yyyy-MM-dd`.
    let start: String
    /// "T2", "3/11", "2025"; empty when the bar goes unlabelled (All, with many bars).
    private(set) var label: String
    /// The whole bucket, for the callout and VoiceOver: "Thu, 26 Nov", "23/11 – 29/11", "Apr – Jun 2025".
    let title: String
    /// Nil for a bucket still ahead (drawn as its label only).
    let words: Int?
    /// The bucket in progress, today's.
    let isCurrent: Bool

    var id: String { start }

    /// Week → one bar per day (all seven, the days ahead empty); Month → one per week (Monday start, the month's
    /// weeks); All → one per backend bucket (month up to 24, then quarter, then year), never more than 24 bars.
    static func make(_ period: LearningJourney.Period, kind: JourneyPeriod) -> [JourneyBar] {
        guard let startDate = JourneyDate.date(period.startDate),
              let endDate = JourneyDate.date(period.endDateExclusive) else { return [] }
        // Cumulative words at the end of each day that has a point; the start is the period's baseline.
        var cumulative: [(date: Date, words: Int)] = []
        for point in period.points {
            if let date = JourneyDate.date(point.date) { cumulative.append((date, point.cumulativeWords)) }
        }
        let baseline = period.wordsAtStart ?? cumulative.first?.words ?? 0
        let today = cumulative.last?.date
        /// New words learned in [from, to): last cumulative before `to` minus last before `from`.
        func words(from: Date, to: Date) -> Int {
            let before = cumulative.last { $0.date < from }?.words ?? baseline
            let upTo = cumulative.last { $0.date < to }?.words ?? before
            return max(0, upTo - before)
        }
        let calendar = JourneyDate.calendar
        switch kind {
        case .week:
            return (0..<7).compactMap { offset in
                guard let day = calendar.date(byAdding: .day, value: offset, to: startDate), day < endDate,
                      let next = calendar.date(byAdding: .day, value: 1, to: day) else { return nil }
                let ahead = today.map { day > $0 } ?? true
                return JourneyBar(start: JourneyDate.string(day), label: JourneyDate.stampLabel(JourneyDate.string(day)),
                                  title: JourneyDate.dayTitle(day),
                                  words: ahead ? nil : words(from: day, to: next), isCurrent: today == day)
            }
        case .month:
            var bars: [JourneyBar] = []
            var weekStart = startDate
            while weekStart < endDate {
                // Up to the next Monday (ISO weekday 2 in a Gregorian calendar), or the month's end.
                var next = calendar.date(byAdding: .day, value: 1, to: weekStart)!
                while next < endDate, calendar.component(.weekday, from: next) != 2 {
                    next = calendar.date(byAdding: .day, value: 1, to: next)!
                }
                let ahead = today.map { weekStart > $0 } ?? true
                let current = today.map { $0 >= weekStart && $0 < next } ?? false
                bars.append(JourneyBar(start: JourneyDate.string(weekStart), label: JourneyDate.axis(weekStart, granularity: "day"),
                                       title: JourneyDate.weekRange(start: JourneyDate.string(weekStart), endExclusive: JourneyDate.string(next)),
                                       words: ahead ? nil : words(from: weekStart, to: next), isCurrent: current))
                weekStart = next
            }
            return bars
        case .all:
            // Each point closes its bucket; the bucket starts the day after the previous point.
            var bars: [JourneyBar] = []
            var from = startDate
            var lastYear: Int?
            let count = cumulative.count
            for (index, point) in cumulative.enumerated() {
                guard let to = calendar.date(byAdding: .day, value: 1, to: point.date) else { continue }
                let year = calendar.component(.year, from: from)
                // Few bars: every one labelled, or every second when month names would collide; many: only each year's first.
                let label: String
                if count <= 8 {
                    let isWide = !["day", "year"].contains(period.bucketGranularity)
                    label = isWide && count > 4 && index % 2 == 1 ? "" : JourneyDate.axis(from, granularity: period.bucketGranularity)
                } else {
                    label = year != lastYear ? String(year) : ""
                }
                lastYear = year
                bars.append(JourneyBar(start: JourneyDate.string(from), label: label,
                                       title: title(from: from, through: point.date, granularity: period.bucketGranularity),
                                       words: words(from: from, to: to),
                                       isCurrent: index == count - 1))
                from = to
            }
            if count > 8 { dropCrowdedLabels(&bars) }
            return bars
        }
    }

    /// A year label is wider than its bar: one too close to the next year's goes, so the latest year always keeps its own
    /// (a first year of one month would otherwise print "2025" over "2026").
    private static func dropCrowdedLabels(_ bars: inout [JourneyBar]) {
        let gap = Int((Double(bars.count) * 0.12).rounded(.up))
        var kept: Int?
        for index in bars.indices.reversed() where !bars[index].label.isEmpty {
            if let next = kept, next - index < gap {
                bars[index].label = ""
            } else {
                kept = index
            }
        }
    }

    private static func title(from: Date, through: Date, granularity: String) -> String {
        switch granularity {
        case "day": JourneyDate.dayTitle(from)
        case "month": JourneyDate.monthTitle(from)
        case "year": JourneyDate.axis(from, granularity: granularity)
        default: JourneyDate.monthRange(from: from, through: through)
        }
    }
}

/// The y-axis of the bars: whole numbers from 0, a 1 / 2 / 5 × 10ⁿ step, at most four steps.
enum JourneyScale {
    static func ticks(max top: Int) -> [Int] {
        guard top > 0 else { return [0] }
        var magnitude = 1
        while true {
            for factor in [1, 2, 5] where factor * magnitude * 4 >= top {
                let step = factor * magnitude
                return Array(stride(from: 0, through: (top + step - 1) / step * step, by: step))
            }
            magnitude *= 10
        }
    }
}

/// The period's word sheet groups its rows by time: Week → day, Month → week (Monday start), All → month.
struct JourneyWordGroup: Equatable, Identifiable {
    /// The group's first day, `yyyy-MM-dd`.
    let start: String
    /// "Thu, 26 Nov", "24 – 30 Nov", "Nov 2026".
    let title: String
    let words: [JourneyWord]

    var id: String { start }

    /// Groups newest-first words, keeping their order; a group may be cut short by paging.
    static func make(_ words: [JourneyWord], kind: JourneyPeriod) -> [JourneyWordGroup] {
        var groups: [JourneyWordGroup] = []
        for word in words {
            guard let day = JourneyDate.date(word.learnedOn) else { continue }
            let start = groupStart(day, kind: kind)
            let key = JourneyDate.string(start)
            if groups.last?.start == key {
                let last = groups.removeLast()
                groups.append(JourneyWordGroup(start: key, title: last.title, words: last.words + [word]))
            } else {
                groups.append(JourneyWordGroup(start: key, title: title(start, kind: kind), words: [word]))
            }
        }
        return groups
    }

    private static func groupStart(_ day: Date, kind: JourneyPeriod) -> Date {
        let calendar = JourneyDate.calendar
        switch kind {
        case .week:
            return day
        case .month:
            let weekday = calendar.component(.weekday, from: day)
            return calendar.date(byAdding: .day, value: -((weekday + 5) % 7), to: day) ?? day
        case .all:
            return calendar.date(from: calendar.dateComponents([.year, .month], from: day)) ?? day
        }
    }

    private static func title(_ start: Date, kind: JourneyPeriod) -> String {
        switch kind {
        case .week: JourneyDate.dayTitle(start)
        case .month: JourneyDate.weekRange(start: JourneyDate.string(start),
                                           endExclusive: JourneyDate.string(start.addingTimeInterval(7 * 86_400)))
        case .all: JourneyDate.monthTitle(start)
        }
    }
}
