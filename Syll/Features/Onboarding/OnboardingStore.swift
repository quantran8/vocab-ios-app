import Foundation
import Observation

@Observable
@MainActor
final class OnboardingStore {
    /// `account` follows Ready for a learner not signed in yet, and is skipped otherwise (FRONTEND_FLOW §3.1).
    enum Step: Int, CaseIterable {
        case welcome, collection, level, placement, topics, routine, ready, account
    }

    private(set) var step: Step = .welcome {
        didSet { isMovingBack = step.rawValue < oldValue.rawValue }
    }
    /// Which way the last step change went, so the slide can follow it.
    /// Read while a transition runs, which is why it needs no observing.
    @ObservationIgnored private(set) var isMovingBack = false
    var draft: LearningPreferences
    private(set) var level: CEFRLevel?
    /// The public catalog is loading or failed; the collection step shows a skeleton or a retry.
    private(set) var isLoadingCatalog = false
    private(set) var catalogFailed = false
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

    /// The backend's collections are in (the bundled ones carry other ids, so they can't be chosen).
    private var hasLoadedCatalog = false
    var isCatalogReady: Bool { hasLoadedCatalog && !TopicCatalog.collections.isEmpty }

    var canContinueFromCollection: Bool { isCatalogReady && draft.collection != nil }

    /// The chosen collection is divided by level: a level question follows, never a topic one.
    var asksLevel: Bool { draft.isByLevel }

    var canContinueFromLevel: Bool { level != nil && !isSaving }

    var canContinueFromTopics: Bool { !draft.topicIDs.isEmpty }

    // MARK: Navigation

    /// Words in the topics chosen, counted once each by the server; nil until it answers (or when it can't).
    private(set) var chosenWordCount: Int?

    /// Asks for the distinct words of the chosen topics, so the total never double-counts a shared word.
    /// A stale or failed answer leaves the client's own sum on screen.
    func refreshWordCount() async {
        let ids = draft.topicIDs.sorted()
        chosenWordCount = nil
        guard !ids.isEmpty, !draft.hasAllTopics else { return }
        let collectionID = draft.collectionID
        let count = try? await api.publicWordCount(collectionID: collectionID, topicIDs: ids, locale: AppLanguage.active.uiLocale)
        // The learner may have chosen again while this was in flight.
        guard !Task.isCancelled, draft.collectionID == collectionID, draft.topicIDs.sorted() == ids else { return }
        chosenWordCount = count ?? nil
    }

    /// The collection step loads the catalog when it appears (`loadCatalog()`).
    func begin() { step = .collection }

    func openSignIn() { isSigningIn = true }

    func closeSignIn() { isSigningIn = false }

    /// A new account may be finishing onboarding that a previous account left half done.
    func reset() {
        plan.savePending(nil)
        step = .welcome
        isSigningIn = false
        level = nil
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
        // Topics and level are alternatives after the collection; the routine follows whichever was asked.
        switch step {
        case .topics:
            step = .collection
            return
        case .routine:
            step = asksLevel ? .level : .topics
            return
        // Resumed after a relaunch, the catalog isn't loaded; the collection step loads it.
        case .account where draft.collection == nil:
            step = .collection
            return
        default:
            break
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
        continueToRoutine()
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
    func loadCatalog() async {
        if let prefetch {
            await prefetch.value
            self.prefetch = nil
        }
        guard !isCatalogReady else { return }
        await fetchCatalog(reportsFailure: true)
    }

    /// Welcome starts the load, so the collection step usually opens on the list. A failure here stays silent:
    /// the collection step loads again and shows the error there.
    func prefetchCatalog() {
        guard !isCatalogReady, !isLoadingCatalog, prefetch == nil else { return }
        prefetch = Task { await fetchCatalog(reportsFailure: false) }
    }

    @ObservationIgnored private var prefetch: Task<Void, Never>?

    private func fetchCatalog(reportsFailure: Bool) async {
        guard !isLoadingCatalog else { return }
        isLoadingCatalog = true
        if reportsFailure { catalogFailed = false }
        defer { isLoadingCatalog = false }
        do {
            let catalog = try await api.publicCatalog(locale: AppLanguage.active.uiLocale)
            guard !catalog.collections.isEmpty else { throw APIError.invalidResponse }
            TopicCatalog.update(with: catalog.collections)
            hasLoadedCatalog = true
            // The first collection (the one divided by level, when there is one) starts chosen.
            if draft.collection == nil {
                let first = TopicCatalog.collections.first { $0.isByLevel } ?? TopicCatalog.collections[0]
                draft.selectCollection(first.id)
            }
        } catch {
            guard reportsFailure else { return }
            catalogFailed = true
            errorMessage = error.asAPIError.userMessage
        }
    }

    /// Collection → level (by-level collections) or topics (by-topic ones).
    func continueFromCollection() {
        guard canContinueFromCollection else { return }
        errorMessage = nil
        step = asksLevel ? .level : .topics
    }

    func continueFromLevel() {
        guard canContinueFromLevel else { return }
        continueToRoutine()
    }

    func continueToRoutine() {
        guard canContinueFromTopics else { return }
        errorMessage = nil
        step = .routine
    }

    /// Keeps the choices on the device and shows the summary. Signed in already, the plan is sent first.
    func createFlow(isSignedIn: Bool) async {
        guard draft.isComplete, !asksLevel || level != nil else { return }
        plan.savePending(PendingOnboarding(level: asksLevel ? level : nil, preferences: draft))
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
        guard draft.isComplete, !draft.isByLevel || level != nil else { return false }
        let draft = draft
        let level = draft.isByLevel ? self.level : nil
        var sent = false
        await save {
            // A topic-organised collection has no level to send.
            if let level { try await self.api.updateLevels(level) }
            try await self.api.updateScope(LearningScope(plan: draft))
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

    func toggleTopic(_ id: String) {
        draft.toggleTopic(id)
        haptics.selectionChanged()
    }

    func toggleAllTopics() {
        draft.toggleAllTopics()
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
