import SwiftUI

struct HomeView: View {
    @Environment(PracticeSessionStore.self) private var practice
    @Environment(LearnerStore.self) private var learner
    @Environment(LearningPlanStore.self) private var plan
    @Environment(ChallengeMapStore.self) private var challengeMap
    @Environment(LearningJourneyStore.self) private var journey
    @Environment(DailyChallengeStore.self) private var puzzle
    @Environment(YearReviewStore.self) private var yearReview
    @Environment(\.motion) private var motion
    /// Pushes the Challenge Map onto Home's navigation stack.
    var onOpenChallengeMap: () -> Void = {}
    /// Pushes the learning journey (history) onto Home's navigation stack.
    var onOpenJourney: () -> Void = {}
    /// Opens the Focus sheet (topics and collection).
    var onChooseTopics: () -> Void = {}
    var onOpenRandomPractice: () -> Void = {}
    /// Pushes the Puzzle Challenge onto Home's navigation stack.
    var onOpenPuzzle: () -> Void = {}
    @State private var isChoosingReviewLoad = false
    @State private var isShowingLessonInfo = false
    @State private var showsAllTopics = false
    @State private var paywallReason: PaywallReason?
    @State private var isShowingYearReview = false

    var body: some View {
        let due = learner.home?.dueCount ?? 0
        let status = DailyLessonStatus(home: learner.home, goal: plan.current.wordsPerDay)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                dailyLesson(status, due: due)
                    .padding(.top, LessonMascot.bottomMargin)

                // In season only (1/12–31/1), and only when the year has a set; a failed load shows nothing.
                if let entry = yearReview.seasonEntry {
                    YearReviewHomeCard(entry: entry, review: yearReview.seasonReview) { isShowingYearReview = true }
                        .padding(.top, Spacing.m)
                }

                // Learn first, play after. Hidden until the first session is saved, and whenever loading failed.
                if puzzle.snapshot != nil, puzzle.status != .hidden {
                    PuzzleEntryCard(action: onOpenPuzzle)
                        .padding(.top, Spacing.m)
                }

                if let collection = TopicCatalog.collection(id: plan.current.collectionID) {
                    // A level collection reads by level, once the backend has described its levels.
                    Group {
                        if collection.isByLevel, !collection.levels.isEmpty {
                            LevelLearningSection(
                                collection: collection,
                                level: learner.profile?.proficiencyLevel,
                                priorityTopics: plan.current.priorityTopics,
                                onChange: onChooseTopics
                            )
                        } else {
                            learningSection(collection)
                        }
                    }
                    .padding(.top, Spacing.xl)
                }

                // History comes after what to learn today; a failure here never blocks the lesson above.
                LearningJourneyCard(onOpen: onOpenJourney)
                    .padding(.top, Spacing.xl)
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
        .refreshable {
            async let learnerRefresh: Void = learner.refresh()
            async let mapRefresh: Void = challengeMap.refresh()
            async let journeyRefresh: Void = journey.refreshSummary(force: true)
            async let puzzleRefresh: Void = puzzle.refresh()
            _ = await (learnerRefresh, mapRefresh, journeyRefresh, puzzleRefresh)
        }
        // Never mid-session (Home isn't on screen then), at most once per launch.
        .task(id: learner.home?.reviewLoad?.promptChoice) {
            if learner.shouldOfferReviewChoice, !practice.isActive { isChoosingReviewLoad = true }
        }
        .sheet(isPresented: $isChoosingReviewLoad, onDismiss: {
            Task { await learner.acknowledgeReviewChoice() }
        }) {
            if let load = learner.home?.reviewLoad {
                ReviewLoadChoiceSheet(
                    load: load,
                    goal: learner.profile?.settings.dailyNewWordGoal ?? plan.current.wordsPerDay,
                    onExtraReview: { startReviewOnly() },
                    onLower: { value, mode in try await learner.setNewWordOverride(value: value, mode: mode) }
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.canvas)
            }
        }
        .sheet(item: $paywallReason) { reason in
            PaywallView(reason: reason)
        }
        .fullScreenCover(isPresented: $isShowingYearReview) {
            YearReviewLiveView(year: yearReview.season) { isShowingYearReview = false }
        }
    }

    /// Today is already a study day (design/ui-design-mockup/ui-mockup.html, 1.1c): the card then offers the next session as an extra
    /// ("Up next", "Keep learning"). Unknown while the journey hasn't loaded, and then the card stays as before.
    private var hasStudiedToday: Bool {
        journey.summary?.hasStudied(on: .now) == true
    }

    /// Words the learner keeps missing, offered in the card's footer once today is a study day. The day's first
    /// action is always the lesson, so never before.
    private var weakWordsOffer: Int? {
        guard hasStudiedToday, !learner.isLoadingHome, let count = learner.wordStats?.needPracticeWords, count > 0 else { return nil }
        return count
    }

    /// The footer offers reviews beyond this daily session’s allocation.
    /// Out of new words, the Daily card's own button already reviews.
    private func showsExtraReview(_ status: DailyLessonStatus) -> Bool {
        if case .exhaustedNoCustom = status.scope { return false }
        if status.freeWordsUsedUp != nil { return false }
        return status.backlog > status.sessionReviews
    }

    /// What the next session holds, naming only the parts it has ("8 new", not "0 to review · 8 new").
    /// One column per part of the session, in session order, each with its Spot (design/ui-design-mockup/ui-mockup.html, 1.1).
    /// The picture names the kind of part, never the amount; a part with nothing in it has no column.
    private func sessionParts(_ status: DailyLessonStatus) -> some View {
        let parts: [(Illustration, Int, LocalizedStringKey)] = [
            (.reviewCards, status.sessionReviews, "to review"),
            (.newWordBox, status.sessionNewWords, "new words"),
            (.newMeaning, status.sessionExpansions, "new meanings"),
        ].filter { $0.1 > 0 }
        return HStack(alignment: .top, spacing: Spacing.xs) {
            ForEach(parts, id: \.0) { art, count, caption in
                VStack(spacing: 0) {
                    SpotTile(art: art)
                    Text(count, format: .number)
                        .font(Typography.screenTitle.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Color.ink)
                        .padding(.top, Spacing.xs)
                    Text(caption)
                        .font(Typography.micro)
                        .foregroundStyle(Color.mutedInk)
                        .multilineTextAlignment(.center)
                        .padding(.top, Spacing.xxs)
                }
                .frame(maxWidth: .infinity)
            }
            // Three columns always share the width, so one or two parts keep their place from the leading edge.
            ForEach(parts.count..<3, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
        }
    }

    /// `sessionParts` before the server answers: no picture and no number, so nothing is shown that may turn out wrong.
    private var sessionPartsSkeleton: some View {
        HStack(alignment: .top, spacing: Spacing.xs) {
            ForEach(0..<3, id: \.self) { _ in
                VStack(spacing: 0) {
                    SkeletonBlock(width: 72, height: 72, radius: Radii.card)
                    SkeletonLine(font: Typography.screenTitle.weight(.heavy), width: 32)
                        .padding(.top, Spacing.xs)
                    SkeletonLine(font: Typography.micro, width: 64)
                        .padding(.top, Spacing.xxs)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .skeletonSweep()
        .skeletonAccessibility()
    }

    private func sessionCounts(_ status: DailyLessonStatus) -> Text? {
        let parts = [
            status.sessionReviews > 0 ? Text("\(status.sessionReviews) to review") : nil,
            status.sessionNewWords > 0 ? Text("\(status.sessionNewWords) new") : nil,
            status.sessionExpansions > 0 ? Text("\(status.sessionExpansions) new meanings") : nil,
        ].compactMap(\.self)
        guard let first = parts.first else { return nil }
        return parts.dropFirst().reduce(first) { $0 + Text(verbatim: " · ") + $1 }
    }

    // MARK: Header

    /// One row, no wordmark and no greeting (design/ui-design-mockup/ui-mockup.html, 1.1): Syllie on the left, the learner's lifetime LP
    /// on the right, centred on his body. LP is the only number at the top; "Today’s lesson" is the screen's VoiceOver header.
    private var header: some View {
        HStack(alignment: .top) {
            LessonMascot()
            Spacer(minLength: Spacing.s)
            if let lp = learner.profile?.tierSummary?.lifetimeLP {
                lpPill(lp)
                    .padding(.top, LessonMascot.bodyCenterY - Self.lpPillHeight / 2)
            }
        }
        // The artboard keeps room above Syllie for his props; that room may run under the status bar.
        .padding(.top, Spacing.xs - LessonMascot.topMargin)
    }

    private static let lpPillHeight: CGFloat = Spacing.l + Spacing.xs

    private func lpPill(_ lp: Int) -> some View {
        HStack(spacing: Spacing.xxs) {
            Image(systemName: "bolt.fill")
                .font(Typography.micro.weight(.bold))
                .foregroundStyle(Color.reward)
                .accessibilityHidden(true)
            Text(lp, format: .number.locale(AppLanguage.active.locale))
                .font(Typography.secondary.weight(.bold).monospacedDigit())
                .contentTransition(.numericText(value: Double(lp)))
        }
        .foregroundStyle(Color.rewardInk)
        .padding(.horizontal, Spacing.s)
        .frame(height: Self.lpPillHeight)
        .background(Color.rewardSurface, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(lp) LP"))
    }

    // MARK: Daily lesson

    /// The screen's one main action: this session's counts and the Blue practice button.
    private func dailyLesson(_ status: DailyLessonStatus, due: Int) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Spacing.xxs) {
                    // Out of new words, the card says so itself and keeps its name.
                    Eyebrow(text: hasStudiedToday && !learner.isLoadingHome && status.scope != .exhaustedNoCustom
                            ? "Up next" : "Today’s lesson")
                        .accessibilityAddTraits(.isHeader)
                    // Full touch target without making the eyebrow row taller.
                    if status.scope != .exhaustedNoCustom, status.freeWordsUsedUp == nil {
                        lessonInfoButton(status)
                            .padding(.vertical, -(Spacing.minTouchTarget - Spacing.l) / 2)
                    }
                    if learner.isLoadingHome {
                        Spacer(minLength: Spacing.xs)
                        SkeletonLine(font: Typography.micro, width: 80)
                            .skeletonSweep()
                            .accessibilityHidden(true)
                    } else if status.scope != .exhaustedNoCustom, let minutes = status.estimatedMinutes {
                        Spacer(minLength: Spacing.xs)
                        Text("About \(minutes) min")
                            .font(Typography.micro.monospacedDigit())
                            .foregroundStyle(Color.mutedInk)
                    }
                }
                .frame(minHeight: Spacing.l)

                if !learner.isLoadingHome, let notice = completionNotice {
                    Text(verbatim: notice)
                        .font(Typography.secondary.weight(.semibold))
                        .foregroundStyle(Color.success)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.xs)
                }

                if learner.isLoadingHome {
                    sessionPartsSkeleton
                        .padding(.top, Spacing.m)
                } else if case .exhaustedNoCustom = status.scope {
                    HStack(alignment: .top, spacing: Spacing.s) {
                        SpotTile(art: .jarSpot)
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            (plan.current.hasAllTopics
                             ? Text("You’ve learned all of \(plan.current.collection?.name ?? "")")
                             : Text("You’ve learned all your selected topics"))
                                .font(Typography.screenTitle.weight(.heavy))
                            Text("Your learned words will still be reviewed. Choose another collection to learn new words.")
                                .font(Typography.secondary)
                                .foregroundStyle(Color.bodyInk)
                        }
                    }
                    .padding(.top, Spacing.s)
                } else if let max = status.freeWordsUsedUp {
                    HStack(alignment: .top, spacing: Spacing.s) {
                        IconBadge(systemImage: "crown", tone: .premium)
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text("You’ve learned your \(max) free words")
                                .font(Typography.screenTitle.weight(.heavy))
                            // The free limit holds back new words only: reviews and new meanings of known words go on.
                            // "Premium" in the paywall's signature gradient.
                            Text("You still review and learn new meanings of words you know. Upgrade to \(Text(verbatim: "Premium").foregroundStyle(PremiumGradient.accent)) to learn new words.")
                                .font(Typography.secondary)
                                .foregroundStyle(Color.bodyInk)
                        }
                    }
                    .padding(.top, Spacing.s)
                } else if let counts = sessionCounts(status) {
                    sessionParts(status)
                        .padding(.top, Spacing.m)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(counts)
                }

                actions(status, due: due)
                    .padding(.top, Spacing.m)
            }
            .padding(Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)

            // At most one footer row: weak words once today is studied, otherwise the extra reviews.
            if let weak = weakWordsOffer {
                weakWordsRow(weak)
            } else if showsExtraReview(status) {
                VStack(spacing: 0) {
                    CardDivider()
                    Button(action: startReviewOnly) {
                        HStack(spacing: Spacing.s) {
                            IconBadge(systemImage: "arrow.clockwise", tone: .success)
                            VStack(alignment: .leading, spacing: Spacing.xxs) {
                                Text("\(max(0, status.backlog - status.sessionReviews)) more words waiting")
                                    .font(Typography.secondary.weight(.bold))
                                Text("Review \(status.sessionReviews) words separately, without new words")
                                    .font(Typography.micro).foregroundStyle(Color.mutedInk)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").foregroundStyle(Color.ink400)
                        }
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, Spacing.m)
                        .padding(.vertical, Spacing.m)
                    }
                    .buttonStyle(.plain)
                }
                .background(Color.surface)
            }
        }
        .cardSurface()
    }

    /// Starts Weak Words at once, like "Practice now" on My Words; the count is the same "Need practice" figure.
    private func weakWordsRow(_ count: Int) -> some View {
        VStack(spacing: 0) {
            CardDivider()
            Button { start(.weakWordsPractice) } label: {
                HStack(spacing: Spacing.s) {
                    IconBadge(systemImage: "scope", tone: .error)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text("\(count) words need practice")
                            .font(Typography.secondary.weight(.bold))
                        Text("Practise just the words you often miss")
                            .font(Typography.micro).foregroundStyle(Color.mutedInk)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(Color.ink400)
                }
                .foregroundStyle(Color.ink)
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.m)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .background(Color.surface)
    }

    // MARK: Learning now

    /// The collection being learned and its chosen topics (the first three until expanded); bars use the collection's
    /// mark colour, a finished collection's or topic's bar is green.
    private func learningSection(_ collection: VocabCollection) -> some View {
        let mark = CollectionMarkColor.color(for: collection)
        let preferences = plan.current
        // Learning one by one: the topics in their learning order, the current one and the next named under the name.
        let topics = preferences.sequentialTopics
            ? preferences.orderedTopicIDs.compactMap { TopicCatalog.topic(id: $0) }
            : TopicCatalog.topics(ids: preferences.topicIDs)
        // The server knows which topics still have words, so its sequence wins over this device's order.
        let sequence = learner.home?.scope?.sequence
        let open: [Topic] = {
            let current = sequence?.currentTopicId.flatMap { TopicCatalog.topic(id: $0) }
            let next = sequence?.nextTopicId.flatMap { TopicCatalog.topic(id: $0) }
            if let current { return [current] + (next.map { [$0] } ?? []) }
            return topics.filter { !$0.isFinished }
        }()
        return VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Learning") {
                TextLink(title: "Change", action: onChooseTopics)
            }

            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    // Dot and name take the whole line; a long name shrinks to 80% and then truncates.
                    HStack(spacing: Spacing.xs) {
                        CollectionMarkDot(color: mark)
                        Text(verbatim: collection.name)
                            .font(Typography.wordClass.weight(.bold))
                            .foregroundStyle(Color.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .truncationMode(.tail)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if preferences.sequentialTopics, let current = open.first {
                        Group {
                            if open.count > 1 {
                                Text("Learning \(current.name) · next \(open[1].name)")
                            } else {
                                Text("Learning \(current.name)")
                            }
                        }
                        .font(Typography.secondary)
                        .foregroundStyle(Color.mutedInk)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .padding(.top, Spacing.xxs)
                    }
                    if let total = collection.total, total > 0 {
                        let learned = collection.learned ?? 0
                        ProgressBar(fraction: CGFloat(learned) / CGFloat(total), color: learned >= total ? Color.success : mark, height: 10)
                            .padding(.top, Spacing.s)
                        // Under the bar: "128 / 600 words", or once finished the pill and the total (no "600 / 600").
                        HStack(spacing: Spacing.xs) {
                            if learned >= total {
                                StatusPill("Complete", tone: .success, systemImage: "checkmark")
                                Text("\(total) words")
                            } else {
                                Text("\(learned) / \(total) words")
                            }
                        }
                        .font(Typography.secondary.monospacedDigit())
                        .foregroundStyle(Color.mutedInk)
                        .padding(.top, Spacing.xs)
                    }
                }
                .accessibilityElement(children: .combine)
                .padding(Spacing.m)

                let visible = showsAllTopics ? topics : Array(topics.prefix(Self.collapsedTopicLimit))
                ForEach(visible) { topic in
                    CardDivider()
                    topicRow(topic, mark: mark)
                }
                if topics.count > Self.collapsedTopicLimit {
                    CardDivider()
                    Button {
                        motion.perform(MotionTokens.transition) { showsAllTopics.toggle() }
                    } label: {
                        HStack(spacing: Spacing.xxs) {
                            Text(showsAllTopics ? "Show less" : "Show all (\(topics.count))")
                            Image(systemName: showsAllTopics ? "chevron.up" : "chevron.down")
                                .font(Typography.micro.weight(.bold))
                        }
                        .font(Typography.secondary.weight(.semibold))
                        .foregroundStyle(Color.link)
                        .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }

    private static let collapsedTopicLimit = 3

    private func topicRow(_ topic: Topic, mark: Color) -> some View {
        HStack(spacing: Spacing.s) {
            IconBadge(systemImage: topic.systemImage, tone: .neutral, size: Spacing.iconButton)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: topic.name)
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let total = topic.total, total > 0 {
                    ProgressBar(fraction: CGFloat(topic.learned ?? 0) / CGFloat(total),
                                color: topic.isFinished ? Color.success : mark, height: 6)
                }
            }
            if let total = topic.total {
                let learned = topic.learned ?? 0
                Text(verbatim: "\(learned)/\(total)")
                    .font(Typography.micro.monospacedDigit())
                    .foregroundStyle(Color.mutedInk)
                    .frame(minWidth: Spacing.xl + Spacing.m, alignment: .trailing)
                    .accessibilityLabel(Text("\(learned) of \(total) words learned"))
            }
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.m)
        .accessibilityElement(children: .combine)
    }

    // MARK: Lesson info

    /// "Finished Travel. New words now come from other topics." until the next Daily is planned (the server clears it).
    private var completionNotice: String? {
        guard let scope = learner.home?.scope,
              let names = scope.justCompletedTopicIds?.compactMap({ TopicCatalog.topic(id: $0)?.name }), !names.isEmpty
        else { return nil }
        let list = names.formatted(.list(type: .and).locale(AppLanguage.active.locale))
        if let next = scope.sequence?.currentTopicId.flatMap({ TopicCatalog.topic(id: $0)?.name }) {
            return String(localized: "Finished \(list). Now on to \(next).", bundle: .appLanguage)
        }
        return String(localized: "Finished \(list). New words now come from other topics.", bundle: .appLanguage)
    }

    private var topicNames: String {
        // A level collection is learned whole: naming its dozen topics would say nothing.
        if let collection = plan.current.collection, collection.isByLevel { return collection.name }
        return TopicCatalog.topics(ids: plan.current.topicIDs).map(\.name)
            .formatted(.list(type: .and).locale(AppLanguage.active.locale))
    }

    /// The card shows only this session's counts; why it looks this way (scope, lowered goal, backlog) sits behind ⓘ.
    @ViewBuilder
    private func lessonInfoButton(_ status: DailyLessonStatus) -> some View {
        let lines = noteLines(status)
        if !lines.isEmpty {
            Button {
                isShowingLessonInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.mutedInk)
                    .frame(minWidth: Spacing.minTouchTarget, minHeight: Spacing.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text("About today’s session"))
            .popover(isPresented: $isShowingLessonInfo) {
                lessonInfo(lines, status: status)
                    .presentationCompactAdaptation(.popover)
            }
        }
    }

    private func lessonInfo(_ lines: [Text], status: DailyLessonStatus) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                line
                    .font(Typography.secondary)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if case .low = status.scope, !plan.current.hasAllTopics {
                Button {
                    isShowingLessonInfo = false
                    onChooseTopics()
                } label: {
                    Text("Add topics")
                        .font(Typography.micro.weight(.heavy))
                        .foregroundStyle(Color.selectedInk)
                        .frame(minHeight: Spacing.minTouchTarget)
                }
            }
        }
        .padding(Spacing.m)
        .frame(width: 280, alignment: .leading)
    }

    private func noteLines(_ status: DailyLessonStatus) -> [Text] {
        var lines: [Text] = []
        switch status.scope {
        case .exhaustedNoCustom:
            lines.append(plan.current.hasAllTopics
                ? Text("You’ve learned every new word in \(topicNames). You can still review and practise them. Choose another collection to learn new words.")
                : Text("You’ve learned every new word in \(topicNames). You can still review and practise them. Choose another topic or collection to learn new words."))
        case .exhaustedWithCustom(let custom):
            lines.append(Text("No new words left in your topics. \(custom) words you added are still to learn."))
        case .low(let remaining, let sessions):
            lines.append(Text("\(remaining) new words left, about \(sessions) sessions"))
        case .ok:
            break
        }
        switch status.reason {
        case .userOverride(let until):
            if let until {
                lines.append(Text("\(status.newWords) new words today (lowered until \(until.formatted(.dateTime.weekday(.wide).locale(AppLanguage.active.locale))))"))
            } else {
                lines.append(Text("\(status.newWords) new words today (lowered until fewer words are waiting)"))
            }
        case .autoBalanced:
            lines.append(Text("\(status.newWords) new words today, balanced with your reviews"))
        case .scopeLimited:
            if case .ok = status.scope { lines.append(Text("Only \(status.newWords) new words left today in \(topicNames)")) }
        case .freeLimit(let remaining, let max):
            lines.append(Text("\(remaining) of your \(max) free new words left"))
        case .none:
            break
        }
        if status.backlog > status.sessionReviews {
            lines.append(Text("\(status.backlog) words waiting for review"))
        }
        return lines
    }

    @ViewBuilder
    private func actions(_ status: DailyLessonStatus, due: Int) -> some View {
        if learner.isLoadingHome {
            PrimaryButton(title: "Start", isEnabled: false, kind: .practice) {}
        } else if case .exhaustedNoCustom = status.scope {
            VStack(spacing: Spacing.s) {
                if due > 0 {
                    PrimaryButton(title: "Review \(status.sessionReviews) words", shimmers: true, kind: .practice) { startReviewOnly() }
                } else {
                    PrimaryButton(title: "Practise", shimmers: true, kind: .practice, action: onOpenRandomPractice)
                }
                // Every topic of the collection is already chosen: only another collection brings new words.
                SecondaryButton(title: plan.current.hasAllTopics ? "Choose another collection" : "Choose more topics", action: onChooseTopics)
            }
        } else if let max = status.freeWordsUsedUp {
            VStack(spacing: Spacing.s) {
                // Daily, not review-only: it still brings new meanings of known words, which the free limit never holds back.
                if due > 0 || status.estimatedMinutes != nil {
                    PrimaryButton(title: hasStudiedToday ? "Keep learning" : "Start", shimmers: true, kind: .practice) { start(.daily) }
                } else {
                    PrimaryButton(title: "Practise", shimmers: true, kind: .practice, action: onOpenRandomPractice)
                }
                PrimaryButton(title: "Get Premium", systemImage: "crown.fill", kind: .premium) { paywallReason = .words(max: max) }
            }
        } else {
            PrimaryButton(title: hasStudiedToday ? "Keep learning" : due > 0 ? "Start" : "Start Flow", shimmers: true, kind: .practice) { start(.daily) }
        }
    }

    private func startReviewOnly() {
        Task { await practice.startReviewOnly() }
    }

    private func start(_ mode: SessionMode, challengeID: String? = nil) {
        Task { await practice.start(mode, challengeID: challengeID) }
    }
}

// MARK: - Daily lesson status

/// What the Daily Lesson card says, from `GET /me/learn-home`. Without the newer blocks it shows the goal as before.
struct DailyLessonStatus: Equatable {
    enum Scope: Equatable {
        case ok
        /// Less than one week of new words left.
        case low(remaining: Int, sessions: Int)
        case exhaustedWithCustom(Int)
        case exhaustedNoCustom
    }

    enum Reason: Equatable {
        case userOverride(until: Date?)
        case autoBalanced
        /// Fewer new words than chosen because that's all the scope holds.
        case scopeLimited
        /// The free plan allows only `remaining` more new words (of `max`).
        case freeLimit(remaining: Int, max: Int)
    }

    /// The new-word budget the reason lines explain; the card's own count is `sessionNewWords`.
    let newWords: Int
    /// New words the next Daily teaches: auto mode adds expansion slots no known word fills.
    let sessionNewWords: Int
    /// New meanings of known words the next Daily teaches.
    let sessionExpansions: Int
    let backlog: Int
    /// Reviews the next daily session holds: the backlog up to the planner's cap.
    let sessionReviews: Int
    let scope: Scope
    let reason: Reason?
    /// The next Daily's estimated length (`sessionSize.estimatedMinutes`), in both modes: the chosen length can
    /// overstate a session that runs out of content. Nil when 0 or from an older backend.
    let estimatedMinutes: Int?

    init(home: LearnHome?, goal: Int) {
        let minutes = home?.sessionSize?.estimatedMinutes ?? 0
        estimatedMinutes = minutes > 0 ? minutes : nil
        let load = home?.reviewLoad
        newWords = load?.effectiveNewPerSession ?? goal
        let content = home?.sessionSize?.content
        sessionNewWords = content?.newWords ?? newWords
        sessionExpansions = content?.expansions ?? 0
        backlog = load?.backlog ?? home?.dueCount ?? 0
        let due = home?.dueCount ?? backlog
        sessionReviews = load.map { min(due, $0.dueCap) } ?? due
        switch home?.scope {
        case let scope? where scope.status == .exhausted:
            self.scope = scope.pendingCustomMeanings > 0 ? .exhaustedWithCustom(scope.pendingCustomMeanings) : .exhaustedNoCustom
        case let scope? where scope.status == .low:
            self.scope = .low(remaining: scope.remainingNewMeanings, sessions: scope.sessionsLeftEstimate ?? 1)
        default:
            self.scope = .ok
        }
        switch load?.newWordReason {
        case .userOverride?: reason = .userOverride(until: load?.override?.mode == .untilDate ? load?.override?.until : nil)
        case .autoBalanced?: reason = .autoBalanced
        case .scopeLimited?: reason = .scopeLimited
        case .freeLimit?:
            let allowance = home?.freeAllowance
            reason = .freeLimit(remaining: allowance?.remaining ?? newWords, max: allowance?.max ?? 0)
        default: reason = nil
        }
    }

    /// The free plan's limit when its new words are all used: the card offers reviews and Premium instead.
    var freeWordsUsedUp: Int? {
        guard case .freeLimit(_, let max) = reason, newWords == 0 else { return nil }
        return max
    }
}

// MARK: - Mascot

/// Syllie at the top of Home (the `HomeSyllie` artboard), on a loop: a short idle, one random play scene (a letter
/// to bounce or a paper plane to chase), a nap (snoring) for `sleepBeat`, waking up, and round again.
/// A tap wakes him early. With reduced motion he skips the play, just dozes off and stays asleep until tapped.
/// Decorative except for that tap.
private struct LessonMascot: View {
    /// How long Syllie idles before he plays.
    private static let idleBeat: Duration = .seconds(2)
    /// How long Syllie naps before he wakes up on his own.
    private static let sleepBeat: Duration = .seconds(6)

    /// The 520×560 artboard at a size where his body is about 104 pt wide (w-[104px]): the body spans ~81% of the width.
    static let size = CGSize(width: 128, height: 138)
    /// Empty room above his body (for the letter and the plane), below it, and the height of his body's centre.
    static let topMargin: CGFloat = 52
    static let bottomMargin: CGFloat = 13
    static let bodyCenterY: CGFloat = 87

    @Environment(\.motion) private var motion
    @State private var scene = HomeSyllieScene.idle

    var body: some View {
        // Accessibility comes from HomeSyllieView: hidden while awake, a "wake him up" button while asleep.
        HomeSyllieView(scene: scene) { scene = .idle }
            .frame(width: Self.size.width, height: Self.size.height)
        .task(id: scene) {
            switch scene {
            case .idle:
                guard await pause(Self.idleBeat) else { return }
                scene = motion.reduceMotion ? .sleepy : (HomeSyllieScene.plays.randomElement() ?? .playLetters)
            case .playLetters, .planeChase:
                guard let duration = scene.duration, await pause(duration) else { return }
                scene = .sleepy
            case .sleepy:
                guard !motion.reduceMotion, await pause(Self.sleepBeat) else { return }
                scene = .wakeUp
            case .wakeUp:
                guard let duration = scene.duration, await pause(duration) else { return }
                scene = .idle
            }
        }
    }

    /// Sleeps for `duration`; false if the task was cancelled (the scene changed or the view went away).
    private func pause(_ duration: Duration) async -> Bool {
        do {
            try await Task.sleep(for: duration)
            return true
        } catch {
            return false
        }
    }
}
