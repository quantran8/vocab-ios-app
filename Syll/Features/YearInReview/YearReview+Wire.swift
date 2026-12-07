import SwiftUI

/// The server's year (FRONTEND_FLOW §20) as the pages draw it. A null page stays out; a malformed day drops only its part.
extension YearReview {
    init?(wire: YearReviewWire) {
        let pages = wire.pages
        guard let firstDay = YearDay.date(pages.opening.firstStudyDay) else { return nil }
        let period = wire.period.flatMap { YearPeriod(start: $0.start, end: $0.end) } ?? YearPeriod(year: wire.year)
        let firstColumn = period.index(of: firstDay) ?? 0

        year = wire.year
        edition = YearEdition(key: wire.edition)
        self.period = period
        self.firstDay = firstDay

        let vocabulary = pages.vocabulary
        newWords = vocabulary?.newWords ?? 0
        extraMeanings = vocabulary?.newMeaningsOfKnownWords ?? 0
        var monthly = [Int?](repeating: nil, count: 12)
        for month in vocabulary?.months ?? [] {
            guard let column = period.index(of: month.month), column >= firstColumn else { continue }
            monthly[column] = month.newWords
        }
        monthlyWords = monthly
        peakMonth = vocabulary?.peakMonth.flatMap { Self.monthNumber($0.month) }

        let words = pages.firstAndLatestWord
        first = words.flatMap { Self.word($0.first) }
        latest = words?.latest.flatMap(Self.word)
        wordsBetween = words?.wordsBetween ?? 0
        let known = [words?.first.lemma, words?.latest?.lemma, pages.comeback?.lemma].compactMap { $0 }
        lemmas = (pages.opening.sampleLemmas?.isEmpty == false ? pages.opening.sampleLemmas : nil) ?? known

        let topicPage = pages.topics
        topics = (topicPage?.top ?? []).map { topic in
            Topic(title: topic.title ?? "", words: topic.count, color: TopicCatalog.hex(topic.color).map(Color.init(hex:)) ?? .ink400,
                  systemImage: topic.iosIcon ?? "tag")
        }
        topicCount = topicPage?.topicCount ?? 0
        otherTopics = topicPage?.others?.topics ?? 0
        otherTopicWords = topicPage?.others?.words ?? 0
        ownWords = topicPage?.wordsWithoutTopic ?? 0
        finishedTopics = (topicPage?.finished ?? []).compactMap(\.title)

        comeback = pages.comeback.flatMap { comeback in
            guard let remembered = YearDay.date(comeback.rememberedOn) else { return nil }
            return Comeback(lemma: comeback.lemma, meaning: comeback.meaningText,
                            misses: comeback.forgottenOn.compactMap { YearDay.date($0) }, remembered: remembered)
        }

        reviewedWords = pages.reviews?.reviewedWords ?? 0
        reviews = pages.reviews?.reviewedMeanings ?? 0
        mastered = pages.reviews?.masteredWordsNow ?? 0

        let rhythm = pages.rhythm
        studyDays = rhythm?.activeDays ?? 0
        sessions = rhythm?.studySessions ?? 0
        weeksStudied = rhythm?.studiedWeeks ?? 0
        goalWeeks = rhythm?.goalWeeks.map { (reached: $0.reached, total: $0.total) }
        busiestDay = rhythm?.peakDay.flatMap { peak in YearDay.date(peak.date).map { BusiestDay(date: $0, sessions: peak.sessions) } }

        let hours = pages.studyHours?.startHours ?? []
        sessionsByHour = hours.count == 24 ? hours : []

        speaking = pages.speaking.map { speaking in
            Speaking(words: speaking.practicedWords, fluent: speaking.fluentWords,
                     best: speaking.bestEver.map { .init(lemma: $0.lemma, score: Int($0.score.rounded())) })
        }

        effort = pages.effort.map { effort in
            Effort(lp: effort.earnedLp,
                   bestWeekStart: effort.bestWeek.flatMap { YearDay.date($0.weekStart) }, bestWeekLP: effort.bestWeek?.lp,
                   tierLevel: effort.highestTierUnlocked?.level, tierKey: effort.highestTierUnlocked?.key,
                   rank: effort.bestRank.flatMap { rank in
                       YearDay.date(rank.weekStart).map { Rank(rank: rank.rank, listed: rank.listedCount, weekStart: $0) }
                   })
        }

        puzzle = pages.puzzle.map { puzzle in
            Puzzle(completed: puzzle.completedPictures,
                   pictures: (puzzle.pictures ?? []).compactMap { $0.imageUrl.flatMap(URL.init(string:)).map { PuzzleArt.remote($0) } },
                   pieces: puzzle.piecesPlaced)
        }
    }

    private static func word(_ word: YearReviewWire.Word) -> Word? {
        YearDay.date(word.learnedOn).map { Word(lemma: word.lemma, meaning: word.meaningText, date: $0) }
    }

    /// "2027-03" → 3.
    private static func monthNumber(_ month: String) -> Int? {
        month.split(separator: "-").last.flatMap { Int($0) }.flatMap { (1...12).contains($0) ? $0 : nil }
    }
}

extension YearReview {
    /// Only what the album's entry knows (year, issue, the two figures): the stamp of a year whose pages didn't load, so
    /// the album never shows a gap or zeros. Its weave has no words of the year.
    init(stampOf entry: YearReviewResponse.YearEntry) {
        self.init(
            year: entry.year, edition: YearEdition(key: entry.edition), period: YearPeriod(year: entry.year),
            firstDay: YearPeriod(year: entry.year).start, newWords: entry.newWords, extraMeanings: 0,
            monthlyWords: Array(repeating: nil, count: 12), peakMonth: nil, first: nil, latest: nil, wordsBetween: 0,
            lemmas: [], topics: [], topicCount: 0, otherTopics: 0, otherTopicWords: 0, ownWords: 0, finishedTopics: [],
            comeback: nil, reviewedWords: 0, reviews: 0, mastered: 0, studyDays: entry.activeDays, sessions: 0,
            weeksStudied: 0, goalWeeks: nil, busiestDay: nil, sessionsByHour: [], speaking: nil, effort: nil, puzzle: nil
        )
    }
}

extension YearEdition {
    /// The server's issue key. A key this build doesn't know shows as the first issue.
    init(key: String?) {
        self = key == "2028" ? .y2028 : .y2027
    }
}
