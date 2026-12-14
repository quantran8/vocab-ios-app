import SwiftUI

struct AppRootView: View {
    @Environment(SessionStore.self) private var store
    @Environment(TemplateSandboxStore.self) private var sandbox
    @Environment(LearningPlanStore.self) private var plan
    @Environment(AppSettingsStore.self) private var settings
    @Environment(AuthStore.self) private var auth
    @Environment(LearnerStore.self) private var learner
    @Environment(OnboardingStore.self) private var onboarding
    @Environment(PracticeSessionStore.self) private var practice
    @Environment(ChallengeRunStore.self) private var challengeRun
    @Environment(PurchaseStore.self) private var purchases
    @Environment(AdStore.self) private var ads
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shellTab: MainTab = .home
    @State private var profilePath: [ShellPage] = []
    /// Kept across the route swap, so a session or challenge started from the Challenge Map returns to it.
    @State private var homePath: [ShellPage] = []
    /// Set once the splash is over (Syllie has flown off); it doesn't come back for the rest of the launch.
    @State private var launched = false

    var body: some View {
        let motion = MotionCoordinator(reduceMotion: reduceMotion || settings.reduceMotion)
        ZStack {
            Color.canvas.ignoresSafeArea()
            screen
                .id(route)
                // Welcome's and log-in's sky reaches the top edge, where the slide of `routeTransition` would show as a jump.
                .transition(route == .onboarding || route == .auth ? .opacity : motion.routeTransition)
                // Strings built with `String(localized:)` only update when their view is rebuilt.
                .id(settings.language)
            if !launched {
                SplashView(
                    isReady: !isLaunchLoading,
                    onFinished: { motion.perform(MotionTokens.transition) { launched = true } }
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        // Above every route, so a toast stays while the screen swaps underneath.
        .toastHost()
        .environment(\.motion, motion)
        .environment(\.haptics, settings.feedback)
        .environment(\.locale, settings.language.locale)
        .environment(\.layoutDirection, settings.language.layoutDirection)
        .scrollBounceBehavior(.basedOnSize)
        .preferredColorScheme(.light)
        .task { await auth.restore() }
        .task(id: canLoadLearner) {
            if canLoadLearner { await learner.load() }
        }
        // Once the account is known: a purchase made signed out or on another device reaches it.
        .task(id: learner.profile?.id) {
            if learner.profile != nil {
                await purchases.syncEntitlements()
                await ads.prepare()
            }
        }
        .task(id: auth.phase) {
            // The next account starts on Home.
            if auth.phase == .signedOut {
                shellTab = .home
                profilePath = []
                homePath = []
            }
        }
    }

    /// The account is still loading, which would otherwise show the loading screen.
    private var isLaunchLoading: Bool {
        auth.phase == .launching || (canLoadLearner && learner.phase == .loading)
    }

    private var canLoadLearner: Bool {
        auth.phase == .signedIn
    }

    /// Signed out, a new device gets onboarding (log-in only from its Welcome); a device that had an account gets log-in.
    private var showsLogIn: Bool {
        auth.hasSignedInBefore || onboarding.isSigningIn
    }

    private var route: RouteID {
        launched ? appRoute : .splash
    }

    private var appRoute: RouteID {
        guard auth.phase == .signedIn else {
            if auth.phase == .launching { return .loading }
            return showsLogIn ? .auth : .onboarding
        }
        guard learner.phase == .ready else {
            return .loading
        }
        if !plan.hasCompletedOnboarding {
            return .onboarding
        }
        if practice.isActive {
            return .practice(token: practice.sessionToken)
        }
        // Before the Lab: the Lab's Match Madness rounds run here too, and closing one returns to the Lab.
        if challengeRun.isActive {
            return .challenge(token: challengeRun.runToken)
        }
        if sandbox.isOpen {
            return .lab(template: sandbox.activeTemplate)
        }
        switch store.state.phase {
        case .home: return .home(token: store.sessionToken)
        // One identity for the whole flow: header and action stay mounted, content transitions inside.
        case .learn, .build, .recall: return .flow(token: store.sessionToken)
        case .results: return .results(token: store.sessionToken)
        }
    }

    @ViewBuilder
    private var screen: some View {
        if !launched {
            // `SplashView` lies on top; the first screen isn't built until it is over.
            Color.clear
        } else if auth.phase == .launching {
            StatusScreen(title: "Syll", isBusy: true)
        } else if auth.phase == .signedOut {
            if showsLogIn {
                // Opened from Welcome it goes back there; a returning learner has nowhere to go back to.
                AuthView(onBack: auth.hasSignedInBefore ? nil : {
                    auth.clearError()
                    onboarding.closeSignIn()
                })
            } else {
                OnboardingView()
            }
        } else if case .failed(let message) = learner.phase {
            StatusScreen(title: "Couldn’t load your account", message: Text(verbatim: message), art: .crashedPlane) {
                PrimaryButton(title: "Try again") {
                    Task { await learner.load() }
                }
                SecondaryButton(title: "Log out") {
                    Task { await auth.signOut() }
                }
            }
        } else if learner.phase == .loading {
            StatusScreen(title: "Syll", isBusy: true)
        } else if !plan.hasCompletedOnboarding {
            OnboardingView()
        } else if practice.isActive {
            PracticeSessionView()
                .actionContext(.practice)
        } else if challengeRun.isActive {
            MatchMadnessGameView()
                .actionContext(.practice)
        } else if sandbox.isOpen {
            if sandbox.activeTemplate != nil {
                LabTaskView()
                    .actionContext(.practice)
            } else {
                PracticeLabView()
            }
        } else {
            switch store.state.phase {
            case .home: MainShellView(tab: $shellTab, homePath: $homePath, profilePath: $profilePath)
            case .learn, .build, .recall: SessionFlowView().actionContext(.practice)
            case .results: ResultsView().actionContext(.practice)
            }
        }
    }
}

private enum RouteID: Hashable {
    case splash
    case loading
    case auth
    case onboarding
    case practice(token: UUID)
    case challenge(token: UUID)
    case home(token: UUID)
    case flow(token: UUID)
    case results(token: UUID)
    case lab(template: TaskTemplate?)
}

#Preview {
    let content = DemoContentRepository().loadOrFail()
    let plan = LearningPlanStore(
        storage: InMemoryPreferencesStore(preferences: .default, hasCompletedOnboarding: true),
        reminders: NoReminders()
    )
    AppRootView()
        .environment(SessionStore(content: content, haptics: NoOpFeedback()))
        .environment(TemplateSandboxStore(
            templates: DemoContentRepository().loadLabOrFail().templates,
            session: PracticeSessionStore(api: OfflineVocabAPI(), audio: SilentAudioClips(), recorder: NoVoiceRecorder(), haptics: NoOpFeedback(), transcriber: NoSpeechTranscriber())
        ))
        .environment(SpeechPlayer())
        .environment(AppSettingsStore(
            feedback: SettingsAwareFeedback(base: NoOpFeedback()),
            sounds: SettingsAwareSoundEffects(base: SilentSoundEffects()),
            defaults: nil
        ))
        .environment(plan)
        .environment(ProgressStore(defaults: nil))
        .environment(OnboardingStore(plan: plan, haptics: NoOpFeedback()))
        .environment(AuthStore(api: OfflineVocabAPI()))
        .environment(LearnerStore(api: OfflineVocabAPI(), plan: plan))
        .environment(PracticeSessionStore(
            api: OfflineVocabAPI(),
            audio: SilentAudioClips(),
            recorder: NoVoiceRecorder(),
            haptics: NoOpFeedback(),
            transcriber: NoSpeechTranscriber()
        ))
        .environment(CustomWordStore(api: OfflineVocabAPI(), audio: SilentAudioClips()))
        .environment(PlacementTestStore(api: OfflineVocabAPI(), haptics: NoOpFeedback()))
        .environment(ChallengeMapStore(api: OfflineVocabAPI()))
        .environment(RankingStore(api: OfflineVocabAPI()))
        .environment(LearningJourneyStore(api: OfflineVocabAPI()))
        .environment(YearReviewStore(api: OfflineVocabAPI()))
        .environment(ContentReportStore(api: OfflineVocabAPI()))
        .environment(ChallengeRunStore(api: OfflineVocabAPI(), haptics: NoOpFeedback(), defaults: nil))
        .environment(PurchaseStore(client: NoStoreKit(), api: OfflineVocabAPI(), learner: LearnerStore(api: OfflineVocabAPI(), plan: plan)))
        .environment(AdStore(provider: NoInterstitialAds(), learner: LearnerStore(api: OfflineVocabAPI(), plan: plan), defaults: nil))
        .environment(DailyChallengeStore(
            source: LivePuzzleSource(api: OfflineVocabAPI()),
            haptics: NoOpFeedback(),
            sounds: SilentSoundEffects(),
            speech: SilentSpeech(),
            defaults: nil
        ))
}
