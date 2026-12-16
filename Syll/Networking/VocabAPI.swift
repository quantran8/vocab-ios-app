import Foundation

// MARK: - Auth

struct AuthSession: Decodable, Equatable {
    struct User: Decodable, Equatable {
        let id: String
        let email: String?
    }

    let accessToken: String
    let refreshToken: String
    let expiresIn: Int
    let user: User
}

struct SignupResult: Decodable, Equatable {
    let session: AuthSession?
    let confirmationRequired: Bool
}

// MARK: - Profile

enum CEFRLevel: String, Codable, CaseIterable, Identifiable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1", c2 = "C2"

    var id: String { rawValue }
}

struct UserSettings: Decodable, Equatable {
    let explanationLocale: String
    let uiLocale: String
    let timeZone: String
    /// New words per Daily in fixed mode; nil in auto mode (`sessionMinutes` set) — exactly one of the two is set.
    var dailyNewWordGoal: Int? = nil
    /// Auto mode: the session length the server splits between reviews and new words. Nil in fixed mode or
    /// from an older backend.
    var sessionMinutes: Int? = nil
    /// Daily adds further meanings of well-known words. Nil from an older backend (the server's default is on).
    var expandKnownWords: Bool? = nil
    /// Sessions per checkpoint challenge (a Journey segment). Nil from a backend that predates it.
    var weeklySessionGoal: Int? = nil
    /// Opt-in: fewer new words while the review backlog is large. Nil from an older backend.
    var autoBalanceNewWords: Bool? = nil
    /// Public on the weekly leaderboard. Off until the learner opts in; nil from a backend without ranking.
    var leaderboardVisible: Bool? = nil
    /// Reviews per daily session the learner chose; nil follows the new-word goal (or an older backend).
    var reviewsPerSession: Int? = nil
    /// Opt-in recordings in Daily; they never move progress. Nil from an older backend (treated as off).
    var dailySpeaking: Bool? = nil
}

/// The scope as `GET /me` returns it and as `PUT /me/scope` takes it (FRONTEND_FLOW §3.2). A level collection
/// sends only `priorityTopicIds`; a topic collection sends `topicIds` (in learning order) and `sequential`.
/// Nil fields are left out of the body, since the endpoint is strict.
struct LearningScope: Codable, Equatable {
    let collectionId: String
    /// `level` or `topic`. Read only; nil from an older backend.
    var organizedBy: String? = nil
    /// Topic collections: the chosen topics in learning order. A level collection's server value is `[]`.
    var topicIds: [String]? = nil
    var priorityTopicIds: [String]? = nil
    var sequential: Bool? = nil

    /// What the app sends for a plan.
    init(plan preferences: LearningPreferences) {
        collectionId = preferences.collectionID
        if preferences.isByLevel {
            priorityTopicIds = preferences.priorityTopicIDs.sorted()
        } else {
            topicIds = preferences.scopeTopicIDs
            sequential = preferences.sequentialTopics
        }
    }

    init(collectionId: String, organizedBy: String? = nil, topicIds: [String]? = nil, priorityTopicIds: [String]? = nil, sequential: Bool? = nil) {
        self.collectionId = collectionId
        self.organizedBy = organizedBy
        self.topicIds = topicIds
        self.priorityTopicIds = priorityTopicIds
        self.sequential = sequential
    }

    private enum CodingKeys: String, CodingKey {
        case collectionId, organizedBy, topicIds, priorityTopicIds, sequential
    }

    /// Never sends `organizedBy`: the server decides it.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(collectionId, forKey: .collectionId)
        try container.encodeIfPresent(topicIds, forKey: .topicIds)
        try container.encodeIfPresent(priorityTopicIds, forKey: .priorityTopicIds)
        try container.encodeIfPresent(sequential, forKey: .sequential)
    }
}

struct UserProfile: Decodable, Equatable {
    let id: String
    let proficiencyLevel: CEFRLevel?
    let learningLevel: CEFRLevel?
    let settings: UserSettings
    let scope: LearningScope?
    /// Collections whose words the learner stopped reviewing. Nil from an older backend.
    var reviewPauses: [ReviewPause]? = nil
    /// Public identity and lifetime Tier (FRONTEND_FLOW §14). Nil from a backend without ranking.
    var username: String? = nil
    var avatarKey: String? = nil
    /// Nil means the name can change now.
    var usernameChangeAvailableAt: Date? = nil
    var rankingIntroSeen: Bool? = nil
    var tierSummary: TierSummary? = nil
    /// Premium and the free-tier limits (FRONTEND_FLOW §16). Nil from an older backend: nothing is limited.
    var plan: PremiumPlan? = nil
    var limitOffer: LimitOffer? = nil
    var speechAllowance: SpeechAllowance? = nil
    var features: AppFeatures? = nil

    /// A topic-organised collection has no level, so the scope alone settles it.
    var hasFinishedOnboarding: Bool { scope != nil }
}

/// `PUT /me/settings` is strict: nil fields are omitted from the body.
struct SettingsUpdate: Encodable, Equatable {
    var explanationLocale: String?
    var uiLocale: String?
    var timeZone: String?
    /// Sending one of `dailyNewWordGoal` / `sessionMinutes` picks its mode; both in one request is a 400.
    var dailyNewWordGoal: Int?
    var sessionMinutes: Int? = nil
    /// The number of learning days a week; the backend sizes each Journey segment by it.
    var weeklySessionGoal: Int?
    var autoBalanceNewWords: Bool?
    /// Only from an explicit "Join" or the Settings toggle, never from seeing the intro.
    var leaderboardVisible: Bool?
    /// `.some(nil)` is sent as `null`: back to following the new-word goal.
    var reviewsPerSession: Int?? = nil
    var dailySpeaking: Bool? = nil
    var expandKnownWords: Bool? = nil
}

extension SettingsUpdate {
    /// The session size as the learner chose it: auto mode sends only the minutes, fixed mode only the goal.
    static func sessionSize(_ preferences: LearningPreferences) -> SettingsUpdate {
        var update = SettingsUpdate(weeklySessionGoal: preferences.weeklySessionGoal)
        if let minutes = preferences.sessionMinutes {
            update.sessionMinutes = minutes
        } else {
            update.dailyNewWordGoal = preferences.wordsPerDay
        }
        return update
    }
}

struct ReviewPause: Decodable, Equatable {
    let collectionId: String
}

// MARK: - Placement test

/// The app grades the test itself (FRONTEND_FLOW §3). Questions and options keep the backend's order, easiest level first.
struct PlacementTest: Decodable, Equatable {
    /// The share of a level's questions needed to pass it.
    let minCorrectRatio: Double
    let questions: [PlacementQuestion]
}

/// Always a text `select`. Unlike a practice task, option ids are UUID strings.
struct PlacementQuestion: Decodable, Equatable, Identifiable {
    struct Prompt: Decodable, Equatable {
        let text: String
    }

    struct Option: Decodable, Equatable, Identifiable {
        let id: String
        let text: String
    }

    let id: String
    let prompt: Prompt
    let question: String?
    let level: CEFRLevel
    let correctOptionId: String
    let options: [Option]
}

/// The counts cover the questions asked, which stop at the first level failed.
struct PlacementResult: Equatable {
    let proficiencyLevel: CEFRLevel
    let correctCount: Int
    let totalCount: Int
}

// MARK: - Catalog

/// `learnedMeanings` / `totalMeanings` count distinct meanings; nil from an older backend.
struct CatalogTopic: Decodable, Equatable {
    let id: String
    let slug: String
    let title: String
    let description: String?
    var learnedMeanings: Int? = nil
    var totalMeanings: Int? = nil
    /// SF Symbol name set by an admin; nil when unset or from an older backend.
    var iosIcon: String? = nil
    /// The topic's own `#RRGGBB`; nil when unset or from an older backend. Not used by the catalog yet.
    var color: String? = nil
    /// Distinct words (not meanings) in the topic; nil from a backend that predates scope-and-level.
    var totalWords: Int? = nil
}

/// One CEFR level of a level-organised collection: its size and the topics that set it apart.
/// All optional on decode; nil from a backend that predates scope-and-level (docs/scope-and-level-proposal.md §6).
struct CatalogLevel: Decodable, Equatable {
    let level: CEFRLevel
    var totalWords: Int? = nil
    var learnedWords: Int? = nil
    /// How many topics have words at this level.
    var topicCount: Int? = nil
    /// The topics that characterise this level (at most three), by id; the catalog's topics name them.
    var featuredTopicIds: [String]? = nil
    /// Words and progress per topic at this level; every topic that has words here.
    var topics: [CatalogLevelTopic]? = nil
}

struct CatalogLevelTopic: Decodable, Equatable {
    let topicId: String
    var totalWords: Int? = nil
    var learnedWords: Int? = nil
}

struct CatalogCollection: Decodable, Equatable {
    let id: String
    let slug: String
    let title: String
    let description: String?
    let topics: [CatalogTopic]
    var learnedMeanings: Int? = nil
    var totalMeanings: Int? = nil
    /// `#RRGGBB` set by an admin; nil when unset or from an older backend.
    var color: String? = nil
    /// `level` or `topic`: how the collection is divided. Nil from an older backend (see `VocabCollection.Organization`).
    var organizedBy: String? = nil
    var totalWords: Int? = nil
    var learnedWords: Int? = nil
    /// Level-organised collections only.
    var levels: [CatalogLevel]? = nil
    var levelRange: LevelRange? = nil

    struct LevelRange: Decodable, Equatable {
        let from: CEFRLevel
        let to: CEFRLevel
    }
}

/// The catalog served before sign-up (FRONTEND_FLOW §3.1): no progress counts.
struct PublicCatalog: Decodable, Equatable {
    let collections: [CatalogCollection]
    /// Nil when the free plan caps nothing.
    var freeLimits: FreeLimits? = nil

    struct FreeLimits: Decodable, Equatable {
        let maxTopics: Int
    }
}

// MARK: - Home and words

struct LearnHome: Decodable, Equatable {
    let dueCount: Int
    /// The number of open checkpoint challenges.
    let checkpointAvailable: Int
    /// Sessions counted towards the next challenge. Returns to 0 when a challenge opens.
    let checkpointSessionsDone: Int
    let checkpointSessionsRequired: Int
    let learnedTotal: Int
    /// Nil from a backend that predates scope completion.
    var scope: ScopeState? = nil
    var reviewLoad: ReviewLoad? = nil
    /// Nil unless the free tier limits new words.
    var freeAllowance: FreeAllowance? = nil
    /// The next Daily's estimated length. Nil from an older backend.
    var sessionSize: SessionSize? = nil
    /// The learner's measured pace (FRONTEND_FLOW §13.8). Nil from an older backend.
    var pace: LearningPace? = nil

    var checkpointProgress: Double {
        guard checkpointSessionsRequired > 0 else { return 0 }
        return min(Double(checkpointSessionsDone) / Double(checkpointSessionsRequired), 1)
    }
}

struct SessionSize: Decodable, Equatable {
    enum Mode: String, LenientEnum {
        case auto, fixed
        static let fallback = Mode.fixed
    }

    let mode: Mode
    var sessionMinutes: Int? = nil
    /// The next Daily's estimated length; 0 when there is nothing to learn.
    let estimatedMinutes: Int
    /// What the next Daily holds, as the planner would pick it. Nil from an older backend.
    var content: SessionContent? = nil
}

struct SessionContent: Decodable, Equatable {
    let reviews: Int
    /// New Words, auto mode's unused expansion slots included.
    let newWords: Int
    /// New meanings of words the learner already knows.
    let expansions: Int
}

/// What the learner's own pace sustains, measured from their Dailies (backend `docs/adaptive-pacing.md`).
struct LearningPace: Decodable, Equatable {
    enum Reason: String, LenientEnum {
        case steady
        case catchingUp = "catching_up"
        case recallBelowTarget = "recall_below_target"
        case unknown
        static let fallback = Reason.unknown
    }

    /// Nil until the learner has committed a Daily.
    var reason: Reason? = nil
    var suggestedNewPerSession: Int? = nil
    /// Words due in the next 7 days.
    var upcomingDue: Int? = nil
    var recallRate: Double? = nil
    var sessionsPerWeek: Double? = nil
    /// Below 1 once the learner has reported a heavy session.
    var loadFactor: Double? = nil
}

/// The learner's one-tap answer after a Daily: "This session: Light · Right · Heavy".
enum SessionLoad: String, Codable, Equatable, CaseIterable {
    case light, right, heavy
}

/// Decodes an unknown raw value to `fallback`, so a new server value never fails a whole response.
protocol LenientEnum: RawRepresentable, Decodable where RawValue == String {
    static var fallback: Self { get }
}

extension LenientEnum {
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Self(rawValue: raw) ?? .fallback
    }
}

enum ScopeStatus: String, LenientEnum {
    case ok, low, exhausted
    static let fallback = ScopeStatus.ok
}

/// How many new words the scope still holds (`R`) and how many words the learner added (`C`).
struct ScopeState: Decodable, Equatable {
    struct TopicRemaining: Decodable, Equatable {
        let topicId: String
        let remainingNewMeanings: Int
        let totalMeanings: Int
    }

    let status: ScopeStatus
    let remainingNewMeanings: Int
    let pendingCustomMeanings: Int
    let sessionsLeftEstimate: Int?
    let topics: [TopicRemaining]
    /// Nil from a backend that predates scope-and-level.
    var organizedBy: String? = nil
    var priorityTopicIds: [String]? = nil
    var sequential: Bool? = nil
    /// "Learn one by one": the topic being learned and the next one; nil otherwise.
    var sequence: Sequence? = nil
    /// Priority (or sequential) topics the latest Daily finished; stays until the next Daily is planned.
    var justCompletedTopicIds: [String]? = nil

    struct Sequence: Decodable, Equatable {
        let currentTopicId: String?
        let nextTopicId: String?
    }
}

/// Why a daily session has fewer new words than the goal (`newWordReason` and `withheldReason`).
enum NewWordReason: String, LenientEnum {
    case goal
    case userOverride = "user_override"
    case autoBalanced = "auto_balanced"
    case checkpointGate = "checkpoint_gate"
    case scopeLimited = "scope_limited"
    case scopeExhausted = "scope_exhausted"
    case reviewOnly = "review_only"
    /// The free tier's new words are used up (or are the tightest limit). Premium lifts it.
    case freeLimit = "free_limit"
    case unknown
    static let fallback = NewWordReason.unknown
}

enum NewWordOverrideMode: String, Codable, Equatable {
    case untilDate = "until_date"
    case untilBacklogClear = "until_backlog_clear"
}

/// A temporary lower number of new words the learner chose.
struct NewWordOverride: Decodable, Equatable {
    let value: Int
    let mode: NewWordOverrideMode
    let until: Date?
}

struct ReviewLoad: Decodable, Equatable {
    let backlog: Int
    let dueCap: Int
    let effectiveNewPerSession: Int
    let newWordReason: NewWordReason
    let override: NewWordOverride?
    let autoBalance: Bool
    /// The server's "ask now" flag; the app still shows it at most once per launch and never mid-session.
    let promptChoice: Bool

    /// Above this, Home shows the backlog line and offers an extra review session.
    static let statusThreshold = 10
}

struct CheckpointChallenge: Decodable, Equatable, Identifiable {
    let id: String
    let sequence: Int
    let createdAt: Date
    let meaningCount: Int
}

/// A pronunciation's speaking progress. `notTried`: no recording of it has been scored yet.
enum SpeakingStatus: String, LenientEnum, Equatable {
    case notTried = "not_tried"
    case practicing, fluent
    case unknown
    static let fallback = SpeakingStatus.unknown
}

/// Speaking progress of a meaning's default pronunciation.
struct MeaningSpeaking: Decodable, Equatable {
    let status: SpeakingStatus
    /// Azure scores only; nil when every take was scored on the device.
    var lastScore: Double? = nil
    var bestScore: Double? = nil
    var lastAssessedAt: Date? = nil
}

/// How well a learned meaning holds now (FSRS).
struct MeaningMemory: Decodable, Equatable {
    /// Days until recall drops to 90%.
    let stabilityDays: Double
    /// Chance of recalling the meaning right now, 0...1.
    let retrievability: Double
    let nextReviewAt: Date?
}

struct WordMeaning: Decodable, Equatable {
    struct Sense: Decodable, Equatable {
        let partOfSpeech: String
        let text: String
        let ipa: String?
        var definition: String?
        var audio: AudioClip?
        var examples: [LearnCard.Example]?
        /// A string, so a level this build doesn't know never fails the word.
        var cefrLevel: String? = nil
    }

    let meaningId: String
    let meaning: Sense
    let learnedAt: Date?
    let nextReviewAt: Date?
}

/// One library row. Memory and speaking are not part of it: they load with `WordDetail` when a word opens.
struct WordProgress: Decodable, Equatable, Identifiable {
    let wordId: String
    let lemma: String
    /// Learned meanings only; `meaningCount` counts every meaning the word has. Absent from older servers.
    let meanings: [WordMeaning]
    var meaningCount: Int? = nil
    /// Across every meaning, learned or not. Absent from older servers.
    var ipaVaries: Bool? = nil

    var id: String { wordId }
    var meaningText: String { meanings.map(\.meaning.text).joined(separator: "; ") }
    /// Nil when the meanings are pronounced differently (e.g. "read" /riːd/ vs /rɛd/).
    var ipa: String? {
        guard ipaVaries != true else { return nil }
        let pronunciations = Set(meanings.map { $0.meaning.ipa ?? "" })
        guard pronunciations.count == 1, let only = pronunciations.first, !only.isEmpty else { return nil }
        return only
    }
}

/// Library-wide figures, independent of paging and search.
struct WordStats: Decodable, Equatable {
    let learnedWords: Int
    let needPracticeWords: Int
    /// Words whose default pronunciation is fluent; nil from an older backend.
    var fluentWords: Int? = nil
}

/// Every meaning of the word, including the ones not learned yet (`learnedAt == nil`).
struct WordDetail: Decodable, Equatable {
    struct Meaning: Decodable, Equatable {
        let meaningId: String
        let meaning: WordMeaning.Sense
        let learnedAt: Date?
        /// Nil until learned, and from an older backend.
        var memory: MeaningMemory? = nil
        /// Nil when the meaning has no pronunciation to record, and from an older backend.
        var speaking: MeaningSpeaking? = nil
        /// Missed recently, the latest answer included (the Weak Words definition).
        var needsPractice: Bool? = nil
        /// Shows the learner's own edit, which can't be reported. Nil from an older backend.
        var edited: Bool? = nil
        /// The meaning's CEFR level; nil when the data has none.
        var level: CEFRLevel? { meaning.cefrLevel.flatMap(CEFRLevel.init(rawValue:)) }
    }

    let wordId: String
    let lemma: String
    let meanings: [Meaning]
}

/// One due word, shown before a session's review tasks.
struct ReviewWord: Equatable, Identifiable {
    let id: String
    let lemma: String
    let dueAt: Date
    /// The topic the word is labelled with; nil from the library fallback.
    var topic: String? = nil

    /// A daily plan reviews the longest-overdue meanings up to this many.
    static let sessionCap = 10

    /// Mirrors the planner's pick. Plans don't say which words their tasks test, so this is a best match:
    /// the library also holds due meanings the planner skips, such as ones outside the active topics.
    /// The cap counts meanings, so a word with two due meanings still appears once.
    static func due(in words: [WordProgress], on date: Date) -> [ReviewWord] {
        let due = words.flatMap { word in
            word.meanings.compactMap { meaning -> ReviewWord? in
                guard let dueAt = meaning.nextReviewAt, dueAt <= date else { return nil }
                return ReviewWord(id: word.wordId, lemma: word.lemma, dueAt: dueAt)
            }
        }
        var seen = Set<String>()
        return due.sorted { $0.dueAt < $1.dueAt }.prefix(sessionCap).filter { seen.insert($0.id).inserted }
    }
}

// MARK: - API surface

/// Everything the app asks of the backend. Stores depend on this, so tests and previews can stub it.
protocol VocabAPI: Sendable {
    func hasStoredSession() async -> Bool
    func signUp(email: String, password: String) async throws -> SignupResult
    func logIn(email: String, password: String) async throws
    func logIn(googleIDToken: String, nonce: String?) async throws
    func logIn(appleIDToken: String, nonce: String?) async throws
    /// Emails a reset-password link. Succeeds whether or not the address has an account.
    func requestPasswordReset(email: String) async throws
    /// Checks the emailed reset code, sets the new password and signs in.
    func resetPassword(email: String, code: String, newPassword: String) async throws
    func changePassword(current: String, new: String) async throws
    func signOut() async
    /// Permanent. On failure nothing was deleted.
    func deleteAccount() async throws

    func profile() async throws -> UserProfile
    func updateLevels(_ level: CEFRLevel) async throws
    /// Empty when there isn't enough content yet; the learner then picks a level by hand.
    func placementTest() async throws -> PlacementTest
    func updateSettings(_ settings: SettingsUpdate) async throws
    func updateScope(_ scope: LearningScope) async throws
    func catalog() async throws -> [CatalogCollection]

    // Onboarding before sign-up (FRONTEND_FLOW §3.1): no token, nothing saved.
    func publicPlacementTest(locale: String) async throws -> PlacementTest
    func publicCatalog(locale: String) async throws -> PublicCatalog
    /// The distinct words of the chosen topics (a word can sit in several, so chip counts can add up to more).
    /// Nil when this API can't count them.
    func publicWordCount(collectionID: String, topicIDs: [String], locale: String) async throws -> Int?

    func learnHome() async throws -> LearnHome
    /// Records that the review-load choice was shown, so other devices don't ask again.
    func acknowledgeReviewLoad(backlog: Int) async throws
    /// `until` nil with `untilDate` lets the server pick the end of the learner's Sunday.
    func setNewWordOverride(value: Int, mode: NewWordOverrideMode, until: Date?) async throws -> NewWordOverride
    func clearNewWordOverride() async throws
    func setReviewPaused(collectionID: String, paused: Bool) async throws
    func checkpointChallenges() async throws -> [CheckpointChallenge]
    /// The first page (no `before`) holds the future previews, the current segment and `historyLimit` older ones;
    /// `before` (a `nextHistoryCursor`) pages through older history only.
    func journey(historyLimit: Int, before: Int?) async throws -> Journey
    /// `query` searches on the server, across the English word and its meanings.
    func words(limit: Int, offset: Int, query: String?) async throws -> [WordProgress]
    func wordStats() async throws -> WordStats
    func wordDetail(id: String) async throws -> WordDetail

    func lookupCustomWord(_ query: CustomWordQuery) async throws -> CustomWordLookup
    func addCustomWord(_ addition: CustomWordAddition) async throws -> CustomWordAdded
    func customWords() async throws -> [CustomWord]
    func removeCustomWord(meaningID: String) async throws
    func overrideCustomWord(meaningID: String, edits: CustomWordEdits) async throws
    func clearCustomWordOverride(meaningID: String) async throws

    func planSession(_ request: PlanRequest) async throws -> SessionPlan
    func assessRecording(sessionID: String, taskID: String, audio: RecordedAudio) async throws -> RecordingAssessment
    /// `body` is sent as is: a retried commit must repeat the first attempt's bytes.
    func commitSession(sessionID: String, body: Data) async throws -> CommitResponse
    func commitStatus(sessionID: String) async throws -> CommitStatus
    /// Daily only, after its commit. Only the first answer counts; a later one returns the stored answer.
    func sendSessionFeedback(sessionID: String, load: SessionLoad) async throws -> SessionLoad

    // Challenge (Match Madness). Separate from learning sessions: nothing here changes SRS or Daily.
    func challengeMap() async throws -> ChallengeMap
    /// Freezes a full run plan (`status = issued`). The clock does not start yet.
    func issueChallengeRun(chapterNo: Int, levelNo: Int) async throws -> ChallengeRunPlan
    /// Idempotent. The client starts its clock only after this answers.
    func startChallengeRun(runID: String) async throws
    /// `body` is sent as is: a retried commit must repeat the first attempt's bytes.
    func commitChallengeRun(runID: String, body: Data) async throws -> ChallengeCommitResponse
    func challengeRunStatus(runID: String) async throws -> ChallengeRunStatus
    /// Abandons an issued run, or settles an orphaned started one with 0 stars.
    func quitChallengeRun(runID: String) async throws

    // LP, Tier and the weekly ranking. The leaderboard and reports answer 403 RANKING_DISABLED until launch.
    func rankingMeta() async throws -> RankingMeta
    func myRanking() async throws -> MyRanking
    func tierDetail() async throws -> TierDetail
    func leaderboard(_ view: LeaderboardView) async throws -> Leaderboard
    func rankingHistory(weeks: Int) async throws -> RankingHistory
    func markRankingIntroSeen() async throws
    func updatePublicProfile(_ update: PublicProfileUpdate) async throws -> PublicProfile
    func reportLearner(username: String, reason: ReportReason) async throws

    // Premium (FRONTEND_FLOW §16).
    /// Sends a verified StoreKit transaction (`jwsRepresentation`); the server answers with the plan it now grants.
    func syncAppStoreTransaction(signedTransaction: String) async throws -> PremiumPlan
    /// Only while `features.redeemEnabled`; otherwise the server answers 404.
    func redeem(code: String) async throws -> PremiumPlan

    // Learning journey and content reports (FRONTEND_FLOW §17–18).
    func learningJourney(period: JourneyPeriod) async throws -> LearningJourney
    /// One topic's new words in the period; `topic` is its id or `TopicNewWords.ownWordsKey` ("none").
    func learningJourneyWords(period: JourneyPeriod, topic: String?, limit: Int, offset: Int) async throws -> JourneyWordsPage
    func submitContentReport(_ report: ContentReportRequest) async throws -> ContentReportReceipt

    // Puzzle Challenge (FRONTEND_FLOW §19). Nothing here changes learning.
    func puzzleOverview() async throws -> PuzzleOverview
    func puzzleCollection() async throws -> PuzzleCollectionResponse
    /// Opens the ready turn (201), or returns the attempt still open (200).
    func openPuzzleTurn() async throws -> PuzzleAttemptPlan
    /// `grant` is "ad" or "ad_unavailable" when the overview says an ad is required.
    func replayPuzzleTurn(turnID: String, grant: String?) async throws -> PuzzleAttemptPlan
    /// `body` is sent as is: a retried commit must repeat the first attempt's bytes.
    func commitPuzzleAttempt(attemptID: String, body: Data) async throws -> PuzzleCommitResponse
    /// `picture` from 1.
    func placePuzzlePiece(setID: String, picture: Int, piece: Int) async throws -> PuzzlePlacementResponse

    // Year in Review (FRONTEND_FLOW §20). History only. Nil `year`: the season's year (no review out of season).
    func yearReview(year: Int?) async throws -> YearReviewResponse
}

/// Older test doubles and previews keep compiling: these calls just fail offline.
extension VocabAPI {
    func acknowledgeReviewLoad(backlog: Int) async throws {}
    func sendSessionFeedback(sessionID: String, load: SessionLoad) async throws -> SessionLoad { throw APIError.transport }
    func setNewWordOverride(value: Int, mode: NewWordOverrideMode, until: Date?) async throws -> NewWordOverride {
        throw APIError.transport
    }
    func clearNewWordOverride() async throws {}
    func setReviewPaused(collectionID: String, paused: Bool) async throws {}

    func rankingMeta() async throws -> RankingMeta { throw APIError.transport }
    func myRanking() async throws -> MyRanking { throw APIError.transport }
    func tierDetail() async throws -> TierDetail { throw APIError.transport }
    func leaderboard(_ view: LeaderboardView) async throws -> Leaderboard { throw APIError.transport }
    func rankingHistory(weeks: Int) async throws -> RankingHistory { throw APIError.transport }
    func markRankingIntroSeen() async throws {}
    func updatePublicProfile(_ update: PublicProfileUpdate) async throws -> PublicProfile { throw APIError.transport }
    func reportLearner(username: String, reason: ReportReason) async throws {}

    func syncAppStoreTransaction(signedTransaction: String) async throws -> PremiumPlan { throw APIError.transport }
    func redeem(code: String) async throws -> PremiumPlan { throw APIError.transport }

    func learningJourney(period: JourneyPeriod) async throws -> LearningJourney { throw APIError.transport }
    func learningJourneyWords(period: JourneyPeriod, topic: String?, limit: Int, offset: Int) async throws -> JourneyWordsPage { throw APIError.transport }
    func submitContentReport(_ report: ContentReportRequest) async throws -> ContentReportReceipt { throw APIError.transport }
    func yearReview(year: Int?) async throws -> YearReviewResponse { throw APIError.transport }

    func puzzleOverview() async throws -> PuzzleOverview { PuzzleOverview(state: .hidden) }
    func puzzleCollection() async throws -> PuzzleCollectionResponse { throw APIError.transport }
    func openPuzzleTurn() async throws -> PuzzleAttemptPlan { throw APIError.transport }
    func replayPuzzleTurn(turnID: String, grant: String?) async throws -> PuzzleAttemptPlan { throw APIError.transport }
    func commitPuzzleAttempt(attemptID: String, body: Data) async throws -> PuzzleCommitResponse { throw APIError.transport }
    func placePuzzlePiece(setID: String, picture: Int, piece: Int) async throws -> PuzzlePlacementResponse { throw APIError.transport }
}

extension VocabAPI {
    /// The library is ordered by last learned, so anything scanning it for due dates needs every page.
    func allWords(pageSize: Int = 100) async throws -> [WordProgress] {
        var result: [WordProgress] = []
        while true {
            let page = try await words(limit: pageSize, offset: result.count, query: nil)
            result += page
            if page.count < pageSize { return result }
        }
    }
}

struct LiveVocabAPI: VocabAPI {
    let client: APIClient
    /// The commit is idempotent, so it may retry harder than other requests.
    private static let commitRetries = 3
    private static let readRetries = 2
    /// The backend may wait on AI or speech generation, and allows itself about a minute.
    private static let customWordTimeout: TimeInterval = 70

    func hasStoredSession() async -> Bool { await client.hasStoredSession }

    func signUp(email: String, password: String) async throws -> SignupResult {
        let result: SignupResult = try await client.send(
            try post("auth/signup", Credentials(email: email, password: password), requiresAuth: false)
        )
        if let session = result.session {
            await client.store(session)
        }
        return result
    }

    func logIn(email: String, password: String) async throws {
        let session: AuthSession = try await client.send(
            try post("auth/login", Credentials(email: email, password: password), requiresAuth: false)
        )
        await client.store(session)
    }

    func logIn(googleIDToken: String, nonce: String?) async throws {
        let session: AuthSession = try await client.send(
            try post("auth/google", IDTokenCredentials(idToken: googleIDToken, nonce: nonce), requiresAuth: false)
        )
        await client.store(session)
    }

    func logIn(appleIDToken: String, nonce: String?) async throws {
        let session: AuthSession = try await client.send(
            try post("auth/apple", IDTokenCredentials(idToken: appleIDToken, nonce: nonce), requiresAuth: false)
        )
        await client.store(session)
    }

    func requestPasswordReset(email: String) async throws {
        _ = try await client.sendRaw(try post("auth/recover", PasswordReset(email: email), requiresAuth: false))
    }

    func resetPassword(email: String, code: String, newPassword: String) async throws {
        let session: AuthSession = try await client.send(
            try post("auth/recover/verify", ResetVerification(email: email, code: code, password: newPassword), requiresAuth: false)
        )
        await client.store(session)
    }

    func changePassword(current: String, new: String) async throws {
        var request = try post("me/password", PasswordChange(currentPassword: current, newPassword: new))
        request.method = .put
        let changed: PasswordChanged = try await client.send(request)
        // Changing the password ends every older session, this device's included.
        if let session = changed.session { await client.store(session) }
    }

    func signOut() async {
        await client.signOut()
    }

    func deleteAccount() async throws {
        _ = try await client.sendRaw(APIRequest(method: .delete, path: "me"))
    }

    func profile() async throws -> UserProfile {
        try await client.send(get("me"))
    }

    func updateLevels(_ level: CEFRLevel) async throws {
        var request = try post("me/levels", Levels(proficiencyLevel: level))
        request.method = .put
        _ = try await client.sendRaw(request)
    }

    func placementTest() async throws -> PlacementTest {
        try await client.send(get("me/placement-test"))
    }

    func updateSettings(_ settings: SettingsUpdate) async throws {
        var request = try post("me/settings", settings)
        request.method = .put
        _ = try await client.sendRaw(request)
    }

    func updateScope(_ scope: LearningScope) async throws {
        var request = try post("me/scope", scope)
        request.method = .put
        _ = try await client.sendRaw(request)
    }

    func catalog() async throws -> [CatalogCollection] {
        let response: CatalogResponse = try await client.send(get("catalog/collections"))
        return response.collections
    }

    func publicPlacementTest(locale: String) async throws -> PlacementTest {
        var request = get("public/placement-test", requiresAuth: false)
        request.query = [URLQueryItem(name: "explanationLocale", value: locale)]
        return try await client.send(request)
    }

    func publicCatalog(locale: String) async throws -> PublicCatalog {
        var request = get("public/catalog/collections", requiresAuth: false)
        request.query = [URLQueryItem(name: "locale", value: locale)]
        return try await client.send(request)
    }

    func publicWordCount(collectionID: String, topicIDs: [String], locale: String) async throws -> Int? {
        struct Response: Decodable { let totalWords: Int }
        var request = get("public/catalog/collections/\(collectionID)/word-count", requiresAuth: false)
        request.query = [URLQueryItem(name: "topicIds", value: topicIDs.joined(separator: ",")), URLQueryItem(name: "locale", value: locale)]
        let response: Response = try await client.send(request)
        return response.totalWords
    }

    func learnHome() async throws -> LearnHome {
        try await client.send(get("me/learn-home"))
    }

    func acknowledgeReviewLoad(backlog: Int) async throws {
        _ = try await client.sendRaw(try post("me/review-load/ack", ReviewLoadAck(backlog: backlog)))
    }

    func setNewWordOverride(value: Int, mode: NewWordOverrideMode, until: Date?) async throws -> NewWordOverride {
        var request = try post("me/new-word-override", OverrideRequest(value: value, mode: mode, until: until.map { $0.ISO8601Format() }))
        request.method = .put
        let response: OverrideResponse = try await client.send(request)
        return response.override
    }

    func clearNewWordOverride() async throws {
        _ = try await client.sendRaw(APIRequest(method: .delete, path: "me/new-word-override"))
    }

    func setReviewPaused(collectionID: String, paused: Bool) async throws {
        _ = try await client.sendRaw(APIRequest(method: paused ? .put : .delete, path: "me/review-pauses/\(collectionID)"))
    }

    func checkpointChallenges() async throws -> [CheckpointChallenge] {
        let response: CheckpointResponse = try await client.send(get("me/checkpoint-challenges"))
        return response.challenges
    }

    func journey(historyLimit: Int, before: Int?) async throws -> Journey {
        var request = get("me/journey")
        request.query = [URLQueryItem(name: "historyLimit", value: String(historyLimit))]
        if let before { request.query.append(URLQueryItem(name: "before", value: String(before))) }
        return try await client.send(request)
    }

    func words(limit: Int, offset: Int, query: String?) async throws -> [WordProgress] {
        var request = get("me/words")
        request.query = [
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset)),
        ]
        if let query, !query.isEmpty {
            request.query.append(URLQueryItem(name: "q", value: query))
        }
        let response: WordsResponse = try await client.send(request)
        return response.words
    }

    func wordStats() async throws -> WordStats {
        try await client.send(get("me/words/stats"))
    }

    func wordDetail(id: String) async throws -> WordDetail {
        try await client.send(get("words/\(id)"))
    }

    /// Not retried here: every generation counts against the learner's daily allowance.
    func lookupCustomWord(_ query: CustomWordQuery) async throws -> CustomWordLookup {
        var request = try post("custom-words/lookup", query)
        request.timeout = Self.customWordTimeout
        return try await client.send(request)
    }

    func addCustomWord(_ addition: CustomWordAddition) async throws -> CustomWordAdded {
        var request = try post("custom-words", addition)
        request.timeout = Self.customWordTimeout
        return try await client.send(request)
    }

    func customWords() async throws -> [CustomWord] {
        let response: CustomWordsResponse = try await client.send(get("custom-words"))
        return response.words
    }

    func removeCustomWord(meaningID: String) async throws {
        _ = try await client.sendRaw(APIRequest(method: .delete, path: "custom-words/\(meaningID)"))
    }

    func overrideCustomWord(meaningID: String, edits: CustomWordEdits) async throws {
        var request = try post("custom-words/\(meaningID)/override", edits)
        request.method = .put
        _ = try await client.sendRaw(request)
    }

    func clearCustomWordOverride(meaningID: String) async throws {
        _ = try await client.sendRaw(APIRequest(method: .delete, path: "custom-words/\(meaningID)/override"))
    }

    func planSession(_ request: PlanRequest) async throws -> SessionPlan {
        try await client.send(try post("sessions/plan", request))
    }

    func assessRecording(sessionID: String, taskID: String, audio: RecordedAudio) async throws -> RecordingAssessment {
        var form = MultipartForm()
        form.addField(name: "taskId", value: taskID)
        form.addFile(name: "audio", filename: "recording.wav", contentType: audio.contentType, data: audio.data)
        var request = APIRequest(method: .post, path: "sessions/\(sessionID)/recording-assess")
        request.body = form.finished()
        request.contentType = form.contentType
        return try await client.send(request)
    }

    func commitSession(sessionID: String, body: Data) async throws -> CommitResponse {
        var request = APIRequest(method: .post, path: "sessions/\(sessionID)/commit")
        request.body = body
        request.retries = Self.commitRetries
        return try await client.send(request)
    }

    func commitStatus(sessionID: String) async throws -> CommitStatus {
        try await client.send(get("sessions/\(sessionID)/commit-status"))
    }

    func sendSessionFeedback(sessionID: String, load: SessionLoad) async throws -> SessionLoad {
        var request = try post("sessions/\(sessionID)/feedback", SessionFeedback(load: load))
        // The server keeps the first answer, so a retry is safe.
        request.retries = Self.readRetries
        let response: SessionFeedback = try await client.send(request)
        return response.load
    }

    func challengeMap() async throws -> ChallengeMap {
        try await client.send(get("me/challenge-map"))
    }

    func issueChallengeRun(chapterNo: Int, levelNo: Int) async throws -> ChallengeRunPlan {
        try await client.send(post("challenge/chapters/\(chapterNo)/levels/\(levelNo)/runs", IssueChallengeRunBody()))
    }

    func startChallengeRun(runID: String) async throws {
        // Idempotent on the server, so it may retry.
        var request = emptyPost("challenge/runs/\(runID)/start")
        request.retries = Self.commitRetries
        _ = try await client.sendRaw(request)
    }

    func commitChallengeRun(runID: String, body: Data) async throws -> ChallengeCommitResponse {
        var request = APIRequest(method: .post, path: "challenge/runs/\(runID)/commit")
        request.body = body
        request.retries = Self.commitRetries
        return try await client.send(request)
    }

    func challengeRunStatus(runID: String) async throws -> ChallengeRunStatus {
        try await client.send(get("challenge/runs/\(runID)/status"))
    }

    func quitChallengeRun(runID: String) async throws {
        _ = try await client.sendRaw(emptyPost("challenge/runs/\(runID)/quit"))
    }

    func rankingMeta() async throws -> RankingMeta {
        try await client.send(get("ranking/meta"))
    }

    func myRanking() async throws -> MyRanking {
        try await client.send(get("me/ranking"))
    }

    func tierDetail() async throws -> TierDetail {
        try await client.send(get("me/tier"))
    }

    func leaderboard(_ view: LeaderboardView) async throws -> Leaderboard {
        var request = get("ranking/leaderboard")
        request.query = [URLQueryItem(name: "view", value: view.rawValue)]
        return try await client.send(request)
    }

    func rankingHistory(weeks: Int) async throws -> RankingHistory {
        var request = get("me/ranking/history")
        request.query = [URLQueryItem(name: "weeks", value: String(weeks))]
        return try await client.send(request)
    }

    func markRankingIntroSeen() async throws {
        _ = try await client.sendRaw(emptyPost("me/ranking/intro-seen"))
    }

    func updatePublicProfile(_ update: PublicProfileUpdate) async throws -> PublicProfile {
        var request = try post("me/profile", update)
        request.method = .put
        return try await client.send(request)
    }

    func reportLearner(username: String, reason: ReportReason) async throws {
        _ = try await client.sendRaw(try post("ranking/reports", LearnerReport(username: username, reason: reason)))
    }

    func learningJourney(period: JourneyPeriod) async throws -> LearningJourney {
        var request = get("me/learning-journey")
        request.query = [URLQueryItem(name: "period", value: period.rawValue)]
        return try await client.send(request)
    }

    func yearReview(year: Int?) async throws -> YearReviewResponse {
        var request = get("me/year-review")
        if let year { request.query = [URLQueryItem(name: "year", value: String(year))] }
        return try await client.send(request)
    }

    func learningJourneyWords(period: JourneyPeriod, topic: String?, limit: Int, offset: Int) async throws -> JourneyWordsPage {
        var request = get("me/learning-journey/words")
        request.query = [
            URLQueryItem(name: "period", value: period.rawValue),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset)),
        ]
        // No topic: every new word of the period.
        if let topic { request.query.append(URLQueryItem(name: "topicId", value: topic)) }
        return try await client.send(request)
    }

    /// Safe to retry: the server replays its first answer for the same `clientReportId`.
    func submitContentReport(_ report: ContentReportRequest) async throws -> ContentReportReceipt {
        var request = try post("me/content-reports", report)
        request.retries = Self.readRetries
        return try await client.send(request)
    }

    func syncAppStoreTransaction(signedTransaction: String) async throws -> PremiumPlan {
        var request = try post("me/subscriptions/appstore", AppStoreSync(signedTransaction: signedTransaction))
        // The server applies it idempotently, so a retry is safe.
        request.retries = Self.commitRetries
        return try await client.send(request)
    }

    func redeem(code: String) async throws -> PremiumPlan {
        try await client.send(try post("me/redeem", RedeemRequest(code: code)))
    }

    /// A POST whose body is `{}`.
    func puzzleOverview() async throws -> PuzzleOverview {
        try await client.send(get("me/puzzle"))
    }

    func puzzleCollection() async throws -> PuzzleCollectionResponse {
        try await client.send(get("me/puzzle/collection"))
    }

    func openPuzzleTurn() async throws -> PuzzleAttemptPlan {
        // Safe to repeat: the server returns the attempt it already opened.
        var request = emptyPost("puzzle/turns")
        request.retries = Self.readRetries
        return try await client.send(request)
    }

    func replayPuzzleTurn(turnID: String, grant: String?) async throws -> PuzzleAttemptPlan {
        var request = try post("puzzle/turns/\(turnID)/replay", PuzzleReplayBody(grant: grant))
        request.retries = Self.readRetries
        return try await client.send(request)
    }

    func commitPuzzleAttempt(attemptID: String, body: Data) async throws -> PuzzleCommitResponse {
        var request = APIRequest(method: .post, path: "puzzle/attempts/\(attemptID)/commit")
        request.body = body
        request.retries = Self.commitRetries
        return try await client.send(request)
    }

    func placePuzzlePiece(setID: String, picture: Int, piece: Int) async throws -> PuzzlePlacementResponse {
        // Placing a piece already placed answers as before, so a retry is safe.
        var request = try post("puzzle/placements", PuzzlePlacementBody(setId: setID, picture: picture, piece: piece))
        request.retries = Self.readRetries
        return try await client.send(request)
    }

    private struct PuzzleReplayBody: Encodable {
        let grant: String?
    }

    private struct PuzzlePlacementBody: Encodable {
        let setId: String
        let picture: Int
        let piece: Int
    }

    private func emptyPost(_ path: String) -> APIRequest {
        var request = APIRequest(method: .post, path: path)
        request.body = Data("{}".utf8)
        return request
    }

    private func get(_ path: String, requiresAuth: Bool = true) -> APIRequest {
        APIRequest(method: .get, path: path, requiresAuth: requiresAuth, retries: Self.readRetries)
    }

    private func post(_ path: String, _ body: some Encodable, requiresAuth: Bool = true) throws -> APIRequest {
        var request = APIRequest(method: .post, path: path, requiresAuth: requiresAuth)
        request.body = try JSONEncoder().encode(body)
        return request
    }

    private struct Credentials: Encodable {
        let email: String
        let password: String
    }

    private struct IDTokenCredentials: Encodable {
        let idToken: String
        let nonce: String?
    }

    private struct PasswordReset: Encodable {
        let email: String
    }

    private struct ResetVerification: Encodable {
        let email: String
        let code: String
        let password: String
    }

    private struct PasswordChange: Encodable {
        let currentPassword: String
        let newPassword: String
    }

    /// `session` is missing on an older backend.
    private struct PasswordChanged: Decodable {
        let session: AuthSession?
    }

    private struct Levels: Encodable {
        let proficiencyLevel: CEFRLevel
    }

    private struct CatalogResponse: Decodable {
        let collections: [CatalogCollection]
    }

    private struct SessionFeedback: Codable {
        let load: SessionLoad
    }

    private struct ReviewLoadAck: Encodable {
        let backlog: Int
    }

    private struct OverrideRequest: Encodable {
        let value: Int
        let mode: NewWordOverrideMode
        let until: String?
    }

    private struct OverrideResponse: Decodable {
        let override: NewWordOverride
    }

    private struct CheckpointResponse: Decodable {
        let challenges: [CheckpointChallenge]
    }

    private struct WordsResponse: Decodable {
        let words: [WordProgress]
    }

    private struct CustomWordsResponse: Decodable {
        let words: [CustomWord]
    }

    private struct LearnerReport: Encodable {
        let username: String
        let reason: ReportReason
    }

    private struct AppStoreSync: Encodable {
        let signedTransaction: String
    }

    private struct RedeemRequest: Encodable {
        let code: String
    }
}

/// Answers every call with nothing, for previews and tests that don't exercise the backend.
struct OfflineVocabAPI: VocabAPI {
    func hasStoredSession() async -> Bool { true }
    func signUp(email: String, password: String) async throws -> SignupResult {
        SignupResult(session: nil, confirmationRequired: true)
    }
    func logIn(email: String, password: String) async throws {}
    func logIn(googleIDToken: String, nonce: String?) async throws {}
    func logIn(appleIDToken: String, nonce: String?) async throws {}
    func requestPasswordReset(email: String) async throws {}
    func resetPassword(email: String, code: String, newPassword: String) async throws {}
    func changePassword(current: String, new: String) async throws {}
    func signOut() async {}
    func deleteAccount() async throws {}

    func profile() async throws -> UserProfile { throw APIError.transport }
    func updateLevels(_ level: CEFRLevel) async throws {}
    func placementTest() async throws -> PlacementTest { PlacementTest(minCorrectRatio: 1, questions: []) }
    func publicPlacementTest(locale: String) async throws -> PlacementTest { PlacementTest(minCorrectRatio: 1, questions: []) }
    func publicCatalog(locale: String) async throws -> PublicCatalog { PublicCatalog(collections: try await catalog()) }
    func updateSettings(_ settings: SettingsUpdate) async throws {}
    func updateScope(_ scope: LearningScope) async throws {}
    func catalog() async throws -> [CatalogCollection] {
        TopicCatalog.collections.map { collection in
            CatalogCollection(
                id: collection.id,
                slug: collection.id,
                title: collection.name,
                description: collection.summary,
                topics: collection.topics.map { CatalogTopic(id: $0.id, slug: $0.id, title: $0.name, description: nil) }
            )
        }
    }

    func learnHome() async throws -> LearnHome {
        LearnHome(dueCount: 0, checkpointAvailable: 0, checkpointSessionsDone: 0, checkpointSessionsRequired: 7, learnedTotal: 0)
    }
    func checkpointChallenges() async throws -> [CheckpointChallenge] { [] }
    func journey(historyLimit: Int, before: Int?) async throws -> Journey { .preview }
    func words(limit: Int, offset: Int, query: String?) async throws -> [WordProgress] { [] }
    func wordStats() async throws -> WordStats { WordStats(learnedWords: 0, needPracticeWords: 0) }
    func wordDetail(id: String) async throws -> WordDetail { throw APIError.transport }

    func lookupCustomWord(_ query: CustomWordQuery) async throws -> CustomWordLookup { .invalid }
    func addCustomWord(_ addition: CustomWordAddition) async throws -> CustomWordAdded { throw APIError.transport }
    func customWords() async throws -> [CustomWord] { [] }
    func removeCustomWord(meaningID: String) async throws {}
    func overrideCustomWord(meaningID: String, edits: CustomWordEdits) async throws {}
    func clearCustomWordOverride(meaningID: String) async throws {}

    func planSession(_ request: PlanRequest) async throws -> SessionPlan {
        SessionPlan(sessionID: nil, mode: request.mode, steps: [])
    }
    func assessRecording(sessionID: String, taskID: String, audio: RecordedAudio) async throws -> RecordingAssessment {
        throw APIError.transport
    }
    func commitSession(sessionID: String, body: Data) async throws -> CommitResponse { throw APIError.transport }
    func commitStatus(sessionID: String) async throws -> CommitStatus { throw APIError.transport }

    func challengeMap() async throws -> ChallengeMap { .preview }
    func issueChallengeRun(chapterNo: Int, levelNo: Int) async throws -> ChallengeRunPlan { .sandbox() }
    func startChallengeRun(runID: String) async throws {}
    func commitChallengeRun(runID: String, body: Data) async throws -> ChallengeCommitResponse { throw APIError.transport }
    func challengeRunStatus(runID: String) async throws -> ChallengeRunStatus { throw APIError.transport }
    func quitChallengeRun(runID: String) async throws {}
}

extension VocabAPI {
    func publicWordCount(collectionID: String, topicIDs: [String], locale: String) async throws -> Int? { nil }
}
