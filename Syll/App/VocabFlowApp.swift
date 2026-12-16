import SwiftUI

@main
struct VocabFlowApp: App {
    @State private var store: SessionStore
    @State private var sandbox: TemplateSandboxStore
    @State private var speech: SpeechPlayer
    @State private var settings: AppSettingsStore
    @State private var plan: LearningPlanStore
    @State private var progress: ProgressStore
    @State private var onboarding: OnboardingStore
    @State private var auth: AuthStore
    @State private var learner: LearnerStore
    @State private var practice: PracticeSessionStore
    @State private var customWords: CustomWordStore
    @State private var placement: PlacementTestStore
    @State private var challengeMap: ChallengeMapStore
    @State private var challengeRun: ChallengeRunStore
    @State private var ranking: RankingStore
    @State private var journey: LearningJourneyStore
    @State private var yearReview: YearReviewStore
    @State private var contentReports: ContentReportStore
    @State private var purchases: PurchaseStore
    @State private var ads: AdStore
    /// The live Puzzle Challenge, and the Practice Lab's trial of it.
    @State private var puzzle: DailyChallengeStore
    @State private var labPuzzle: DailyChallengeStore
    private let sounds: SettingsAwareSoundEffects

    init() {
        SystemBackButton.configureAppearance()
        let repository = DemoContentRepository()
        let content = repository.loadOrFail()
        let settings = AppSettingsStore(
            feedback: SettingsAwareFeedback(base: FeedbackHaptics()),
            sounds: SettingsAwareSoundEffects(base: SoundEffects())
        )
        let haptics = settings.feedback
        let speech = SpeechPlayer()
        let sounds = settings.sounds
        let plan = LearningPlanStore(storage: UserDefaultsPreferencesStore(), reminders: NotificationReminderScheduler())
        let progress = ProgressStore()
        let client = APIClient(baseURL: APIConfiguration.baseURL, tokens: KeychainTokenStore())
        let api = LiveVocabAPI(client: client)
        let auth = AuthStore(api: api, defaults: .standard)
        let learner = LearnerStore(api: api, plan: plan)
        let practice = PracticeSessionStore(api: api, audio: AudioClipPlayer(), recorder: VoiceRecorder(), haptics: haptics, sounds: sounds)
        practice.loadContextForSession = { [learner] in learner.sessionLoadContext() }
        // Free learners are scored on the device; read per session, since the plan can change in between.
        practice.scoringForSession = { [learner] in learner.recordingScoring() }
        practice.onSpeechQuotaUsedUp = { [learner] in learner.markSpeechQuotaUsedUp($0) }
        let purchases = PurchaseStore(client: LiveStoreKit(), api: api, learner: learner)
        // Renewals, Ask to Buy and unfinished transactions arrive here from launch on.
        purchases.listen()
        #if canImport(GoogleMobileAds)
        let adProvider: InterstitialAdProviding = AdMobInterstitials() ?? NoInterstitialAds()
        #else
        let adProvider: InterstitialAdProviding = NoInterstitialAds()
        #endif
        let ads = AdStore(provider: adProvider, learner: learner)
        practice.onSessionFinished = { [ads] in ads.sessionFinished() }
        let onboarding = OnboardingStore(plan: plan, api: api, haptics: haptics)
        let customWords = CustomWordStore(api: api, audio: AudioClipPlayer())
        customWords.onRoadmapChanged = { [learner] in await learner.refresh() }
        let placement = PlacementTestStore(api: api, haptics: haptics)
        placement.onPlaced = { [learner] in await learner.reloadProfile() }
        let challengeMap = ChallengeMapStore(api: api)
        let challengeRun = ChallengeRunStore(api: api, haptics: haptics)
        challengeRun.onSettled = { [challengeMap] in await challengeMap.refresh() }
        let ranking = RankingStore(api: api)
        let journey = LearningJourneyStore(api: api)
        let yearReview = YearReviewStore(api: api)
        #if canImport(GoogleMobileAds)
        let rewardedAds: RewardedAdProviding = AdMobRewardedAds() ?? NoRewardedAds()
        #else
        let rewardedAds: RewardedAdProviding = NoRewardedAds()
        #endif
        let puzzle = DailyChallengeStore(
            source: LivePuzzleSource(api: api), haptics: haptics, sounds: sounds, speech: speech, ads: rewardedAds, audio: AudioClipPlayer()
        )
        // A finished session can open the next turn.
        practice.onCommitted = { [journey, puzzle] in
            journey.invalidate()
            Task { await puzzle.refresh() }
        }
        let contentReports = ContentReportStore(api: api)
        ranking.onProfileChanged = { [learner] in await learner.reloadProfile() }
        auth.onSignedOut = { [learner, practice, onboarding, customWords, placement, challengeMap, challengeRun, ranking, journey, yearReview, contentReports] in
            journey.reset()
            yearReview.reset()
            contentReports.reset()
            placement.cancel()
            ranking.reset()
            challengeRun.reset()
            challengeMap.reset()
            practice.close()
            learner.reset()
            onboarding.reset()
            customWords.reset()
        }
        auth.onAccountDeleted = { [plan, progress] in
            plan.erase()
            progress.erase()
        }
        Task { [auth] in
            await client.setSessionEndedHandler { auth.sessionEnded() }
        }
        let store = SessionStore(content: content, haptics: haptics)
        store.onFinish = { [progress, unowned store] in
            progress.recordFinishedRun(words: content.words, result: store.result)
        }

        self.sounds = sounds
        _settings = State(initialValue: settings)
        _speech = State(initialValue: speech)
        _plan = State(initialValue: plan)
        _progress = State(initialValue: progress)
        _onboarding = State(initialValue: onboarding)
        _auth = State(initialValue: auth)
        _learner = State(initialValue: learner)
        _practice = State(initialValue: practice)
        _customWords = State(initialValue: customWords)
        _placement = State(initialValue: placement)
        _challengeMap = State(initialValue: challengeMap)
        _challengeRun = State(initialValue: challengeRun)
        _ranking = State(initialValue: ranking)
        _journey = State(initialValue: journey)
        _yearReview = State(initialValue: yearReview)
        _contentReports = State(initialValue: contentReports)
        _purchases = State(initialValue: purchases)
        _ads = State(initialValue: ads)
        _labPuzzle = State(initialValue: DailyChallengeStore(
            source: LabPuzzleSource(
                sets: (try? DailyChallengeLibrary.load())?.sets ?? [], puzzle: (try? PuzzleSet.load()) ?? PuzzleSet(id: "", pictures: [])
            ),
            haptics: haptics, sounds: sounds, speech: speech
        ))
        _puzzle = State(initialValue: puzzle)
        _store = State(initialValue: store)
        _sandbox = State(initialValue: TemplateSandboxStore(
            templates: repository.loadLabOrFail().templates,
            session: PracticeSessionStore(api: OfflineVocabAPI(), audio: AudioClipPlayer(), recorder: VoiceRecorder(), haptics: haptics, sounds: sounds)
        ))
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .scrollIndicators(.hidden)
                .environment(store)
                .environment(sandbox)
                .environment(speech)
                .environment(settings)
                .environment(plan)
                .environment(progress)
                .environment(onboarding)
                .environment(auth)
                .environment(learner)
                .environment(practice)
                .environment(customWords)
                .environment(placement)
                .environment(challengeMap)
                .environment(challengeRun)
                .environment(ranking)
                .environment(journey)
                .environment(yearReview)
                .environment(contentReports)
                .environment(purchases)
                .environment(ads)
                .environment(puzzle)
                .environment(\.labPuzzle, labPuzzle)
                .environment(\.soundEffects, sounds)
        }
    }
}
