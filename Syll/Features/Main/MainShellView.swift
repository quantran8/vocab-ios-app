import SwiftUI
import UIKit

enum MainTab: CaseIterable, Hashable {
    case home, words, ranking, profile

    var title: LocalizedStringKey {
        switch self {
        case .home: "Home"
        case .words: "My Words"
        case .ranking: "Ranking"
        case .profile: "Profile"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .words: "books.vertical"
        case .ranking: "trophy"
        case .profile: "person.crop.circle"
        }
    }
}

/// Pages the tabs push onto their navigation stacks.
enum ShellPage: Hashable {
    case settings
    case randomPractice
    case challengeMap
    case learningJourney
    case puzzle
    case yearAlbum
}

/// Plan editors Profile presents as bottom sheets.
enum PlanSheet: String, Identifiable {
    case level, focus, routine

    var id: String { rawValue }
}

/// Home · My Words · Ranking · Profile in the system `TabView`, so the tab bar is whatever the OS provides:
/// Liquid Glass on iOS 26+, the classic bar before that. Session screens live outside this shell.
struct MainShellView: View {
    @Environment(LearningPlanStore.self) private var plan
    @Environment(LearnerStore.self) private var learner
    @Environment(AdStore.self) private var ads
    @Environment(ChallengeMapStore.self) private var challengeMap
    @Environment(ChallengeRunStore.self) private var challengeRun
    @Environment(PracticeSessionStore.self) private var practice
    @Environment(LearningJourneyStore.self) private var journey
    @Environment(YearReviewStore.self) private var yearReview
    @Environment(DailyChallengeStore.self) private var puzzle
    @Environment(\.showToast) private var showToast
    /// Owned by the root: the route swap unmounts this view during a session, and closing one returns to this tab.
    @Binding var tab: MainTab
    /// Owned by the root: a session or challenge started from the Challenge Map comes back to it.
    @Binding var homePath: [ShellPage]
    /// Owned by the root too: changing the language rebuilds this view, and Settings must stay open.
    @Binding var profilePath: [ShellPage]
    @State private var wordsPath: [ShellPage] = []
    @State private var rankingPath: [ShellPage] = []
    @State private var planSheet: PlanSheet?
    @State private var paywallReason: PaywallReason?
    /// The deadline of the limit offer last opened by itself, so each offer opens once on this device.
    @AppStorage("limitOfferShownUntil") private var limitOfferShownUntil: Double = 0

    var body: some View {
        TabView(selection: $tab) {
            homeStack
                .tabItem { Label(MainTab.home.title, systemImage: MainTab.home.systemImage) }
                .tag(MainTab.home)

            wordsStack
                .tabItem { Label(MainTab.words.title, systemImage: MainTab.words.systemImage) }
                .tag(MainTab.words)

            rankingStack
                .tabItem { Label(MainTab.ranking.title, systemImage: MainTab.ranking.systemImage) }
                .tag(MainTab.ranking)

            profileStack
                .tabItem { Label(MainTab.profile.title, systemImage: MainTab.profile.systemImage) }
                .tag(MainTab.profile)
        }
        .tint(Color.interactive)
        .minimizingTabBarOnScroll()
        .sheet(item: $paywallReason) { reason in
            PaywallView(reason: reason)
        }
        .task {
            // A session screen may have asked for the next step (choose topics, practise) as it closed.
            var mayOfferLimit = false
            switch practice.consumeFollowUp() {
            case .chooseTopics?: openFocus()
            case .randomPractice?: openRandomPractice()
            case .upgrade?: paywallReason = .words(max: learner.freeLimits?.maxNewWords ?? 0)
            // Between sessions only, and never over a next step the learner just picked.
            case nil: mayOfferLimit = await !ads.presentIfDue()
            }
            async let learnerRefresh: Void = learner.refresh()
            async let mapRefresh: Void = challengeMap.refresh()
            // The shell reappears after every session, so this also picks up a new commit.
            async let journeyRefresh: Void = journey.refreshSummary(force: true)
            // Home's puzzle card shows only once the store has a snapshot; without this it waited for the Profile tab.
            async let puzzleRefresh: Void = puzzle.refresh()
            // In season, Home's Year in Review card; the server caches the year until midnight.
            async let yearRefresh: Void = yearReview.refreshSeason()
            // Settles a run the app was killed in; it refreshes the map again once done.
            await challengeRun.recoverPendingRun()
            _ = await (learnerRefresh, mapRefresh, journeyRefresh, puzzleRefresh, yearRefresh)
            if mayOfferLimit { presentLimitOfferOnce() }
        }
    }

    /// The commit that used up the free words opens the limit offer on the next `/me`: shown at once, a single time.
    private func presentLimitOfferOnce() {
        guard paywallReason == nil, planSheet == nil, let offer = learner.openLimitOffer(),
              offer.expiresAt.timeIntervalSince1970 != limitOfferShownUntil else { return }
        limitOfferShownUntil = offer.expiresAt.timeIntervalSince1970
        paywallReason = .words(max: learner.freeLimits?.maxNewWords ?? 0)
    }

    private var homeStack: some View {
        NavigationStack(path: $homePath) {
            HomeView(
                onOpenChallengeMap: { homePath.append(.challengeMap) },
                onOpenJourney: { homePath.append(.learningJourney) },
                onChooseTopics: openFocus,
                onOpenRandomPractice: openRandomPractice,
                onOpenPuzzle: { homePath.append(.puzzle) }
            )
                .background(Color.canvas)
                // Hidden bar, but the title still names the back button for VoiceOver on pushed pages.
                .navigationTitle(MainTab.home.title)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: ShellPage.self, destination: destination)
        }
    }

    private var wordsStack: some View {
        NavigationStack(path: $wordsPath) {
            MyWordsView(onOpenRandomPractice: { wordsPath.append(.randomPractice) })
                .background(Color.canvas)
                // Hidden bar, but the title still names the back button for VoiceOver on pushed pages.
                .navigationTitle(MainTab.words.title)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: ShellPage.self, destination: destination)
        }
    }

    private var rankingStack: some View {
        NavigationStack(path: $rankingPath) {
            RankingView()
                // Hidden bar, but the title still names the back button for VoiceOver on pushed pages.
                .navigationTitle(MainTab.ranking.title)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: ShellPage.self, destination: destination)
        }
    }

    private var profileStack: some View {
        NavigationStack(path: $profilePath) {
            ProfileView(
                onEditLevel: { planSheet = .level },
                onEditFocus: { planSheet = .focus },
                onEditRoutine: { planSheet = .routine },
                onOpenSettings: { profilePath.append(.settings) },
                onOpenYearAlbum: { profilePath.append(.yearAlbum) }
            )
            .background(Color.canvas)
            // Hidden bar, but the title still names the back button for VoiceOver on pushed pages.
            .navigationTitle(MainTab.profile.title)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ShellPage.self, destination: destination)
        }
        .sheet(item: $planSheet) { sheet in
            planEditor(sheet)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.canvas)
        }
    }

    @ViewBuilder
    private func destination(_ page: ShellPage) -> some View {
        switch page {
        case .settings:
            AppSettingsView()
                .toolbar(.hidden, for: .tabBar)
                .iconOnlyBackButton()
        case .randomPractice:
            RandomPracticeView()
                .toolbar(.hidden, for: .tabBar)
                .iconOnlyBackButton()
        case .challengeMap:
            ChallengeMapView()
                .toolbar(.hidden, for: .tabBar)
                .iconOnlyBackButton()
        case .learningJourney:
            LearningJourneyView()
                .toolbar(.hidden, for: .tabBar)
                .iconOnlyBackButton()
        case .puzzle:
            // Pushed from Home; the game hides the bar and the back swipe itself once a turn is under way.
            DailyChallengeView(isPushed: true, onStudy: {
                homePath.removeAll { $0 == .puzzle }
                Task { await practice.start(.daily) }
            }, onClose: { homePath.removeAll { $0 == .puzzle } })
                .toolbar(.hidden, for: .tabBar)
                .iconOnlyBackButton()
                .onDisappear { Task { await puzzle.refresh() } }
        case .yearAlbum:
            YearAlbumView()
                .toolbar(.hidden, for: .tabBar)
                .iconOnlyBackButton()
        }
    }

    @ViewBuilder
    private func planEditor(_ sheet: PlanSheet) -> some View {
        switch sheet {
        case .level:
            EditLevelView(initial: learner.profile?.proficiencyLevel, collection: plan.current.collection) { level in
                try await learner.updateLevel(level)
                saved(String(localized: "Level updated", bundle: .appLanguage))
            } onPlaced: {
                saved(String(localized: "Level updated", bundle: .appLanguage))
            }
        case .focus:
            EditFocusView(initial: plan.current, initialLevel: learner.profile?.proficiencyLevel) { preferences, level in
                if let level { try await learner.updateLevel(level) }
                try await learner.savePlan(preferences)
                saved(String(localized: "Focus updated", bundle: .appLanguage))
            }
        case .routine:
            EditRoutineView(initial: plan.current) { preferences in
                try await learner.savePlan(preferences)
                saved(String(localized: "Routine updated", bundle: .appLanguage))
            }
        }
    }

    /// A plan sheet saved: it closes and the toast confirms. A failed save never gets here; the sheet shows it.
    private func saved(_ text: String) {
        planSheet = nil
        showToast(.success(text))
    }

    /// The plan sheets hang off the Profile stack, so the Focus editor opens there.
    private func openFocus() {
        tab = .profile
        planSheet = .focus
    }

    private func openRandomPractice() {
        tab = .words
        wordsPath = [.randomPractice]
    }
}

private extension View {
    /// iOS 26+: the Liquid Glass tab bar shrinks while scrolling down. Earlier versions keep the classic bar.
    @ViewBuilder
    func minimizingTabBarOnScroll() -> some View {
        if #available(iOS 26.0, *) {
            tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
    }
}
