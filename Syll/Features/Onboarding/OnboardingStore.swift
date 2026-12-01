import Foundation
import Observation

@Observable
@MainActor
final class OnboardingStore {
    /// `account` follows Ready for a learner not signed in yet, and is skipped otherwise (FRONTEND_FLOW §3.1).
    enum Step: Int, CaseIterable {
        case welcome, level, placement, collection, topics, routine, ready, account
    }

    private(set) var step: Step = .welcome {
        didSet { isMovingBack = step.rawValue < oldValue.rawValue }
    }
    /// Which way the last step change went, so the slide can follow it.
    /// Read while a transition runs, which is why it needs no observing.
    @ObservationIgnored private(set) var isMovingBack = false
    var draft: LearningPreferences
    private(set) var level: CEFRLevel?
    /// The free plan's topic cap from the public catalog, for a learner without an account yet.
    private(set) var freeMaxTopics: Int?
    /// Welcome's "I already have an account": the log-in screen replaces onboarding until it goes back.
    private(set) var isSigningIn = false
    /// A request is in flight; the step's action stays disabled until it answers.
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    private let plan: LearningPlanStore
    private let api: VocabAPI
    let haptics: FeedbackProviding

    init(plan: LearningPlanStore, api: VocabAPI = OfflineVocabAPI(), haptics: FeedbackProviding) {
        self.plan = plan
        self.api = api
        self.haptics = haptics
        // Resume from the last saved choices if the learner quit before finishing.
        draft = plan.current
        resumePending()
    }

    var canContinueFromCollection: Bool { draft.collection != nil }

    var canContinueFromTopics: Bool { !draft.topicIDs.isEmpty }

    // MARK: Navigation

    func begin() { step = .level }

    func openSignIn() { isSigningIn = true }

    func closeSignIn() { isSigningIn = false }

    /// A new account may be finishing onboarding that a previous account left half done.
    func reset() {
        plan.savePending(nil)
        step = .welcome
        isSigningIn = false
        level = nil
        freeMaxTopics = nil
        errorMessage = nil
        draft = plan.current
    }

    /// Choices made before signing up wait at the account step, across launches and email confirmation.
    private func resumePending() {
        guard let pending = plan.pendingOnboarding else { return }
        level = pending.level
        draft = pending.preferences
        step = .account
    }

    func back() {
        // The placement test is a detour off the level step, not a stop on the way back.
        if step == .collection {
            step = .level
            return
        }
        // Resumed after a relaunch, the catalog isn't loaded; the level step's Continue loads it.
        if step == .account, draft.collection == nil {
            step = .level
            return
        }
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    func openPlacementTest() {
        guard !isSaving else { return }
        errorMessage = nil
        step = .placement
    }

    func acceptPlacement(_ result: PlacementResult) async {
        adoptPlacement(result)
        await continueToCollection()
    }

    /// Back to the level grid: the test had no content or failed, or the learner disagrees with its result.
    func chooseLevelByHand(after result: PlacementResult?) {
        if let result { adoptPlacement(result) }
        errorMessage = nil
        step = .level
    }

    private func adoptPlacement(_ result: PlacementResult) {
        level = result.proficiencyLevel
    }

    /// Loads the catalog from the public route, which works with or without an account. Nothing is saved yet.
    func continueToCollection() async {
        guard level != nil else { return }
        await save {
            let catalog = try await self.api.publicCatalog(locale: AppLanguage.active.uiLocale)
            guard !catalog.collections.isEmpty else { throw APIError.invalidResponse }
            TopicCatalog.update(with: catalog.collections)
            self.freeMaxTopics = catalog.freeLimits?.maxTopics
            if self.draft.collection == nil, let first = TopicCatalog.collections.first {
                self.draft.collectionID = first.id
                self.draft.topicIDs = []
            }
            self.step = .collection
        }
    }

    func continueToTopics() {
        guard canContinueFromCollection else { return }
        step = .topics
    }

    func continueToRoutine() {
        guard canContinueFromTopics else { return }
        errorMessage = nil
        step = .routine
    }

    /// Keeps the choices on the device and shows the summary. Signed in already, the plan is sent first.
    func createFlow(isSignedIn: Bool) async {
        guard let level, draft.isComplete else { return }
        plan.savePending(PendingOnboarding(level: level, preferences: draft))
        if isSignedIn {
            if await submitPlan() { step = .ready }
        } else {
            errorMessage = nil
            step = .ready
        }
    }

    /// Ready's action without an account: the plan waits for one.
    func continueToAccount() {
        errorMessage = nil
        step = .account
    }

    /// Sends level, scope and settings in that order, then saves the choices and schedules reminders.
    @discardableResult
    func submitPlan() async -> Bool {
        guard let level, draft.isComplete else { return false }
        let draft = draft
        var sent = false
        await save {
            do {
                try await self.api.updateLevels(level)
                try await self.api.updateScope(LearningScope(collectionId: draft.collectionID, topicIds: Array(draft.topicIDs)))
            } catch let error as APIError where error.code == "FREE_TOPIC_LIMIT" {
                // The cap changed between choosing and sending: the topics need choosing again.
                self.step = .topics
                throw error
            }
            var settings = SettingsUpdate.sessionSize(draft)
            // Left out while it follows the new-word goal, so a backend without the field never sees it.
            if let reviews = draft.reviewsPerSession { settings.reviewsPerSession = .some(reviews) }
            // Off is the backend's default, so it is only sent once the learner opts in.
            if draft.dailySpeaking { settings.dailySpeaking = true }
            try await self.api.updateSettings(settings)
            // After a relaunch the catalog isn't loaded, and the summary names the collection.
            if draft.collection == nil, let catalog = try? await self.api.catalog() { TopicCatalog.update(with: catalog) }
            self.plan.save(draft)
            self.plan.savePending(nil)
            self.haptics.success()
            sent = true
        }
        return sent
    }

    func finish() {
        plan.completeOnboarding()
    }

    private func save(_ work: @escaping () async throws -> Void) async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await work()
        } catch {
            errorMessage = error.asAPIError.userMessage
        }
    }

    // MARK: Intents

    func selectLevel(_ level: CEFRLevel) {
        guard level != self.level else { return }
        self.level = level
        haptics.selectionChanged()
    }

    func selectCollection(_ id: String) {
        guard id != draft.collectionID else { return }
        draft.selectCollection(id)
        haptics.selectionChanged()
    }

    /// False when the free plan's `limit` stopped the topic being added.
    @discardableResult
    func toggleTopic(_ id: String, limit: Int? = nil) -> Bool {
        guard draft.toggleTopic(id, limit: limit) else { return false }
        haptics.selectionChanged()
        return true
    }

    func toggleAllTopics(limit: Int? = nil) {
        draft.toggleAllTopics(limit: limit)
        haptics.selectionChanged()
    }

    func toggleDay(_ weekday: Int) {
        draft.toggleDay(weekday)
        haptics.selectionChanged()
    }

    func toggleEveryDay() {
        draft.toggleEveryDay()
        haptics.selectionChanged()
    }

    func selectSessionMinutes(_ minutes: Int) {
        guard draft.sessionMinutes != minutes else { return }
        draft.sessionMinutes = minutes
        haptics.selectionChanged()
    }

    func adjustWordsPerDay(by amount: Int) {
        let before = draft.wordsPerDay
        draft.adjustWordsPerDay(by: amount)
        if draft.wordsPerDay != before { haptics.selectionChanged() }
    }
}
