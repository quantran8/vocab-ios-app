import SwiftUI

/// Welcome → Collection → Level (optionally through the placement test) or Topics → Routine → Ready → Account
/// (docs/scope-and-level-proposal.md 3.2, 3.3). A collection is divided by level or by topic, so only one of the two
/// follows it. It runs before sign-up: nothing is saved until the account step.
/// Welcome, the test, Account and Ready are whole screens; the questions share `SetupFlowView`'s frame.
struct OnboardingView: View {
    private enum Screen {
        case welcome, setup, placement, account, ready
    }

    @Environment(OnboardingStore.self) private var store
    @Environment(\.motion) private var motion

    private var current: Screen {
        switch store.step {
        case .welcome: .welcome
        case .placement: .placement
        case .account: .account
        case .ready: .ready
        default: .setup
        }
    }

    var body: some View {
        ZStack {
            Color.canvas.ignoresSafeArea()
            screen
                .id(current)
                .transition(motion.stepTransition(isMovingBack: { store.isMovingBack }))
        }
        // Here rather than at each call site: some steps only change once a request answers.
        .animation(motion.animation(MotionTokens.stepSlide), value: store.step)
    }

    @ViewBuilder
    private var screen: some View {
        switch current {
        case .welcome: WelcomeScreen()
        case .setup: SetupFlowView()
        case .placement: PlacementScreen()
        case .account: OnboardingAccountScreen()
        case .ready: ReadyScreen()
        }
    }
}

// MARK: - Welcome

private struct WelcomeScreen: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @Environment(\.motion) private var motion

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // At this frame his body is about 160 pt wide.
                SyllieView(mood: .happy)
                    .frame(width: 267, height: 220)
                    .padding(.vertical, -Spacing.l)
                    .accessibilityHidden(true)

                ScreenTitle("Hi, I’m Syllie")
                    .multilineTextAlignment(.center)
                    .padding(.top, Spacing.xl)

                Text("Answer a few quick questions and I’ll put together a daily lesson that suits you.")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.s)

                if let notice = auth.accountDeletedNotice {
                    Text(verbatim: notice)
                        .font(Typography.secondary)
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.l)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.l)
        }
        .defaultScrollAnchor(.center)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                PinnedActionBar {
                    VStack(spacing: Spacing.s) {
                        PrimaryButton(title: "Get started") {
                            auth.clearError()
                            motion.perform(MotionTokens.transition) { store.begin() }
                        }
                        LegalConsentNote()
                    }
                }
                // Signed in already (an account that hasn't finished onboarding), there is nothing to log in to.
                if auth.phase == .signedOut {
                    AuthFooterLink(prompt: "Already have an account?", link: "Log in") {
                        auth.clearError()
                        store.openSignIn()
                    }
                }
            }
        }
    }
}

/// A step's question (28 pt extrabold) and an optional line under it.
struct OnboardingTitle: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(Typography.stepTitle)
                .tracking(Typography.sheetTracking)
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(Typography.secondary)
                    .foregroundStyle(Color.bodyInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Spacing.l)
    }
}

// MARK: - Setup flow

/// Steps counted by the header: Collection, then Level or Topics (whichever the collection is divided by), Routine.
private let setupStepCount = 3

/// One persistent frame for the questions. The header and pinned action stay mounted;
/// only the step's content slides, forward on next and backward on back.
private struct SetupFlowView: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @Environment(\.motion) private var motion

    var body: some View {
        VStack(spacing: 0) {
            SetupHeader(step: stepNumber) { store.back() }

            ZStack(alignment: .top) {
                content
                    .id(store.step)
                    .transition(motion.stepTransition(isMovingBack: { store.isMovingBack }))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .clipped()

            bottomBar
        }
    }

    @ViewBuilder
    private var content: some View {
        switch store.step {
        case .level: LevelStep()
        case .topics: TopicsStep()
        case .routine: RoutineStep()
        default: CollectionStep()
        }
    }

    private var stepNumber: Int {
        switch store.step {
        case .level, .topics: 2
        case .routine: 3
        default: 1
        }
    }

    private var actionTitle: LocalizedStringKey {
        store.step == .routine ? "Create my study plan" : "Continue"
    }

    private var canAct: Bool {
        switch store.step {
        case .collection: store.canContinueFromCollection
        case .level: store.canContinueFromLevel
        case .topics: store.canContinueFromTopics
        case .routine: store.draft.isComplete && !store.isSaving
        default: false
        }
    }

    private func act() {
        switch store.step {
        case .collection: store.continueFromCollection()
        case .level: store.continueFromLevel()
        case .topics: store.continueToRoutine()
        case .routine: Task { await store.createFlow(isSignedIn: auth.phase == .signedIn) }
        default: break
        }
    }

    /// The topics step says what the choice adds up to, and what's missing while nothing is chosen.
    private var bottomBar: some View {
        PinnedActionBar {
            VStack(spacing: Spacing.s) {
                if store.step == .topics, let total = TopicSelectionTotal.text(for: store.draft, words: store.chosenWordCount) {
                    Text(verbatim: total)
                        .font(Typography.micro.weight(.semibold))
                        .foregroundStyle(Color.mutedInk)
                        .contentTransition(.numericText())
                }
                PrimaryButton(
                    title: actionTitle,
                    requirement: store.step == .topics ? "Choose at least one topic" : nil,
                    isEnabled: canAct,
                    action: act
                )
            }
        }
    }
}

/// "3 topics · 3,030 words" for the topics chosen so far; nil while none is chosen.
enum TopicSelectionTotal {
    /// `words` is the server's count of distinct words, when it has answered.
    static func text(for preferences: LearningPreferences, words: Int? = nil) -> String? {
        let chosen = TopicCatalog.topics(ids: preferences.topicIDs)
        guard !chosen.isEmpty else { return nil }
        var parts = [String(localized: "\(chosen.count) topics", bundle: .appLanguage)]
        // A word can sit in several topics, so a sum is only shown when it is the whole collection's own total
        // or the backend sent every count (docs/scope-and-level-proposal.md 5.1.2).
        if let words {
            parts.append(VocabCollection.wordsText(words))
        } else if preferences.hasAllTopics, let total = preferences.collection?.totalWords {
            parts.append(VocabCollection.wordsText(total))
        } else if chosen.allSatisfy({ $0.totalWords != nil }) {
            parts.append(VocabCollection.wordsText(chosen.reduce(0) { $0 + ($1.totalWords ?? 0) }))
        }
        return parts.joined(separator: " · ")
    }
}

/// System-style back button and one segment per question; the bar says which step this is, so there's no "Step 2 of 4".
private struct SetupHeader: View {
    let step: Int
    let onBack: () -> Void
    @Environment(\.motion) private var motion

    var body: some View {
        HStack(spacing: Spacing.s) {
            BackButton(label: "Back", action: onBack)

            HStack(spacing: Spacing.xxs) {
                ForEach(1...setupStepCount, id: \.self) { index in
                    Capsule()
                        .fill(index <= step ? Color.interactive : Color.track)
                        .frame(height: 6)
                }
            }
            .animation(motion.animation(MotionTokens.progress), value: step)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Step \(step) of \(setupStepCount)"))
        }
        // The back button's circle starts on the margin; its touch target overhangs.
        .padding(.leading, Spacing.screenGutter - (Spacing.minTouchTarget - Spacing.iconButton) / 2)
        .padding(.trailing, Spacing.screenGutter)
        .padding(.top, Spacing.xs)
    }
}

/// A scrolling step body with the frame's margins.
private struct StepPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
    }
}

private struct SaveErrorText: View {
    let message: String?

    var body: some View {
        if let message {
            Label {
                Text(verbatim: message)
            } icon: {
                Image(systemName: "exclamationmark.circle.fill")
            }
            .font(Typography.secondary.weight(.medium))
            .foregroundStyle(Color.destructiveInk)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Spacing.m)
        }
    }
}

// MARK: - Level

private struct LevelStep: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(PlacementTestStore.self) private var placement
    @Environment(\.motion) private var motion

    var body: some View {
        StepPage {
            OnboardingTitle(
                title: "How strong is your vocabulary?",
                subtitle: "Syll brings words at this level and above first, then easier ones."
            )

            PlacementTestCard {
                placement.start(savesLevel: false)
                store.openPlacementTest()
            }
            .padding(.top, Spacing.l)

            Eyebrow(text: "Or choose it yourself")
                .padding(.top, Spacing.l)
                .padding(.bottom, Spacing.xs)

            LevelList(selected: store.level, collection: store.draft.collection) { level in
                motion.perform(MotionTokens.snap) { store.selectLevel(level) }
            }

            SaveErrorText(message: store.errorMessage)
        }
    }
}

private struct PlacementScreen: View {
    @Environment(OnboardingStore.self) private var store

    var body: some View {
        PlacementTestView(
            doneTitle: "Use this level",
            isDoneEnabled: !store.isSaving,
            doneError: store.errorMessage,
            onDone: { result in
                Task { await store.acceptPlacement(result) }
            },
            onChooseLevel: { result in
                store.chooseLevelByHand(after: result)
            },
            onLeave: {
                store.back()
            }
        )
    }
}

// MARK: - Collection

private struct CollectionStep: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(\.motion) private var motion

    var body: some View {
        StepPage {
            OnboardingTitle(
                title: "Which collection do you want to learn?",
                subtitle: "Pick one. You can change it any time."
            )

            Group {
                if store.isCatalogReady {
                    CollectionList(selectedID: store.draft.collectionID) { id in
                        motion.perform(MotionTokens.snap) { store.selectCollection(id) }
                    }
                } else if store.catalogFailed {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        SaveErrorText(message: store.errorMessage)
                        TextLink(title: "Try again", systemImage: "arrow.clockwise") {
                            Task { await store.loadCatalog() }
                        }
                    }
                } else {
                    CollectionListSkeleton()
                }
            }
            .padding(.top, Spacing.l)
        }
        .task {
            if !store.isCatalogReady { await store.loadCatalog() }
        }
    }
}

/// Three rows the size of a collection row: name, one line of description, one of facts.
private struct CollectionListSkeleton: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { index in
                if index > 0 { CardDivider() }
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    SkeletonLine(font: Typography.emphasis, width: 120)
                    SkeletonLine(font: Typography.micro)
                    SkeletonLine(font: Typography.caption, width: 180)
                }
                .padding(Spacing.m)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .skeletonSweep()
        .cardSurface()
        .skeletonAccessibility()
    }
}

// MARK: - Topics

/// Only for a collection divided by topic: nothing is chosen yet, and every chip says how many words it holds.
private struct TopicsStep: View {
    @Environment(OnboardingStore.self) private var store

    var body: some View {
        StepPage {
            OnboardingTitle(
                title: "Which topics do you need to review?",
                subtitle: "Choose the topics you need to review."
            )

            if let collection = store.draft.collection {
                TopicPicker(
                    collection: collection,
                    selectedIDs: store.draft.topicIDs,
                    onToggleTopic: { store.toggleTopic($0) },
                    onToggleAll: { store.toggleAllTopics() },
                    countsSelection: true,
                    showsProgress: false,
                    showsWordCounts: true
                )
                .padding(.top, Spacing.l)
            }

            SaveErrorText(message: store.errorMessage)
        }
        .task(id: store.draft.topicIDs) { await store.refreshWordCount() }
    }
}

// MARK: - Routine

private struct RoutineStep: View {
    @Environment(OnboardingStore.self) private var store

    var body: some View {
        @Bindable var store = store

        StepPage {
            // The only onboarding step with a Spot: the others already lead with lists of choices.
            HStack(alignment: .bottom, spacing: Spacing.s) {
                OnboardingTitle(title: "Your routine")
                SpotTile(art: .calendar, tile: 64, artSize: 50)
            }

            VStack(alignment: .leading, spacing: Spacing.l) {
                // Asks for time, never a word count: the server splits each session (backend auto mode).
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    PlanSectionTitle(text: "How long do you want each session to be?")
                        .fixedSize(horizontal: false, vertical: true)
                    SessionMinutesPicker(selected: store.draft.sessionMinutes) { store.selectSessionMinutes($0) }
                    Text("Syll splits the time between reviews and new words.")
                        .font(Typography.micro)
                        .foregroundStyle(Color.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                DailySpeakingToggle(preferences: $store.draft)
                LearningDaysPicker(
                    selected: store.draft.learningDays,
                    onToggleDay: { store.toggleDay($0) },
                    onToggleEveryDay: { store.toggleEveryDay() }
                )
                ReminderPicker(preferences: $store.draft)
            }
            .padding(.top, Spacing.l)

            SaveErrorText(message: store.errorMessage)
        }
    }
}

// MARK: - Ready

/// The plan in one card, and the first lesson one tap away.
private struct ReadyScreen: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @Environment(PracticeSessionStore.self) private var practice
    @Environment(\.motion) private var motion

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // At this frame his body is about 112 pt wide.
                SyllieView(mood: .proud)
                    .frame(width: 187, height: 154)
                    .padding(.vertical, -Spacing.m)
                    .accessibilityHidden(true)

                ScreenTitle("Your plan is ready")
                    .multilineTextAlignment(.center)
                    .padding(.top, Spacing.l)

                Group {
                    if let minutes = store.draft.sessionMinutes {
                        Text("Your first lesson takes about \(minutes) minutes.")
                    } else {
                        Text("Your first lesson has \(store.draft.wordsPerDay) new words.")
                    }
                }
                    .font(Typography.secondary)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
                    .padding(.top, Spacing.xs)

                summary
                    .padding(.top, Spacing.xl)

                Text("You can change this in Profile.")
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
                    .padding(.top, Spacing.s)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.xl)
            .padding(.bottom, Spacing.l)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                PrimaryButton(title: "Start my first lesson", kind: .practice, action: startFirstLesson)
            }
        }
    }

    private var summary: some View {
        VStack(spacing: 0) {
            if let level = store.level, store.asksLevel {
                row("Vocabulary level") { Text(verbatim: level.rawValue) }
                CardDivider()
            }
            if let collection = store.draft.collection {
                row("Collection") {
                    HStack(spacing: Spacing.xs) {
                        CollectionMarkDot(color: CollectionMarkColor.color(for: collection))
                        if collection.isByLevel {
                            Text(verbatim: collection.name)
                        } else {
                            Text("\(collection.name) · \(store.draft.topicIDs.count) topics")
                        }
                    }
                }
                CardDivider()
                if let words = learnableWords(collection) {
                    row("Words to learn") { Text(verbatim: VocabCollection.wordsText(words)) }
                    CardDivider()
                }
            }
            row("Each session") { SessionSizeText(preferences: store.draft) }
            CardDivider()
            row("Learning days") { LearningDaysSummary.text(store.draft.learningDays) }
            CardDivider()
            row("Reminder") { reminderText }
        }
        .cardSurface()
    }

    /// The whole collection, or for a topic collection the chosen topics' words (nil when a count is missing).
    private func learnableWords(_ collection: VocabCollection) -> Int? {
        if collection.isByLevel || store.draft.hasAllTopics { return collection.totalWords }
        let chosen = TopicCatalog.topics(ids: store.draft.topicIDs)
        guard !chosen.isEmpty, chosen.allSatisfy({ $0.totalWords != nil }) else { return nil }
        return chosen.reduce(0) { $0 + ($1.totalWords ?? 0) }
    }

    private func row<Value: View>(_ label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        CardRow {
            Text(label)
                .foregroundStyle(Color.bodyInk)
            Spacer(minLength: Spacing.s)
            value()
                .font(Typography.emphasis)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private var reminderText: Text {
        guard store.draft.reminderEnabled else { return Text("Off") }
        return Text(verbatim: store.draft.reminderDate.formatted(
            Date.FormatStyle(date: .omitted, time: .shortened, locale: AppLanguage.active.locale)
        ))
    }

    /// Both in one main-actor turn: the route leaves onboarding straight for the session, never showing Home.
    /// Without an account the account step comes first, and starts the lesson once the plan is saved.
    private func startFirstLesson() {
        guard auth.phase == .signedIn else {
            motion.perform(MotionTokens.transition) { store.continueToAccount() }
            return
        }
        Task {
            store.finish()
            await practice.start(.daily)
        }
    }
}

#Preview {
    OnboardingView()
        .environment(OnboardingStore(
            plan: LearningPlanStore(storage: InMemoryPreferencesStore(), reminders: NoReminders()),
            haptics: NoOpFeedback()
        ))
        .environment(PlacementTestStore(api: OfflineVocabAPI(), haptics: NoOpFeedback()))
        .environment(PracticeSessionStore(
            api: OfflineVocabAPI(),
            audio: SilentAudioClips(),
            recorder: NoVoiceRecorder(),
            haptics: NoOpFeedback(),
            transcriber: NoSpeechTranscriber()
        ))
}
