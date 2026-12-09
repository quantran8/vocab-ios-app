import SwiftUI

/// Sheet editing the collection and what is learned from it; the routine is untouched. Dismissing discards the draft.
/// What follows the collection depends on how it is divided (docs/scope-and-level-proposal.md 3.5):
/// by level, the vocabulary level and optional priority topics; by topic, the topics themselves.
struct EditFocusView: View {
    /// Saves the plan and, when it changed, the level; throwing keeps the sheet open with the error.
    let onSave: @MainActor (LearningPreferences, CEFRLevel?) async throws -> Void
    @Environment(AppSettingsStore.self) private var settings
    @Environment(LearnerStore.self) private var learner
    @Environment(\.motion) private var motion
    @State private var draft: LearningPreferences
    /// The level as the learner has it now; the level page changes it, and the server only hears of it on save.
    @State private var draftLevel: CEFRLevel?
    @State private var savedLevel: CEFRLevel?
    @State private var showsLevelPage = false
    @State private var showsOrderPage = false
    /// Which way the last page change went, read while the slide runs.
    @State private var isMovingBack = false
    @State private var paywallReason: PaywallReason?
    private let initial: LearningPreferences

    init(
        initial: LearningPreferences,
        initialLevel: CEFRLevel?,
        onSave: @escaping @MainActor (LearningPreferences, CEFRLevel?) async throws -> Void
    ) {
        self.onSave = onSave
        self.initial = initial
        _draft = State(initialValue: initial)
        _draftLevel = State(initialValue: initialLevel)
        _savedLevel = State(initialValue: initialLevel)
    }

    var body: some View {
        ZStack {
            if showsLevelPage {
                levelPage
                    .transition(motion.stepTransition(isMovingBack: { isMovingBack }))
            } else if showsOrderPage {
                orderPage
                    .transition(motion.stepTransition(isMovingBack: { isMovingBack }))
            } else {
                focusPage
                    .transition(motion.stepTransition(isMovingBack: { isMovingBack }))
            }
        }
        .animation(motion.animation(MotionTokens.stepSlide), value: showsLevelPage || showsOrderPage)
    }

    // MARK: Pages

    private var focusPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    SheetCloseButton()
                }

                SheetTitle("Your focus")
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, Spacing.l)

                VStack(alignment: .leading, spacing: Spacing.l) {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        PlanSectionTitle(text: "Collection")
                        collectionChips
                        if let collection = draft.collection {
                            // Which way this collection is divided, so the part below is no surprise.
                            Text(verbatim: collection.factsLine)
                                .font(Typography.micro.weight(.semibold))
                                .foregroundStyle(Color.mutedInk)
                        }
                    }
                    if let collection = draft.collection {
                        if collection.isByLevel {
                            levelRow
                            priorityTopics(collection)
                        } else {
                            if draft.canLearnSequentially { sequentialControls }
                            TopicPicker(
                                collection: collection,
                                selectedIDs: draft.topicIDs,
                                onToggleTopic: { id in
                                    draft.toggleTopic(id)
                                    settings.feedback.selectionChanged()
                                },
                                onToggleAll: {
                                    draft.toggleAllTopics()
                                    settings.feedback.selectionChanged()
                                },
                                countsSelection: true,
                                showsWordCounts: true,
                                order: draft.sequentialTopics ? orderNumbers : [:]
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.l)
        }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                VStack(spacing: Spacing.s) {
                    bottomNote
                    PlanSaveButton(requirement: requirement, isEnabled: canSave) {
                        // The level goes with the plan only when it matters and changed.
                        let level = draft.isByLevel && draftLevel != savedLevel ? draftLevel : nil
                        try await onSave(draft, level)
                    }
                }
            }
        }
        .sheet(item: $paywallReason) { reason in
            PaywallView(reason: reason)
        }
    }

    /// The vocabulary level on its own page, so the sheet's main page stays short.
    private var levelPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    SheetBackButton {
                        isMovingBack = true
                        showsLevelPage = false
                    }
                    Spacer()
                    SheetCloseButton()
                }

                SheetTitle("Vocabulary level")
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, Spacing.s)

                LevelChoiceSection(
                    selected: draftLevel,
                    collection: draft.collection,
                    onSelect: { level in
                        draftLevel = level
                        settings.feedback.selectionChanged()
                    },
                    onPlaced: { level in
                        // The server saved the tested level already.
                        savedLevel = level
                        draftLevel = level
                        isMovingBack = true
                        showsLevelPage = false
                    },
                    onChooseByHand: { level in
                        if let level {
                            savedLevel = level
                            draftLevel = level
                        }
                    }
                )
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.l)
        }
    }

    // MARK: Learn one by one

    private var orderNumbers: [String: Int] {
        Dictionary(uniqueKeysWithValues: draft.orderedTopicIDs.enumerated().map { ($1, $0 + 1) })
    }

    /// Off: new words come from every chosen topic at once. On: one topic at a time, in the order below.
    private var sequentialControls: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Toggle(isOn: Binding(
                get: { draft.sequentialTopics },
                set: { on in
                    draft.sequentialTopics = on
                    if on { draft.topicOrder = draft.orderedTopicIDs }
                    settings.feedback.selectionChanged()
                }
            )) {
                Text("Learn one by one")
                    .font(Typography.emphasis)
                    .foregroundStyle(Color.ink)
            }
            Text("Off: new words come from all your topics, common words first. On: you finish one topic before the next.")
                .font(Typography.micro)
                .foregroundStyle(Color.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
            if draft.sequentialTopics {
                Button {
                    isMovingBack = false
                    showsOrderPage = true
                } label: {
                    HStack {
                        Text("Learning order")
                            .font(Typography.emphasis)
                            .foregroundStyle(Color.ink)
                        Spacer(minLength: Spacing.s)
                        Image(systemName: "chevron.right")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.ink400)
                            .accessibilityHidden(true)
                    }
                    .padding(Spacing.m)
                    .cardSurface()
                    .contentShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
                }
                .buttonStyle(PressScaleButtonStyle())
            }
        }
    }

    /// The chosen topics that still have words, drag to reorder; finished ones sit below and don't move.
    private var orderPage: some View {
        let ids = draft.orderedTopicIDs
        let active = ids.filter { !(TopicCatalog.topic(id: $0)?.isFinished ?? false) }
        let finished = ids.filter { TopicCatalog.topic(id: $0)?.isFinished ?? false }
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                SheetBackButton {
                    isMovingBack = true
                    showsOrderPage = false
                }
                Spacer()
                SheetCloseButton()
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.s)

            SheetTitle("Learning order")
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.top, Spacing.xs)
            Text("Drag to change the order. It takes effect from the next session.")
                .font(Typography.secondary)
                .foregroundStyle(Color.bodyInk)
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.top, Spacing.xs)

            List {
                Section {
                    ForEach(Array(active.enumerated()), id: \.element) { index, id in
                        orderRow(id, number: index + 1, isCurrent: index == 0)
                    }
                    .onMove { source, destination in
                        // Moves are among the active rows; finished topics keep their place at the end.
                        var moved = active
                        moved.move(fromOffsets: source, toOffset: destination)
                        draft.topicOrder = moved + finished
                        settings.feedback.selectionChanged()
                    }
                }
                if !finished.isEmpty {
                    Section {
                        ForEach(finished, id: \.self) { id in
                            orderRow(id, number: nil, isCurrent: false)
                                .moveDisabled(true)
                        }
                    } header: {
                        Text("Finished topics")
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.editMode, .constant(.active))
        }
    }

    private func orderRow(_ id: String, number: Int?, isCurrent: Bool) -> some View {
        let topic = TopicCatalog.topic(id: id)
        return HStack(spacing: Spacing.s) {
            if let number {
                Text(verbatim: "\(number)")
                    .font(Typography.secondary.weight(.heavy).monospacedDigit())
                    .foregroundStyle(Color.mutedInk)
                    .frame(width: Spacing.l)
            }
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: topic?.name ?? id)
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.ink)
                if let total = topic?.total, total > 0 {
                    Text(verbatim: "\(topic?.learned ?? 0)/\(total)")
                        .font(Typography.micro.monospacedDigit())
                        .foregroundStyle(Color.mutedInk)
                }
            }
            Spacer(minLength: Spacing.xs)
            if isCurrent {
                StatusPill("Learning now", tone: .accent)
            }
        }
        .frame(minHeight: Spacing.minTouchTarget)
    }

    // MARK: By level

    private var levelRow: some View {
        Button {
            isMovingBack = false
            showsLevelPage = true
        } label: {
            HStack(spacing: Spacing.s) {
                Text("Vocabulary level")
                    .font(Typography.emphasis)
                    .foregroundStyle(Color.ink)
                Spacer(minLength: Spacing.s)
                if let draftLevel {
                    Text(verbatim: draftLevel.rawValue)
                        .font(Typography.emphasis)
                        .foregroundStyle(Color.ink)
                } else {
                    Text("Choose a level")
                        .font(Typography.secondary.weight(.semibold))
                        .foregroundStyle(Color.link)
                }
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.ink400)
                    .accessibilityHidden(true)
            }
            .padding(Spacing.m)
            .cardSurface()
            .contentShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityAddTraits(.isButton)
    }

    /// Optional: the chosen topics' new words come first, then all the others. Nothing is chosen by default.
    private func priorityTopics(_ collection: VocabCollection) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            PlanSectionTitle(text: "Prioritise topics")
            Text("Optional. The topics you choose come first, then other words.")
                .font(Typography.micro)
                .foregroundStyle(Color.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .leading) {
                ForEach(collection.topics.filter { !$0.isFinished } + collection.topics.filter(\.isFinished)) { topic in
                    TopicChip(
                        title: topic.name,
                        systemImage: topic.systemImage,
                        isSelected: draft.priorityTopicIDs.contains(topic.id),
                        progress: topic.total.map { (learned: topic.learned ?? 0, total: $0) },
                        wordCount: topic.totalWords,
                        isFinished: topic.isFinished
                    ) {
                        draft.togglePriorityTopic(topic.id)
                        settings.feedback.selectionChanged()
                    }
                }
            }
        }
    }

    // MARK: Save

    private var canSave: Bool {
        guard draft.isComplete else { return false }
        return !draft.isByLevel || draftLevel != nil
    }

    private var requirement: LocalizedStringKey {
        draft.isByLevel ? "Choose a level to save" : "Choose at least one topic"
    }

    /// Words learned in a dropped topic stay in review (topic collections), and choosing every priority topic
    /// is the same as choosing none: both are said where the learner is looking.
    @ViewBuilder
    private var bottomNote: some View {
        if draft.isByLevel {
            if let collection = draft.collection, !collection.topics.isEmpty,
               draft.priorityTopicIDs.count == collection.topics.count {
                Text("Prioritising all \(collection.topics.count) topics: same order as no priority.")
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            droppedTopicsNote
            if let total = TopicSelectionTotal.text(for: draft) {
                Text(verbatim: total)
                    .font(Typography.micro.weight(.semibold))
                    .foregroundStyle(Color.mutedInk)
                    .contentTransition(.numericText())
            }
        }
    }

    /// Topics the draft drops that the learner has learned from: their words stay in review.
    private var droppedLearnedTopics: [Topic] {
        guard !draft.isByLevel, initial.collectionID == draft.collectionID else { return [] }
        return TopicCatalog.topics(ids: initial.topicIDs.subtracting(draft.topicIDs)).filter { ($0.learned ?? 0) > 0 }
    }

    /// Names at most `namedDropLimit` dropped topics; beyond that the list would swamp the pinned bar.
    private static let namedDropLimit = 2

    @ViewBuilder
    private var droppedTopicsNote: some View {
        let dropped = droppedLearnedTopics
        if !dropped.isEmpty {
            Group {
                if dropped.count <= Self.namedDropLimit {
                    let names = dropped.map(\.name).formatted(.list(type: .and).locale(AppLanguage.active.locale))
                    Text("Words you learned in \(names) will still come back for review so you don’t forget them. They’ll show up less often as you remember them better.")
                } else {
                    Text("Words you learned in the topics you removed will still come back for review so you don’t forget them. They’ll show up less often as you remember them better.")
                }
            }
            .font(Typography.micro)
            .foregroundStyle(Color.mutedInk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Switching collection resets what was chosen inside it, since each collection has its own.
    /// A free learner stays on the saved collection: the others are dimmed and offer Premium.
    private var collectionChips: some View {
        let locked = learner.lockedCollectionID(saved: initial.collectionID)
        return FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .leading) {
            ForEach(TopicCatalog.collections) { collection in
                let isLocked = locked.map { $0 != collection.id } ?? false
                TopicChip(
                    title: collection.name,
                    isSelected: collection.id == draft.collectionID,
                    mark: CollectionMarkColor.color(for: collection),
                    isLocked: isLocked
                ) {
                    guard !isLocked else {
                        paywallReason = .collection
                        return
                    }
                    guard collection.id != draft.collectionID else { return }
                    draft.selectCollection(collection.id)
                    settings.feedback.selectionChanged()
                }
            }
        }
    }
}
