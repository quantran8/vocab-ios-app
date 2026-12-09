import XCTest
@testable import Syll

/// The scope-and-level wire format (backend FRONTEND_FLOW §3.2).
final class ScopeAndLevelWireTests: XCTestCase {
    private func json(_ object: Encodable) throws -> [String: Any] {
        let data = try JSONEncoder().encode(AnyEncodable(object))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private struct AnyEncodable: Encodable {
        let value: Encodable
        init(_ value: Encodable) { self.value = value }
        func encode(to encoder: Encoder) throws { try value.encode(to: encoder) }
    }

    func testALevelCollectionSendsOnlyPriorityTopics() throws {
        var plan = LearningPreferences.default
        plan.togglePriorityTopic("travel")
        let body = try json(LearningScope(plan: plan))
        XCTAssertEqual(Set(body.keys), ["collectionId", "priorityTopicIds"])
        XCTAssertEqual(body["priorityTopicIds"] as? [String], ["travel"])
    }

    func testATopicCollectionSendsTopicsInOrderAndTheFlag() throws {
        var plan = LearningPreferences.default
        plan.selectCollection("business")
        plan.toggleTopic("finance")
        plan.toggleTopic("marketing")
        plan.sequentialTopics = true
        plan.topicOrder = ["marketing", "finance"]
        let body = try json(LearningScope(plan: plan))
        XCTAssertEqual(Set(body.keys), ["collectionId", "topicIds", "sequential"])
        XCTAssertEqual(body["topicIds"] as? [String], ["marketing", "finance"])
        XCTAssertEqual(body["sequential"] as? Bool, true)
    }

    func testTheServersScopeDecodes() throws {
        let scope = try APIClient.decoder.decode(LearningScope.self, from: Data(#"{"collectionId":"c","organizedBy":"level","topicIds":[],"priorityTopicIds":["t"],"sequential":false}"#.utf8))
        XCTAssertEqual(scope.organizedBy, "level")
        XCTAssertEqual(scope.priorityTopicIds, ["t"])
    }

    @MainActor
    func testTheCatalogNamesFeaturedTopicsAndKeepsTheServersRange() async throws {
        let bundled = try await OfflineVocabAPI().catalog()
        defer { TopicCatalog.update(with: bundled) }
        let catalog = try APIClient.decoder.decode(PublicCatalog.self, from: Data(#"""
        {"collections":[{"id":"c","slug":"everyday","title":"Everyday","description":null,"organizedBy":"level",
          "totalWords":3480,"levelRange":{"from":"A1","to":"C1"},
          "levels":[{"level":"B1","totalWords":980,"topicCount":12,"featuredTopicIds":["t1","t2"],
                     "topics":[{"topicId":"t1","totalWords":120,"learnedWords":40}]}],
          "topics":[{"id":"t1","slug":"travel","title":"Travel","description":null,"totalWords":410},
                    {"id":"t2","slug":"shopping","title":"Shopping","description":null}]}]}
        """#.utf8))
        TopicCatalog.update(with: catalog.collections)
        let collection = try XCTUnwrap(TopicCatalog.collection(id: "c"))
        XCTAssertTrue(collection.isByLevel)
        XCTAssertEqual(collection.levelRange, "A1–C1")
        let level = try XCTUnwrap(collection.levelSummary(.b1))
        XCTAssertEqual(level.featuredTopics, ["Travel", "Shopping"])
        XCTAssertEqual(level.otherTopicCount, 10)
        XCTAssertEqual(level.topics.first?.learnedWords, 40)
    }
}
