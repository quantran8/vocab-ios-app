import XCTest
@testable import Syll

@MainActor
final class OnboardingStoreTests: XCTestCase {
    /// Loading a catalog replaces the shared `TopicCatalog`; every test starts from the bundled one.
    private var bundledCatalog: [CatalogCollection] = []

    override func setUp() async throws {
        bundledCatalog = try await OfflineVocabAPI().catalog()
    }

    override func tearDown() async throws {
        TopicCatalog.update(with: bundledCatalog)
    }

    private func makeStore(_ storage: InMemoryPreferencesStore = InMemoryPreferencesStore()) -> (OnboardingStore, LearningPlanStore) {
        let plan = LearningPlanStore(storage: storage, reminders: NoReminders())
        return (OnboardingStore(plan: plan, haptics: NoOpFeedback()), plan)
    }

    func testWalksForwardAndBackByLevel() async {
        let (store, _) = makeStore()
        XCTAssertEqual(store.step, .welcome)
        store.begin()
        XCTAssertEqual(store.step, .collection)
        await store.loadCatalog()
        XCTAssertTrue(store.canContinueFromCollection)
        // Everyday is divided by level: a level question follows, never topics.
        store.continueFromCollection()
        XCTAssertEqual(store.step, .level)
        XCTAssertFalse(store.canContinueFromLevel)
        store.selectLevel(.b1)
        store.continueFromLevel()
        XCTAssertEqual(store.step, .routine)
        store.back()
        XCTAssertEqual(store.step, .level)
        store.back()
        XCTAssertEqual(store.step, .collection)
        store.back()
        XCTAssertEqual(store.step, .welcome)
    }

    func testWalksForwardAndBackByTopic() async {
        let (store, _) = makeStore()
        store.begin()
        await store.loadCatalog()
        store.selectCollection("toeic")
        store.continueFromCollection()
        XCTAssertEqual(store.step, .topics, "A topic collection has no level")
        XCTAssertFalse(store.asksLevel)
        store.toggleTopic("toeic-office")
        store.continueToRoutine()
        XCTAssertEqual(store.step, .routine)
        store.back()
        XCTAssertEqual(store.step, .topics)
        store.back()
        XCTAssertEqual(store.step, .collection)
    }

    private func makeStore(api: StubVocabAPI) -> OnboardingStore {
        api.catalogCollections = [CatalogCollection(
            id: "c", slug: "c", title: "C", description: nil,
            topics: [CatalogTopic(id: "ct", slug: "ct", title: "CT", description: nil)],
            organizedBy: "level"
        )]
        return OnboardingStore(plan: LearningPlanStore(storage: InMemoryPreferencesStore(), reminders: NoReminders()), api: api, haptics: NoOpFeedback())
    }

    private let placed = PlacementResult(proficiencyLevel: .b1, correctCount: 9, totalCount: 18)

    func testNothingIsSavedBeforeTheAccountStep() async {
        let api = StubVocabAPI()
        let store = makeStore(api: api)
        store.begin()
        await store.loadCatalog()
        store.openPlacementTest()
        XCTAssertEqual(store.step, .placement)
        await store.acceptPlacement(placed)
        XCTAssertEqual(store.step, .routine)
        XCTAssertEqual(store.level, .b1)
        XCTAssertEqual(api.levelUpdates, [])
        XCTAssertEqual(api.publicCatalogLocales, [AppLanguage.active.uiLocale])
    }

    func testTheCatalogLoadsWhenTheCollectionStepOpens() async {
        let store = makeStore(api: StubVocabAPI())
        store.begin()
        XCTAssertFalse(store.isCatalogReady, "Only the backend's collections can be chosen")
        XCTAssertFalse(store.canContinueFromCollection)
        await store.loadCatalog()
        XCTAssertTrue(store.isCatalogReady)
        XCTAssertEqual(store.draft.collectionID, "c")
    }

    func testWelcomePrefetchesTheCatalogOnce() async {
        let api = StubVocabAPI()
        let store = makeStore(api: api)
        store.prefetchCatalog()
        store.begin()
        await store.loadCatalog()
        XCTAssertTrue(store.isCatalogReady)
        XCTAssertEqual(api.publicCatalogLocales.count, 1, "The collection step waits for the prefetch instead of asking again")
    }

    func testTheCollectionDecidesWhetherALevelIsAsked() async {
        let api = StubVocabAPI()
        api.catalogCollections = [
            CatalogCollection(id: "topics", slug: "ielts", title: "IELTS", description: nil, topics: [CatalogTopic(id: "t", slug: "t", title: "T", description: nil)]),
            CatalogCollection(id: "levels", slug: "plain", title: "Plain", description: nil, topics: [CatalogTopic(id: "l", slug: "l", title: "L", description: nil)], organizedBy: "level"),
        ]
        let store = OnboardingStore(plan: LearningPlanStore(storage: InMemoryPreferencesStore(), reminders: NoReminders()), api: api, haptics: NoOpFeedback())
        await store.loadCatalog()
        XCTAssertEqual(store.draft.collectionID, "levels", "The level collection leads and starts chosen")
        XCTAssertTrue(store.asksLevel)
        XCTAssertEqual(store.draft.topicIDs, ["l"], "A level collection is learned whole")
        store.selectCollection("topics")
        XCTAssertFalse(store.asksLevel)
        XCTAssertTrue(store.draft.topicIDs.isEmpty, "Topics start unchosen")
    }

    func testBackFromTheLevelStepAfterTheTestReturnsToLevel() async {
        let store = makeStore(api: StubVocabAPI())
        store.begin()
        await store.loadCatalog()
        store.openPlacementTest()
        store.back()
        XCTAssertEqual(store.step, .level)
    }

    func testStepChangesRememberTheirDirection() {
        let store = makeStore(api: StubVocabAPI())
        store.begin()
        XCTAssertFalse(store.isMovingBack)
        store.openPlacementTest()
        XCTAssertFalse(store.isMovingBack)
        store.back()
        XCTAssertTrue(store.isMovingBack)
        store.openPlacementTest()
        XCTAssertFalse(store.isMovingBack)
    }

    func testDisagreeingWithAPlacementKeepsTheNewLevel() {
        let store = makeStore(api: StubVocabAPI())
        store.begin()
        store.openPlacementTest()
        store.chooseLevelByHand(after: placed)
        XCTAssertEqual(store.step, .level)
        XCTAssertEqual(store.level, .b1)
        store.selectLevel(.c1)
        XCTAssertEqual(store.level, .c1)
    }

    /// Collection, level and routine on the default (offline) catalog, whose Everyday is divided by level.
    private func walkToRoutine(_ store: OnboardingStore) async {
        store.begin()
        await store.loadCatalog()
        store.continueFromCollection()
        store.selectLevel(.b2)
        store.continueFromLevel()
        store.toggleDay(1)
    }

    private func pendingStore(api: StubVocabAPI, storage: InMemoryPreferencesStore = InMemoryPreferencesStore()) -> (OnboardingStore, LearningPlanStore) {
        storage.pendingOnboarding = PendingOnboarding(level: .b2, preferences: .default)
        let plan = LearningPlanStore(storage: storage, reminders: NoReminders())
        return (OnboardingStore(plan: plan, api: api, haptics: NoOpFeedback()), plan)
    }

    func testSignedOutTheRoutineShowsReadyThenTheAccountStepAndKeepsTheChoices() async {
        let storage = InMemoryPreferencesStore()
        let (store, plan) = makeStore(storage)
        await walkToRoutine(store)
        await store.createFlow(isSignedIn: false)
        XCTAssertEqual(store.step, .ready)
        store.continueToAccount()
        XCTAssertEqual(store.step, .account)
        store.back()
        XCTAssertEqual(store.step, .ready)
        XCTAssertEqual(plan.pendingOnboarding?.level, .b2)
        XCTAssertEqual(storage.pendingOnboarding?.preferences.learningDays.contains(1), true)
        XCTAssertNil(storage.preferences, "Saving the plan schedules reminders, which waits for the account")
    }

    func testATopicCollectionSendsNoLevel() async {
        let api = StubVocabAPI()
        let storage = InMemoryPreferencesStore()
        var topics = LearningPreferences.default
        topics.selectCollection("toeic")
        topics.toggleTopic("toeic-office")
        storage.pendingOnboarding = PendingOnboarding(level: nil, preferences: topics)
        let plan = LearningPlanStore(storage: storage, reminders: NoReminders())
        let store = OnboardingStore(plan: plan, api: api, haptics: NoOpFeedback())
        let sent = await store.submitPlan()
        XCTAssertTrue(sent)
        XCTAssertEqual(api.levelUpdates, [])
        XCTAssertEqual(api.scopeUpdates.map(\.collectionId), ["toeic"])
    }

    func testSubmittingSendsLevelScopeAndSettingsThenClearsThePendingPlan() async {
        let api = StubVocabAPI()
        let storage = InMemoryPreferencesStore()
        let (store, plan) = pendingStore(api: api, storage: storage)
        let sent = await store.submitPlan()
        XCTAssertTrue(sent)
        XCTAssertEqual(api.levelUpdates, [.b2])
        XCTAssertEqual(api.scopeUpdates.map(\.collectionId), [LearningPreferences.default.collectionID])
        XCTAssertEqual(api.settingsUpdates.count, 1)
        XCTAssertEqual(store.step, .account, "The account step starts the first lesson itself")
        XCTAssertNil(plan.pendingOnboarding)
        XCTAssertNil(storage.pendingOnboarding)
        XCTAssertEqual(storage.preferences, .default)
    }

    func testAPendingPlanResumesAtTheAccountStep() {
        let (store, _) = pendingStore(api: StubVocabAPI())
        XCTAssertEqual(store.step, .account)
        XCTAssertEqual(store.level, .b2)
        XCTAssertEqual(store.draft, .default)
    }

    func testResetForgetsThePendingPlan() {
        let (store, plan) = pendingStore(api: StubVocabAPI())
        store.openSignIn()
        store.reset()
        XCTAssertEqual(store.step, .welcome)
        XCTAssertFalse(store.isSigningIn)
        XCTAssertNil(plan.pendingOnboarding)
    }

    func testAnAccountWithAPlanReplacesThePendingOne() {
        let (_, plan) = pendingStore(api: StubVocabAPI())
        plan.adopt(LearningScope(collectionId: "ielts", topicIds: ["ielts-science"]), settings: UserSettings(explanationLocale: "vi-VN", uiLocale: "vi-VN", timeZone: "UTC", dailyNewWordGoal: 5))
        XCTAssertNil(plan.pendingOnboarding)
        XCTAssertTrue(plan.hasCompletedOnboarding)
    }

    func testCannotLeaveCollectionBeforeTheCatalogLoads() {
        let (store, _) = makeStore()
        store.begin()
        store.continueFromCollection()
        XCTAssertEqual(store.step, .collection)
    }

    func testCannotLeaveLevelWithoutAChoice() async {
        let (store, _) = makeStore()
        store.begin()
        await store.loadCatalog()
        store.continueFromCollection()
        store.continueFromLevel()
        XCTAssertEqual(store.step, .level)
    }

    func testCannotLeaveTopicsWithoutASelection() async {
        let (store, _) = makeStore()
        store.begin()
        await store.loadCatalog()
        store.selectCollection("business")
        store.continueFromCollection()
        XCTAssertEqual(store.step, .topics)
        XCTAssertFalse(store.canContinueFromTopics)
        store.continueToRoutine()
        XCTAssertEqual(store.step, .topics)
    }

    func testPriorityTopicsOrderTheLevelCollectionAndNeverFilterIt() {
        var preferences = LearningPreferences.default
        preferences.togglePriorityTopic("travel")
        XCTAssertEqual(preferences.priorityTopicIDs, ["travel"])
        preferences.togglePriorityTopic("travel")
        XCTAssertTrue(preferences.priorityTopicIDs.isEmpty)
        preferences.selectCollection("business")
        preferences.togglePriorityTopic("finance")
        XCTAssertTrue(preferences.priorityTopicIDs.isEmpty, "Only a level collection has priorities")
    }

    func testWordsPerDayIsClamped() {
        var preferences = LearningPreferences.default
        preferences.wordsPerDay = 1
        preferences.adjustWordsPerDay(by: -1)
        XCTAssertEqual(preferences.wordsPerDay, 1)
        preferences.wordsPerDay = 30
        preferences.adjustWordsPerDay(by: 1)
        XCTAssertEqual(preferences.wordsPerDay, 30)
    }

    func testEveryDayTogglesBetweenAllAndNone() {
        var preferences = LearningPreferences.default
        preferences.toggleEveryDay()
        XCTAssertTrue(preferences.isEveryDay)
        preferences.toggleEveryDay()
        XCTAssertTrue(preferences.learningDays.isEmpty)
        XCTAssertFalse(preferences.isComplete)
    }

    func testCreateFlowSignedInSavesThenFinishCompletes() async {
        let storage = InMemoryPreferencesStore()
        let (store, plan) = makeStore(storage)
        await walkToRoutine(store)
        await store.createFlow(isSignedIn: true)
        XCTAssertEqual(store.step, .ready)
        XCTAssertEqual(storage.preferences?.learningDays.contains(1), true)
        XCTAssertNil(storage.pendingOnboarding)
        XCTAssertFalse(plan.hasCompletedOnboarding)

        store.finish()
        XCTAssertTrue(plan.hasCompletedOnboarding)
        XCTAssertTrue(storage.hasCompletedOnboarding)
    }

    func testCreateFlowRequiresALearningDay() async {
        let storage = InMemoryPreferencesStore()
        let (store, plan) = makeStore(storage)
        store.draft.learningDays = []
        await store.createFlow(isSignedIn: true)
        XCTAssertNil(storage.preferences)
        XCTAssertNil(storage.pendingOnboarding)
        XCTAssertNotEqual(store.step, .ready)
        store.finish()
        XCTAssertFalse(plan.hasCompletedOnboarding, "Finishing without a saved plan is ignored")
    }

    func testResumesFromSavedPreferences() {
        var saved = LearningPreferences.default
        saved.selectCollection("ielts")
        saved.toggleTopic("ielts-science")
        let (store, _) = makeStore(InMemoryPreferencesStore(preferences: saved))
        XCTAssertEqual(store.draft.collectionID, "ielts")
        XCTAssertEqual(store.draft.topicIDs, ["ielts-science"])
    }

    func testPlanIgnoresIncompleteSaves() {
        let storage = InMemoryPreferencesStore(preferences: .default)
        let plan = LearningPlanStore(storage: storage, reminders: NoReminders())
        var broken = LearningPreferences.default
        broken.topicIDs = []
        plan.save(broken)
        XCTAssertEqual(plan.current, .default)
        XCTAssertEqual(storage.preferences, .default)
    }

    func testSwitchingCollectionClearsTopics() {
        let (store, _) = makeStore()
        store.selectCollection("toeic")
        XCTAssertEqual(store.draft.collectionID, "toeic")
        XCTAssertTrue(store.draft.topicIDs.isEmpty)
        XCTAssertFalse(store.canContinueFromTopics)

        store.toggleTopic("toeic-office")
        store.selectCollection("toeic")
        XCTAssertEqual(store.draft.topicIDs, ["toeic-office"], "Re-selecting the same collection keeps topics")
    }

    func testUnknownCollectionIsIgnored() {
        var preferences = LearningPreferences.default
        preferences.selectCollection("klingon")
        XCTAssertEqual(preferences, .default)
    }

    func testTopicsOutsideTheCollectionAreIgnored() {
        var preferences = LearningPreferences.default
        preferences.toggleTopic("ielts-science")
        XCTAssertEqual(preferences.topicIDs, LearningPreferences.default.topicIDs)
    }

    func testSelectAllTogglesBetweenAllAndNone() {
        var preferences = LearningPreferences.default
        preferences.selectCollection("business")
        preferences.toggleAllTopics()
        XCTAssertEqual(preferences.topicIDs, TopicCatalog.collection(id: "business")?.topicIDs)
        XCTAssertTrue(preferences.hasAllTopics)
        preferences.toggleAllTopics()
        XCTAssertTrue(preferences.topicIDs.isEmpty)
    }

    func testTopicIDsAreUniqueAcrossCollections() {
        let ids = TopicCatalog.collections.flatMap(\.topics).map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testDefaultTopicsExistInDefaultCollection() {
        let preferences = LearningPreferences.default
        XCTAssertNotNil(preferences.collection)
        XCTAssertTrue(preferences.topicIDs.isSubset(of: preferences.collection?.topicIDs ?? []))
    }

    func testRoundTripsThroughJSON() throws {
        var preferences = LearningPreferences.default
        preferences.selectCollection("ielts")
        preferences.toggleTopic("ielts-education")
        let data = try JSONEncoder().encode(preferences)
        XCTAssertEqual(try JSONDecoder().decode(LearningPreferences.self, from: data), preferences)
    }

    func testDecodesPlansSavedBeforeCollections() throws {
        let json = """
        {"topicIDs":["business","marketing","travel"],"wordsPerDay":8,"learningDays":[2],
         "reminderEnabled":false,"reminderHour":9,"reminderMinute":30}
        """
        let decoded = try JSONDecoder().decode(LearningPreferences.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.collectionID, "everyday", "First collection holding a saved topic wins")
        XCTAssertEqual(decoded.topicIDs, ["travel"])
        XCTAssertEqual(decoded.wordsPerDay, 8)
    }
}
