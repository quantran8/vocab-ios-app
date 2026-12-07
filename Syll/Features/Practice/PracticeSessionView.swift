import SwiftUI

/// Everything between tapping a practice button and returning to the tab it was started from.
struct PracticeSessionView: View {
    @Environment(PracticeSessionStore.self) private var store
    @Environment(LearnerStore.self) private var learner
    @Environment(LearningPlanStore.self) private var plan
    @Environment(\.motion) private var motion

    var body: some View {
        switch store.stage {
        case .idle:
            EmptyView()
        case .planning:
            StatusScreen(title: "Preparing your session", isBusy: true, showsFlyingSyllie: true)
        case .committing:
            StatusScreen(title: "Saving your progress", isBusy: true, showsFlyingSyllie: true)
        case .empty where store.isDaily && store.newWords?.withheldReason == .scopeExhausted:
            // Nothing new left in the scope and nothing due: offer the ways forward instead of a blank screen.
            StatusScreen(title: "You’ve learned every new word here", message: plan.current.hasAllTopics
                ? Text("You can still review and practise the words you learned. Choose another collection to learn new words.")
                : Text("You can still review and practise the words you learned. Choose another topic or collection to learn new words."),
                art: .fullJar) {
                PrimaryButton(title: plan.current.hasAllTopics ? "Change collection" : "Choose topics") {
                    motion.perform(MotionTokens.transition) { store.close(followUp: .chooseTopics) }
                }
                SecondaryButton(title: "Practise") {
                    motion.perform(MotionTokens.transition) { store.close(followUp: .randomPractice) }
                }
                closeButton
            }
        case .empty where store.isDaily && store.newWords?.withheldReason == .freeLimit:
            // The free plan's new words are used up and nothing is due.
            StatusScreen(title: "You’ve learned all your free words", message: Text("Upgrade to Premium to keep learning new words. You can still practise the words you learned."),
                         art: .fullJar) {
                PrimaryButton(title: "Get Premium", systemImage: "sparkles") {
                    motion.perform(MotionTokens.transition) { store.close(followUp: .upgrade) }
                }
                SecondaryButton(title: "Practise") {
                    motion.perform(MotionTokens.transition) { store.close(followUp: .randomPractice) }
                }
                closeButton
            }
        case .empty:
            StatusScreen(title: "Nothing to practise right now", message: emptyMessage,
                         art: store.isSpeakingPractice && !store.canRecord ? .micOff : .cardStack) {
                closeButton
            }
        case .opening, .running:
            PracticeFlowView()
        case .finished(let summary):
            SessionFinishView(summary: summary)
        case .failed(.planning(let message)):
            StatusScreen(title: "Couldn’t start the session", message: Text(verbatim: message), art: .crashedPlane) {
                retryButton("Try again")
                closeButton
            }
        case .failed(.commit(let message)):
            StatusScreen(title: "Your progress isn’t saved yet", message: Text(verbatim: message), art: .crashedPlane) {
                retryButton("Try saving again")
            }
        case .failed(.sessionLost(let message)):
            StatusScreen(title: "Session ended", message: Text(verbatim: message)) {
                closeButton
            }
        }
    }

    private var emptyMessage: Text {
        if store.isWeakPractice { return Text("Words you keep missing will show up here.") }
        if store.isSpeakingPractice {
            return store.canRecord
                ? Text("Learned words with a pronunciation will show up here.")
                : Text("Allow microphone access in Settings to practice speaking.")
        }
        if store.isReviewOnly { return Text("No words are waiting for review right now.") }
        if store.practiceFilter != nil { return Text("You haven’t learned any words from this source yet.") }
        // No checkpoint gate any more: an old pending review never shows Daily as blocked.
        return Text("Check back after learning more words.")
    }

    private var closeButton: some View {
        SecondaryButton(title: "Close") {
            motion.perform(MotionTokens.transition) { store.close() }
        }
    }

    private func retryButton(_ title: LocalizedStringKey) -> some View {
        PrimaryButton(title: title) {
            Task { await store.retry() }
        }
    }
}

/// Centered status with optional spinner and actions. Also used while the account loads.
/// `showsFlyingSyllie` swaps the spinner for Syllie flying in place, except with reduced motion.
struct StatusScreen<Actions: View>: View {
    let title: LocalizedStringKey
    var message: Text?
    var isBusy = false
    var showsFlyingSyllie = false
    /// The Scene of an empty, done or error screen (docs/illustration-inventory.md).
    var art: Illustration?
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: Spacing.m) {
            Spacer()
            if isBusy {
                BusyIndicator(showsFlyingSyllie: showsFlyingSyllie)
            } else if let art {
                IllustrationScene(art: art, height: 200)
                    .padding(.bottom, Spacing.xs)
            }
            Text(title)
                .font(Typography.screenTitle)
                .tracking(Typography.tightTracking)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            message
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            VStack(spacing: Spacing.s) {
                actions
            }
        }
        .padding(.horizontal, Spacing.screenGutter)
        .padding(.bottom, Spacing.m)
    }
}

extension StatusScreen where Actions == EmptyView {
    init(title: LocalizedStringKey, message: Text? = nil, isBusy: Bool = false, showsFlyingSyllie: Bool = false,
         art: Illustration? = nil) {
        self.init(title: title, message: message, isBusy: isBusy, showsFlyingSyllie: showsFlyingSyllie, art: art) { EmptyView() }
    }
}

/// Spinner, or Syllie flying in place when asked for and motion is allowed.
private struct BusyIndicator: View {
    let showsFlyingSyllie: Bool
    @Environment(\.motion) private var motion

    var body: some View {
        if showsFlyingSyllie && !motion.reduceMotion {
            SyllieLoadingView()
                .frame(width: 240, height: 240)
        } else {
            ProgressView()
                .controlSize(.large)
        }
    }
}

/// One persistent header for every part's opening screen and every step; what is below it transitions.
private struct PracticeFlowView: View {
    @Environment(PracticeSessionStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var isConfirmingExit = false
    @State private var reportTarget: ContentReportTarget?

    var body: some View {
        ZStack {
            if case .opening(let opening) = store.stage {
                PartOpeningView(opening: opening) {
                    motion.perform(MotionTokens.transition) { store.startPart() }
                }
                .environment(\.stepActionBarHost, store.stepIndex)
                .id(store.stepIndex)
                .transition(motion.stepTransition)
            } else if let step = store.currentStep {
                stepView(step)
                    .environment(\.stepActionBarHost, store.stepIndex)
                    .environment(\.contentReportAction, reportAction)
                    .id(store.stepIndex)
                    .transition(motion.stepTransition)
            }
        }
        // Only the step content slides; its bottom bar is drawn here and stays in place.
        .hostsStepActionBar()
        .safeAreaInset(edge: .top) {
            let progress = store.partProgress
            let isOpening = store.stage != .running
            FlowHeader(
                stage: partName(progress.part),
                stageCurrent: progress.current,
                stageTotal: progress.total,
                step: isOpening ? 0 : progress.current,
                totalSteps: progress.total,
                onClose: {
                    if isOpening && !store.hasUnsavedProgress {
                        motion.perform(MotionTokens.transition) { store.close() }
                    } else {
                        isConfirmingExit = true
                    }
                }
            )
            .padding(.horizontal, Spacing.practiceGutter)
            .padding(.top, Spacing.xxs)
            .padding(.bottom, Spacing.s)
            .background(Color.canvas)
        }
        .contentReportSheet($reportTarget)
        .sheet(isPresented: $isConfirmingExit) {
            ConfirmSheet(
                style: .leavePractice,
                title: "Leave the session?",
                message: "Progress only counts once the whole session is finished.",
                cancelTitle: "Keep practising",
                confirmTitle: "Leave without saving"
            ) {
                isConfirmingExit = false
                motion.perform(MotionTokens.transition) { store.close() }
            }
        }
    }

    /// The step's report flag (beside the question, or in a Learn card's details row); it captures what's on
    /// screen when tapped. Nil where reporting is off.
    private var reportAction: ContentReportAction? {
        guard store.contentReportTarget != nil else { return nil }
        return ContentReportAction(isEnabled: store.canOpenContentReport) {
            reportTarget = store.contentReportTarget
        }
    }

    private func partName(_ part: SessionPart.Kind) -> LocalizedStringKey {
        switch part {
        case .review: "Review"
        case .newWords: "New words"
        case .newMeanings: "New meanings"
        case .practice: "Practice"
        }
    }

    @ViewBuilder
    private func stepView(_ step: PlanStep) -> some View {
        switch step {
        case .learn(_, let card):
            LearnCardStep(card: card)
        case .practice(let phase, let task):
            if let attempt = store.attempts[task.id] {
                if phase == .knownCheck, let card = store.knownCheckOffer {
                    LearnCardStep(card: card, offersKnownCheck: true)
                } else {
                    PracticeTaskView(attempt: attempt)
                }
            }
        }
    }
}

/// Picks the view for a task's template. Shared by live sessions and Practice Lab.
struct PracticeTaskView: View {
    let attempt: TaskAttempt

    var body: some View {
        switch attempt.task.template {
        case .select: ChoiceTaskView(attempt: attempt)
        case .clozeSelect: ClozeTaskView(attempt: attempt)
        case .typing: TypingTaskView(attempt: attempt)
        case .flyReorder: ReorderTaskView(attempt: attempt)
        case .match: MatchTaskView(attempt: attempt)
        case .surgery: SurgeryTaskView(attempt: attempt)
        case .recording: RecordingTaskView(attempt: attempt)
        }
    }
}

private struct LearnCardStep: View {
    let card: LearnCard
    var offersKnownCheck = false
    @Environment(PracticeSessionStore.self) private var store
    @Environment(LearnerStore.self) private var learner
    @Environment(\.motion) private var motion
    @State private var otherMeanings: [WordDetail.Meaning] = []
    @State private var isShowingOtherMeanings = false

    var body: some View {
        let word = VocabularyItem(
            id: card.word,
            term: card.word,
            meaningVi: card.meaning,
            example: card.examples?.first?.text ?? "",
            exampleTranslation: card.examples?.first?.translation,
            definitionEN: card.definition,
            ipa: card.ipa,
            partsOfSpeech: card.partOfSpeech.map { [$0] } ?? []
        )
        ScrollView {
            VStack(spacing: 0) {
                WordIntroContent(
                    word: word,
                    presentation: word.introPresentation,
                    playAudio: card.audio.map { clip in { store.playClip(clip) } },
                    isPlayingAudio: store.audio.isPlaying,
                    style: .card,
                    kindLabel: card.isExpansion ? "New meaning of a word you know" : "New word"
                )
                if !otherMeanings.isEmpty {
                    OtherMeaningsLink(count: otherMeanings.count) { isShowingOtherMeanings = true }
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Spacing.practiceGutter)
            .padding(.top, Spacing.m)
            .padding(.bottom, Spacing.l)
        }
        .stepActionBar {
            PinnedActionBar(endsWithText: offersKnownCheck, gutter: Spacing.practiceGutter) {
                if offersKnownCheck {
                    VStack(spacing: Spacing.xs) {
                        PrimaryButton(title: "Continue") {
                            motion.perform(MotionTokens.transition) { store.declineKnownCheck() }
                        }
                        SecondaryButton(title: card.isExpansion ? "I know this meaning" : "I know this word", kind: .plain) {
                            motion.perform(MotionTokens.transition) { store.markKnown() }
                        }
                        .accessibilityHint(card.isExpansion ? Text("Skips learning this meaning") : Text("Skips learning this word"))
                    }
                } else {
                    PrimaryButton(title: "Continue") {
                        motion.perform(MotionTokens.transition) { store.advance() }
                    }
                }
            }
        }
        .task(id: card.wordId) { await loadOtherMeanings() }
        .task(id: card) { await autoplay() }
        .sheet(isPresented: $isShowingOtherMeanings) {
            OtherMeaningsSheet(lemma: card.word, meanings: otherMeanings)
        }
    }

    /// A new word is heard once as its card appears, after the step transition so the sound lands on the card.
    /// Leaving the step cancels it; the store stops any sound on advance.
    private func autoplay() async {
        guard let clip = card.audio else { return }
        try? await Task.sleep(for: Self.autoplayDelay)
        guard !Task.isCancelled, store.stage == .running else { return }
        store.playClip(clip)
    }

    private static let autoplayDelay: Duration = .milliseconds(350)

    /// Reference only, so a failed load just leaves the link out.
    private func loadOtherMeanings() async {
        guard let wordID = card.wordId, let detail = try? await learner.wordDetail(id: wordID) else { return }
        let others = detail.meanings.filter { $0.meaningId != card.meaningId }
        motion.perform(MotionTokens.transition) { otherMeanings = others }
    }
}

/// "Other meanings" with its count: reference only, so it never tells the learner what is known or new.
private struct OtherMeaningsLink: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "book")
                    .accessibilityHidden(true)
                Text("Other meanings")
                StatusPill(Text(count, format: .number), tone: .accent)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .font(Typography.secondary.weight(.semibold))
            .foregroundStyle(Color.link)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel(Text("Other meanings, \(count)"))
        .accessibilityHint(Text("For reference only. Not part of this lesson."))
        .padding(.top, Spacing.xs)
    }
}

/// The end of a session in two beats (design/ui-design-mockup/ui-mockup.html, 1.12): the celebration first, then the numbers.
private struct SessionFinishView: View {
    let summary: CommitSummary
    @Environment(PracticeSessionStore.self) private var store
    @Environment(LearningPlanStore.self) private var plan
    @Environment(\.motion) private var motion
    @State private var showsSummary = false

    var body: some View {
        let result = store.result(for: summary)
        ZStack {
            if showsSummary {
                PracticeResultsView(
                    result: result,
                    effort: store.effort,
                    scopeEvents: store.scopeEvents,
                    onChooseTopics: { motion.perform(MotionTokens.transition) { store.close(followUp: .chooseTopics) } },
                    firstTryCount: store.firstTryCount,
                    onPracticeAgain: store.canPracticeAgain ? { Task { await store.practiceAgain() } } : nil,
                    onDone: { motion.perform(MotionTokens.transition) { store.close() } }
                )
                .transition(motion.stepTransition)
            } else {
                SessionCelebrationView(
                    celebration: SessionCelebration(result: result, effort: store.effort, scopeEvents: store.scopeEvents,
                                                    finishedScopeName: finishedScopeName),
                    onContinue: { motion.perform(MotionTokens.transition) { showsSummary = true } }
                )
                .transition(motion.stepTransition)
            }
        }
    }

    /// The collection this session finished; a finished topic alone is not called out.
    private var finishedScopeName: String? {
        guard store.scopeEvents?.collectionCompleted == true else { return nil }
        return plan.current.collection?.name
    }
}

/// Shown under the results when this session finished the whole collection.
struct ScopeCompletionCard: View {
    let events: ScopeEvents
    @Environment(PracticeSessionStore.self) private var store
    @Environment(LearningPlanStore.self) private var plan
    @Environment(\.motion) private var motion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(alignment: .top, spacing: Spacing.s) {
                IconBadge(systemImage: "trophy.fill", tone: .reward)
                    .symbolBounceOnce(after: MotionTokens.resultSymbolBounce)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    title
                        .font(Typography.emphasis)
                        .foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Your learned words will still be reviewed. Choose another collection to learn new words.")
                        .font(Typography.secondary)
                        .foregroundStyle(Color.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(Spacing.m)
        .cardSurface()
        .accessibilityElement(children: .contain)
    }

    private var title: Text {
        Text("You’ve learned every word in \(plan.current.collection?.name ?? "")!")
    }
}
