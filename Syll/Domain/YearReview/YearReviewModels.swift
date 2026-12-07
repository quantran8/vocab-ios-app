import Foundation

// Wire models for `GET /me/year-review` (vocab-backend/docs/FRONTEND_FLOW.md §20). Every page is optional: a null page
// is left out. Days are the learner's local `yyyy-MM-dd`, parsed with `JourneyDate`.

struct YearReviewResponse: Decodable, Equatable {
    struct Season: Decodable, Equatable {
        let year: Int
    }

    struct YearEntry: Decodable, Equatable, Identifiable {
        let year: Int
        let edition: String?
        let activeDays: Int
        let newWords: Int
        var id: Int { year }
    }

    let today: String?
    /// Nil out of season (1/12 to 31/1).
    let season: Season?
    /// Newest first: the stamp album.
    let years: [YearEntry]
    /// Nil when the year isn't open or had no study day.
    let review: YearReviewWire?

    enum CodingKeys: String, CodingKey { case today, season, years, review }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        today = try container.decodeIfPresent(String.self, forKey: .today)
        season = try container.decodeIfPresent(Season.self, forKey: .season)
        years = try container.decodeIfPresent([YearEntry].self, forKey: .years) ?? []
        review = try container.decodeIfPresent(YearReviewWire.self, forKey: .review)
    }
}

struct YearReviewWire: Decodable, Equatable {
    let year: Int
    let edition: String?
    /// 1/12 of the year before to 30/11, both days included; optional for an older backend (the app then derives it).
    let period: Period?
    let pages: Pages

    struct Period: Decodable, Equatable {
        /// "2026-12-01".
        let start: String
        /// "2027-11-30".
        let end: String
    }

    struct Pages: Decodable, Equatable {
        let opening: Opening
        let vocabulary: Vocabulary?
        let firstAndLatestWord: FirstAndLatest?
        let topics: Topics?
        let comeback: Comeback?
        let reviews: Reviews?
        let rhythm: Rhythm?
        let studyHours: StudyHours?
        let speaking: Speaking?
        let effort: Effort?
        let puzzle: Puzzle?
    }

    struct Opening: Decodable, Equatable {
        let firstStudyDay: String
        /// Some of the year's words for the cover and the stamp's weave; optional until the server sends them.
        let sampleLemmas: [String]?
    }

    struct Vocabulary: Decodable, Equatable {
        struct Month: Decodable, Equatable {
            /// "2027-03".
            let month: String
            let newWords: Int
        }

        let newWords: Int
        let newMeaningsOfKnownWords: Int?
        let months: [Month]
        let peakMonth: Month?
    }

    struct Word: Decodable, Equatable {
        let lemma: String
        let meaningText: String?
        let learnedOn: String
    }

    struct FirstAndLatest: Decodable, Equatable {
        let first: Word
        let latest: Word?
        let wordsBetween: Int?
    }

    struct Topics: Decodable, Equatable {
        struct Topic: Decodable, Equatable {
            let title: String?
            let iosIcon: String?
            let color: String?
            let count: Int
        }

        struct Others: Decodable, Equatable {
            let topics: Int
            let words: Int
        }

        struct Finished: Decodable, Equatable {
            let title: String?
        }

        let topicCount: Int
        let top: [Topic]
        let others: Others?
        let wordsWithoutTopic: Int?
        let finished: [Finished]?
    }

    struct Comeback: Decodable, Equatable {
        let lemma: String
        let meaningText: String?
        let forgottenOn: [String]
        let rememberedOn: String
    }

    struct Reviews: Decodable, Equatable {
        let reviewedWords: Int
        let reviewedMeanings: Int
        let masteredWordsNow: Int?
    }

    struct Rhythm: Decodable, Equatable {
        struct PeakDay: Decodable, Equatable {
            let date: String
            let sessions: Int
        }

        struct GoalWeeks: Decodable, Equatable {
            let reached: Int
            let total: Int
        }

        let activeDays: Int
        let studySessions: Int
        let peakDay: PeakDay?
        let goalWeeks: GoalWeeks?
        let studiedWeeks: Int?
    }

    struct StudyHours: Decodable, Equatable {
        let sessions: Int
        /// 24 numbers: sessions started in each local hour.
        let startHours: [Int]
        let peakStartHour: Int?
    }

    struct Speaking: Decodable, Equatable {
        struct Best: Decodable, Equatable {
            let lemma: String
            let score: Double
        }

        let practicedWords: Int
        let fluentWords: Int
        let bestEver: Best?
    }

    struct Effort: Decodable, Equatable {
        struct BestWeek: Decodable, Equatable {
            let weekStart: String
            let lp: Int
        }

        struct TierUnlock: Decodable, Equatable {
            let level: Int
            let key: TierKey?
        }

        struct BestRank: Decodable, Equatable {
            let weekStart: String
            let rank: Int
            let listedCount: Int
        }

        let earnedLp: Int
        let bestWeek: BestWeek?
        let highestTierUnlocked: TierUnlock?
        let bestRank: BestRank?
    }

    struct Puzzle: Decodable, Equatable {
        struct Picture: Decodable, Equatable {
            let imageUrl: String?
        }

        let piecesPlaced: Int
        let completedPictures: Int
        let pictures: [Picture]?
    }
}
