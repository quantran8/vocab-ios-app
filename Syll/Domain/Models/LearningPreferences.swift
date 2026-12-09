import Foundation

/// What the learner chose during onboarding. Weekdays use `Calendar` numbering (1 = Sunday … 7 = Saturday).
struct LearningPreferences: Codable, Equatable {
    /// Matches the backend's `dailyNewWordGoal` limits.
    static let wordsPerDayRange = 1...30
    /// Matches the backend's `reviewsPerSession` limits.
    static let reviewsPerSessionRange = 1...50
    /// Floor for the unset value, which follows `wordsPerDay` (backend `followMin`).
    static let reviewsPerSessionFollowMin = 5
    static let allWeekdays: Set<Int> = Set(1...7)
    /// Auto mode's lengths (backend `sessionMinutes`).
    static let sessionMinuteChoices = [5, 10, 15]
    static let defaultSessionMinutes = 10

    /// One collection at a time; `topicIDs` always belong to it.
    var collectionID: String
    /// Topic-organised collections: the topics the learner chose. Level-organised ones learn the whole collection,
    /// so this holds every topic and the learner never edits it.
    var topicIDs: Set<String>
    /// Level-organised collections only: topics whose new words come first, then the rest. Optional and empty by
    /// default; it orders, it never filters, so the collection can't run dry. Device-only until the backend takes it.
    var priorityTopicIDs: Set<String> = []
    /// Topic collections only: finish one chosen topic before the next, in `topicOrder`. Off by default, when new
    /// words come from every chosen topic at once.
    var sequentialTopics = false
    /// The order for `sequentialTopics`. May hold stale or missing ids; read it through `orderedTopicIDs`.
    var topicOrder: [String] = []
    /// New words per session in fixed mode. Kept while in auto mode so switching back restores it.
    var wordsPerDay: Int
    /// Auto mode's session length; nil means fixed mode (`wordsPerDay` new words, kept exactly).
    var sessionMinutes: Int?
    /// Daily adds up to three further meanings of words the learner knows well (backend `expandKnownWords`).
    var expandKnownWords: Bool = true
    /// Nil follows `wordsPerDay` (see `effectiveReviewsPerSession`).
    var reviewsPerSession: Int?
    /// Read-aloud tasks in Daily (backend `dailySpeaking`, off by default). Practice only: never moves progress.
    var dailySpeaking: Bool
    var learningDays: Set<Int>
    var reminderEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int

    private enum CodingKeys: String, CodingKey {
        case collectionID, topicIDs, priorityTopicIDs, sequentialTopics, topicOrder, wordsPerDay, sessionMinutes, expandKnownWords, reviewsPerSession, dailySpeaking, learningDays, reminderEnabled, reminderHour, reminderMinute
    }

    static let `default` = LearningPreferences(
        collectionID: "everyday",
        topicIDs: ["everyday-english", "travel"],
        wordsPerDay: 5,
        sessionMinutes: defaultSessionMinutes,
        expandKnownWords: true,
        reviewsPerSession: nil,
        dailySpeaking: false,
        learningDays: [2, 3, 4, 5, 6],
        reminderEnabled: true,
        reminderHour: 20,
        reminderMinute: 0
    )

    var collection: VocabCollection? { TopicCatalog.collection(id: collectionID) }

    var isByLevel: Bool { collection?.isByLevel == true }

    var isComplete: Bool {
        collection != nil && !topicIDs.isEmpty && !learningDays.isEmpty && Self.wordsPerDayRange.contains(wordsPerDay)
    }

    var isEveryDay: Bool { learningDays == Self.allWeekdays }
    var isAutoSize: Bool { sessionMinutes != nil }
    /// Sessions per Journey segment: one per learning day.
    var weeklySessionGoal: Int { learningDays.count }

    /// Today's date at the reminder time; only the hour and minute are meaningful.
    var reminderDate: Date {
        Calendar.current.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: .now) ?? .now
    }

    /// The backend's rule: the chosen number, else the new-word goal but never below the minimum.
    var effectiveReviewsPerSession: Int {
        reviewsPerSession ?? max(wordsPerDay, Self.reviewsPerSessionFollowMin)
    }

    mutating func adjustReviewsPerSession(by amount: Int) {
        let range = Self.reviewsPerSessionRange
        reviewsPerSession = min(range.upperBound, max(range.lowerBound, effectiveReviewsPerSession + amount))
    }

    mutating func adjustWordsPerDay(by amount: Int) {
        let range = Self.wordsPerDayRange
        wordsPerDay = min(range.upperBound, max(range.lowerBound, wordsPerDay + amount))
    }

    /// Topics are collection-specific, so switching collections starts the topic choice over.
    mutating func selectCollection(_ id: String) {
        guard id != collectionID, TopicCatalog.collection(id: id) != nil else { return }
        collectionID = id
        sequentialTopics = false
        topicOrder = []
        // A level collection is learned whole; a topic collection starts with nothing chosen.
        topicIDs = TopicCatalog.collection(id: id).flatMap { $0.isByLevel ? $0.topicIDs : nil } ?? []
        priorityTopicIDs = []
    }

    /// Adds or removes a priority topic. Never limited: a cap would be a hidden threshold.
    mutating func togglePriorityTopic(_ id: String) {
        guard isByLevel, collection?.topicIDs.contains(id) == true else { return }
        if priorityTopicIDs.contains(id) { priorityTopicIDs.remove(id) } else { priorityTopicIDs.insert(id) }
    }

    /// The chosen topics in learning order: `topicOrder` first, then any chosen topic it lacks in catalog order.
    var orderedTopicIDs: [String] {
        let chosen = collection?.topics.map(\.id).filter { topicIDs.contains($0) } ?? []
        let ordered = topicOrder.filter { chosen.contains($0) }
        return ordered + chosen.filter { !ordered.contains($0) }
    }

    /// What is sent as the scope's topics: in learning order when learning one by one.
    var scopeTopicIDs: [String] {
        sequentialTopics ? orderedTopicIDs : Array(topicIDs)
    }

    /// Learning one by one needs two topics to order, and only a topic collection has them to choose.
    var canLearnSequentially: Bool { !isByLevel && topicIDs.count >= 2 }

    mutating func moveTopic(from offsets: IndexSet, to destination: Int) {
        var order = orderedTopicIDs
        order.move(fromOffsets: offsets, toOffset: destination)
        topicOrder = order
    }

    /// Priority topics in catalog order.
    var priorityTopics: [Topic] {
        collection?.topics.filter { priorityTopicIDs.contains($0.id) } ?? []
    }

    /// Adds or removes a topic. Never limited: the free plan limits new words, not topics.
    mutating func toggleTopic(_ id: String) {
        guard collection?.topicIDs.contains(id) == true else { return }
        if topicIDs.contains(id) {
            topicIDs.remove(id)
        } else {
            topicIDs.insert(id)
            // A newly chosen topic comes last in the order.
            if sequentialTopics { topicOrder = orderedTopicIDs.filter { $0 != id } + [id] }
        }
        if topicIDs.count < 2 { sequentialTopics = false }
    }

    var hasAllTopics: Bool {
        guard let collection else { return false }
        return topicIDs == collection.topicIDs
    }

    /// "Select all" when some topics are missing, "Clear all" when all are selected.
    mutating func toggleAllTopics() {
        topicIDs = hasAllTopics ? [] : collection?.topicIDs ?? []
        if topicIDs.count < 2 { sequentialTopics = false }
    }

    mutating func toggleDay(_ weekday: Int) {
        guard Self.allWeekdays.contains(weekday) else { return }
        if learningDays.contains(weekday) { learningDays.remove(weekday) } else { learningDays.insert(weekday) }
    }

    /// "Every day" when some days are missing, "Clear all" when all are selected.
    mutating func toggleEveryDay() {
        learningDays = isEveryDay ? [] : Self.allWeekdays
    }
}

extension LearningPreferences {
    /// Plans saved before collections existed have no `collectionID`: file them under the collection of
    /// the first collection holding any of their topics and drop topics from other collections.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let topicIDs = try container.decode(Set<String>.self, forKey: .topicIDs)
        if let collectionID = try container.decodeIfPresent(String.self, forKey: .collectionID) {
            self.collectionID = collectionID
            self.topicIDs = topicIDs
        } else {
            let collection = TopicCatalog.collections.first { !$0.topicIDs.isDisjoint(with: topicIDs) }
            self.collectionID = collection?.id ?? Self.default.collectionID
            self.topicIDs = topicIDs.intersection(collection?.topicIDs ?? [])
        }
        sequentialTopics = try container.decodeIfPresent(Bool.self, forKey: .sequentialTopics) ?? false
        topicOrder = try container.decodeIfPresent([String].self, forKey: .topicOrder) ?? []
        priorityTopicIDs = (try container.decodeIfPresent(Set<String>.self, forKey: .priorityTopicIDs) ?? []).intersection(self.topicIDs)
        wordsPerDay = min(try container.decode(Int.self, forKey: .wordsPerDay), Self.wordsPerDayRange.upperBound)
        // A plan saved before auto mode existed was a fixed goal.
        sessionMinutes = try container.decodeIfPresent(Int.self, forKey: .sessionMinutes)
        expandKnownWords = try container.decodeIfPresent(Bool.self, forKey: .expandKnownWords) ?? true
        reviewsPerSession = try container.decodeIfPresent(Int.self, forKey: .reviewsPerSession)
        dailySpeaking = try container.decodeIfPresent(Bool.self, forKey: .dailySpeaking) ?? false
        learningDays = try container.decode(Set<Int>.self, forKey: .learningDays)
        reminderEnabled = try container.decode(Bool.self, forKey: .reminderEnabled)
        reminderHour = try container.decode(Int.self, forKey: .reminderHour)
        reminderMinute = try container.decode(Int.self, forKey: .reminderMinute)
    }
}
