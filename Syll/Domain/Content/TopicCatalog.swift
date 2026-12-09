import Foundation
import Observation
import UIKit

struct Topic: Identifiable, Hashable {
    let id: String
    let name: String
    let systemImage: String
    /// Distinct meanings learned and in total; nil until the backend's catalog arrives.
    var learned: Int? = nil
    var total: Int? = nil
    /// Distinct words, the unit the screens count in; nil until the backend sends it.
    var totalWords: Int? = nil

    /// Every meaning learned. Computed live, so a topic that gains content stops being finished.
    var isFinished: Bool { (total ?? 0) > 0 && learned == total }
}

/// One CEFR level of a level-organised collection (`CatalogLevel`, as the screens use it).
struct LevelSummary: Hashable {
    let level: CEFRLevel
    var totalWords: Int? = nil
    var learnedWords: Int? = nil
    var featuredTopics: [String] = []
    var otherTopicCount: Int = 0
    var topics: [LevelTopicProgress] = []
}

/// A topic's words at one level.
struct LevelTopicProgress: Hashable {
    let topicID: String
    var totalWords: Int = 0
    var learnedWords: Int = 0
}

/// A vocabulary track such as Everyday or IELTS. Each is divided one way only: by level (the learner states a
/// vocabulary level, topics sit inside each level) or by topic (the learner picks topics, there is no level).
struct VocabCollection: Identifiable, Hashable {
    enum Organization: Hashable {
        case level, topic
    }

    let id: String
    let name: String
    let summary: String
    let systemImage: String
    let topics: [Topic]
    var learned: Int? = nil
    var total: Int? = nil
    /// The backend's slug ("business-work"); nil for the bundled catalog, whose ids are the slugs.
    var slug: String? = nil
    /// The backend's mark colour as `0xRRGGBB`; nil means `CollectionMarkColor` falls back to the slug.
    var markHex: UInt32? = nil
    var organization: Organization = .topic
    var totalWords: Int? = nil
    var learnedWords: Int? = nil
    /// Level collections: one entry per level the backend described, in A1 → C2 order.
    var levels: [LevelSummary] = []
    /// "A1–C2" as the server computed it (a level with very few words doesn't stretch it); nil from an older backend.
    var levelRange: String? = nil

    var topicIDs: Set<String> { Set(topics.map(\.id)) }
    var isByLevel: Bool { organization == .level }

    func levelSummary(_ level: CEFRLevel) -> LevelSummary? { levels.first { $0.level == level } }
    var isFinished: Bool { (total ?? 0) > 0 && learned == total }
}

/// The live taxonomy. `@Observable` so screens update when the backend's catalog arrives.
@Observable
private final class CatalogState {
    var collections: [VocabCollection]

    init(collections: [VocabCollection]) {
        self.collections = collections
    }
}

/// Starts as the bundled taxonomy, which previews and tests use and which also supplies icons;
/// `update(with:)` swaps in the backend's, whose ids are the ones `PUT /me/scope` accepts.
/// Topic ids are unique across collections; Everyday keeps the original unprefixed ids.
enum TopicCatalog {
    private static let state = CatalogState(collections: bundled)

    static var collections: [VocabCollection] { state.collections }

    static func update(with catalog: [CatalogCollection]) {
        state.collections = catalog.map { collection in
            VocabCollection(
                id: collection.id,
                name: collection.title,
                summary: collection.description ?? "",
                systemImage: icon(slug: collection.slug, fallback: "square.stack"),
                topics: collection.topics.map { topic in
                    Topic(id: topic.id, name: topic.title,
                          systemImage: symbol(topic.iosIcon) ?? icon(slug: topic.slug, fallback: "tag"),
                          learned: topic.learnedMeanings, total: topic.totalMeanings, totalWords: topic.totalWords)
                },
                learned: collection.learnedMeanings,
                total: collection.totalMeanings,
                slug: collection.slug,
                markHex: hex(collection.color),
                organization: organization(of: collection),
                totalWords: collection.totalWords,
                learnedWords: collection.learnedWords,
                levels: (collection.levels ?? []).sorted { $0.level.rawValue < $1.level.rawValue }.map { level in
                    // The server sends ids; the names come from the collection's own topics.
                    let featured = (level.featuredTopicIds ?? []).compactMap { id in collection.topics.first { $0.id == id }?.title }
                    return LevelSummary(level: level.level, totalWords: level.totalWords, learnedWords: level.learnedWords,
                                 featuredTopics: featured, otherTopicCount: max((level.topicCount ?? 0) - featured.count, 0),
                                 topics: (level.topics ?? []).map { LevelTopicProgress(topicID: $0.topicId, totalWords: $0.totalWords ?? 0, learnedWords: $0.learnedWords ?? 0) })
                },
                levelRange: collection.levelRange.map { $0.from == $0.to ? $0.from.rawValue : "\($0.from.rawValue)–\($0.to.rawValue)" }
            )
        }
    }

    /// The backend's `organizedBy`; an older backend sends none, and Everyday is the one collection divided by level.
    private static func organization(of collection: CatalogCollection) -> VocabCollection.Organization {
        switch collection.organizedBy {
        case "level": .level
        case "topic": .topic
        default: collection.slug == "everyday" ? .level : .topic
        }
    }

    /// A topic's symbol from the backend's `iosIcon`, else the catalog's (or the bundled one) for that id, else "tag".
    static func systemImage(iosIcon: String?, topicID: String?) -> String {
        if let symbol = symbol(iosIcon) { return symbol }
        if let topicID, let topic = collections.lazy.flatMap(\.topics).first(where: { $0.id == topicID }) {
            return topic.systemImage
        }
        return "tag"
    }

    /// An admin-set symbol this iOS version lacks would render blank, so it is dropped.
    private static func symbol(_ name: String?) -> String? {
        guard let name, UIImage(systemName: name) != nil else { return nil }
        return name
    }

    /// `#RRGGBB` → `0xRRGGBB`; nil for anything else.
    static func hex(_ value: String?) -> UInt32? {
        guard let value, value.count == 7, value.hasPrefix("#"), value.dropFirst().allSatisfy(\.isHexDigit) else { return nil }
        return UInt32(value.dropFirst(), radix: 16)
    }

    /// Without a backend icon (collections, or a topic with none), a slug matching a bundled entry reuses its symbol.
    private static func icon(slug: String, fallback: String) -> String {
        bundled.first { $0.id == slug }?.systemImage
            ?? bundled.lazy.flatMap(\.topics).first { $0.id == slug }?.systemImage
            // "business-work" → the bundled "business".
            ?? bundled.first { slug.hasPrefix($0.id + "-") }?.systemImage
            ?? fallback
    }

    private static let bundled: [VocabCollection] = [
        VocabCollection(
            id: "everyday",
            name: String(localized: "Everyday", bundle: .appLanguage),
            summary: String(localized: "Words for daily conversations and life", bundle: .appLanguage),
            systemImage: "sun.max",
            topics: [
                Topic(id: "everyday-english", name: String(localized: "Everyday English", bundle: .appLanguage), systemImage: "text.bubble"),
                Topic(id: "travel", name: String(localized: "Travel", bundle: .appLanguage), systemImage: "airplane"),
                Topic(id: "food-drink", name: String(localized: "Food & Drink", bundle: .appLanguage), systemImage: "fork.knife"),
                Topic(id: "health", name: String(localized: "Health", bundle: .appLanguage), systemImage: "cross.case"),
                Topic(id: "communication", name: String(localized: "Communication", bundle: .appLanguage), systemImage: "bubble.left.and.bubble.right"),
                Topic(id: "shopping", name: String(localized: "Shopping", bundle: .appLanguage), systemImage: "cart"),
                Topic(id: "home", name: String(localized: "Home", bundle: .appLanguage), systemImage: "house"),
                Topic(id: "sports", name: String(localized: "Sports", bundle: .appLanguage), systemImage: "figure.run"),
                Topic(id: "art-music", name: String(localized: "Art & Music", bundle: .appLanguage), systemImage: "music.note"),
            ],
            organization: .level
        ),
        VocabCollection(
            id: "ielts",
            name: String(localized: "IELTS", bundle: .appLanguage),
            summary: String(localized: "Academic vocabulary for a higher band score", bundle: .appLanguage),
            systemImage: "graduationcap",
            topics: [
                Topic(id: "ielts-education", name: String(localized: "Education", bundle: .appLanguage), systemImage: "books.vertical"),
                Topic(id: "ielts-environment", name: String(localized: "Environment", bundle: .appLanguage), systemImage: "leaf"),
                Topic(id: "ielts-technology", name: String(localized: "Technology", bundle: .appLanguage), systemImage: "cpu"),
                Topic(id: "ielts-health", name: String(localized: "Health", bundle: .appLanguage), systemImage: "cross.case"),
                Topic(id: "ielts-society", name: String(localized: "Society", bundle: .appLanguage), systemImage: "person.3"),
                Topic(id: "ielts-science", name: String(localized: "Science", bundle: .appLanguage), systemImage: "atom"),
                Topic(id: "ielts-culture", name: String(localized: "Culture", bundle: .appLanguage), systemImage: "globe"),
                Topic(id: "ielts-economy", name: String(localized: "Economy", bundle: .appLanguage), systemImage: "chart.line.uptrend.xyaxis"),
            ]
        ),
        VocabCollection(
            id: "toeic",
            name: String(localized: "TOEIC", bundle: .appLanguage),
            summary: String(localized: "Workplace English that shows up on the test", bundle: .appLanguage),
            systemImage: "checkmark.seal",
            topics: [
                Topic(id: "toeic-office", name: String(localized: "Office", bundle: .appLanguage), systemImage: "building.2"),
                Topic(id: "toeic-meetings", name: String(localized: "Meetings", bundle: .appLanguage), systemImage: "person.2"),
                Topic(id: "toeic-hiring", name: String(localized: "Hiring", bundle: .appLanguage), systemImage: "person.badge.plus"),
                Topic(id: "toeic-purchasing", name: String(localized: "Purchasing", bundle: .appLanguage), systemImage: "cart"),
                Topic(id: "toeic-travel", name: String(localized: "Business travel", bundle: .appLanguage), systemImage: "airplane"),
                Topic(id: "toeic-dining", name: String(localized: "Dining out", bundle: .appLanguage), systemImage: "fork.knife"),
                Topic(id: "toeic-finance", name: String(localized: "Finance", bundle: .appLanguage), systemImage: "creditcard"),
            ]
        ),
        VocabCollection(
            id: "business",
            name: String(localized: "Business", bundle: .appLanguage),
            summary: String(localized: "Professional language for work and career", bundle: .appLanguage),
            systemImage: "briefcase",
            topics: [
                Topic(id: "business", name: String(localized: "General business", bundle: .appLanguage), systemImage: "briefcase"),
                Topic(id: "workplace", name: String(localized: "Workplace", bundle: .appLanguage), systemImage: "building.2"),
                Topic(id: "marketing", name: String(localized: "Marketing", bundle: .appLanguage), systemImage: "megaphone"),
                Topic(id: "finance", name: String(localized: "Finance", bundle: .appLanguage), systemImage: "creditcard"),
                Topic(id: "interviews", name: String(localized: "Interviews", bundle: .appLanguage), systemImage: "person.2"),
                Topic(id: "negotiation", name: String(localized: "Negotiation", bundle: .appLanguage), systemImage: "arrow.left.arrow.right"),
                Topic(id: "productivity", name: String(localized: "Productivity", bundle: .appLanguage), systemImage: "checklist"),
            ]
        ),
    ]

    static func collection(id: String) -> VocabCollection? {
        collections.first { $0.id == id }
    }

    static func topic(id: String) -> Topic? {
        collections.lazy.flatMap(\.topics).first { $0.id == id }
    }

    /// Selected topics in catalog order.
    static func topics(ids: Set<String>) -> [Topic] {
        collections.flatMap(\.topics).filter { ids.contains($0.id) }
    }
}
