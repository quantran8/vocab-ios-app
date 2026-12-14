import SwiftUI

struct ProfileView: View {
    let onEditLevel: () -> Void
    let onEditFocus: () -> Void
    let onEditRoutine: () -> Void
    let onOpenSettings: () -> Void
    var onOpenYearAlbum: () -> Void = {}
    @Environment(LearningPlanStore.self) private var plan
    @Environment(LearnerStore.self) private var learner
    @Environment(RankingStore.self) private var ranking
    @Environment(DailyChallengeStore.self) private var puzzle
    @Environment(YearReviewStore.self) private var yearReview
    @State private var albumYear: YearAlbumSelection?
    @State private var isShowingPuzzleCollection = false
    @State private var saveError: String?
    @State private var isEditingPublicProfile = false
    @State private var paywallReason: PaywallReason?
    @State private var isShowingPlan = false

    var body: some View {
        let preferences = plan.current

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    ScreenTitle("Profile")
                    Spacer(minLength: Spacing.s)
                    Button(action: onOpenSettings) {
                        SystemBarButtonLabel(systemImage: "gearshape")
                    }
                    .buttonStyle(PressScaleButtonStyle())
                    .accessibilityLabel(Text("Settings"))
                }

                identity
                    .padding(.top, Spacing.l)

                planCard
                    .padding(.top, Spacing.m)

                if let card = tierCard {
                    ProfileTierCard(summary: card.summary, next: card.next)
                        .padding(.top, Spacing.m)
                }

                // What the learner has won sits by the Tier; shown once a piece is placed, only to look at.
                if let board = puzzle.board, board.hasPlacedAny {
                    PuzzleShelf(board: board) { isShowingPuzzleCollection = true }
                        .padding(.top, Spacing.xl)
                }

                // Every year's stamp set, kept after the season (11.A1); only once a year has one.
                if !yearReview.years.isEmpty {
                    YearAlbumShelf(onSeeAll: onOpenYearAlbum) { albumYear = YearAlbumSelection(year: $0) }
                        .padding(.top, Spacing.xl)
                }

                // Only a collection divided by level has a level; topic collections don't use one.
                if preferences.isByLevel {
                    levelSection
                        .padding(.top, Spacing.xl)
                }

                focusSection(preferences)
                    .padding(.top, Spacing.xl)

                routineSection(preferences)
                    .padding(.top, Spacing.xl)

                reviewSection(preferences)
                    .padding(.top, Spacing.xl)

                if let saveError {
                    Text(verbatim: saveError)
                        .font(Typography.micro)
                        .foregroundStyle(Color.errorInk)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.s)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.l)
        }
        // `GET /me` reloads after every session; the next Tier comes from `GET /me/tier`, so it reloads with it.
        .task(id: learner.profile?.tierSummary) {
            guard learner.profile?.tierSummary != nil else { return }
            await ranking.refreshTier()
        }
        .sheet(isPresented: $isEditingPublicProfile) {
            EditPublicProfileSheet()
        }
        .sheet(item: $paywallReason) { reason in
            PaywallView(reason: reason)
        }
        .sheet(isPresented: $isShowingPlan) {
            PremiumPlanSheet()
        }
        .task { await puzzle.refresh() }
        .fullScreenCover(item: $albumYear) { selection in
            YearAlbumYearView(year: selection.year) { albumYear = nil }
        }
        .fullScreenCover(isPresented: $isShowingPuzzleCollection) {
            DailyChallengeView(startsAt: .collection) { isShowingPuzzleCollection = false }
        }
    }

    /// Right under the account block, shown once (6.6 / 6.6a): Premium learners get their plan's status card,
    /// everyone else the upgrade card while the server sells Premium. Premium isn't in Settings.
    @ViewBuilder
    private var planCard: some View {
        if learner.isPremium {
            ProfilePremiumCard(plan: learner.profile?.plan) { isShowingPlan = true }
        } else if learner.offersPremium {
            ProfileUpgradeCard(limits: learner.freeLimits) { paywallReason = .general }
        }
    }

    /// LP and the next Tier from one answer. LP never goes down, so whichever answer has more is the newer one.
    /// Until `refreshTier` catches up, the older answer's next Tier is kept only if it is still ahead.
    private var tierCard: (summary: TierSummary, next: NextTier?)? {
        let profileSummary = learner.profile?.tierSummary
        if let detail = ranking.tier, detail.lifetimeLP >= (profileSummary?.lifetimeLP ?? 0) {
            return (detail.summary, detail.nextTier)
        }
        guard let profileSummary else { return nil }
        let next = ranking.tier?.nextTier.flatMap { next in
            next.level > profileSummary.level ? next : nil
        }
        return (profileSummary, next)
    }

    @ViewBuilder
    private var identity: some View {
        if let username = learner.profile?.username {
            HStack(spacing: Spacing.m) {
                // Same action as "Edit", so VoiceOver only needs the link.
                Button { isEditingPublicProfile = true } label: {
                    AvatarView(key: learner.profile?.avatarKey ?? "", size: Self.avatarSize, cornerRadius: Radii.card, name: username)
                }
                .buttonStyle(PressScaleButtonStyle())
                .accessibilityHidden(true)
                nameText(Text(verbatim: username))
                Spacer(minLength: Spacing.s)
                editLink("Edit name and avatar") { isEditingPublicProfile = true }
            }
        } else {
            placeholderIdentity
        }
    }

    /// 64 pt avatar (w-16).
    private static let avatarSize = Spacing.xl * 2

    private var placeholderIdentity: some View {
        let name = String(localized: "Learner", bundle: .appLanguage)
        return HStack(spacing: Spacing.m) {
            AvatarView(key: "", size: Self.avatarSize, cornerRadius: Radii.card, name: name)
            nameText(Text(verbatim: name))
        }
    }

    private func nameText(_ text: Text) -> some View {
        text
            .font(.system(.title3, weight: .heavy))
            .tracking(Typography.tightTracking)
            .foregroundStyle(Color.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
    }

    private var levelSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Your level") { editLink("Edit level", action: onEditLevel) }
            card {
                dataRow("Vocabulary level", value: learner.profile?.proficiencyLevel.map { Text(verbatim: $0.rawValue) } ?? Text("Not set"))
            }
        }
    }

    /// Topics shown before collapsing the rest into "+N more".
    private static let visibleTopicLimit = 3

    private func focusSection(_ preferences: LearningPreferences) -> some View {
        let topics = TopicCatalog.topics(ids: preferences.topicIDs)
        let hidden = max(0, topics.count - Self.visibleTopicLimit)
        return VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Your focus") { editLink("Edit focus", action: onEditFocus) }
            if let collection = preferences.collection {
                HStack(spacing: Spacing.xs) {
                    CollectionMarkDot(color: CollectionMarkColor.color(for: collection), size: Spacing.xs)
                    Text(verbatim: collection.name)
                        .font(Typography.secondary.weight(.semibold))
                        .foregroundStyle(Color.bodyInk)
                }
                .padding(.bottom, Spacing.s)
            }
            FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .leading) {
                ForEach(topics.prefix(Self.visibleTopicLimit)) { topic in
                    HStack(spacing: Spacing.xxs) {
                        Image(systemName: topic.systemImage)
                            .font(Typography.micro.weight(.semibold))
                            .accessibilityHidden(true)
                        Text(verbatim: topic.name)
                            .font(Typography.secondary.weight(.semibold))
                            .lineLimit(1)
                    }
                    .chipSurface(isSelected: false)
                }
                if hidden > 0 {
                    Button(action: onEditFocus) {
                        Text("+\(hidden) more")
                            .font(Typography.secondary.weight(.semibold))
                            .foregroundStyle(Color.ink)
                            .padding(.horizontal, Spacing.m)
                            .frame(minHeight: Spacing.buttonSmallHeight)
                            .background(Color.neutralSurface, in: Capsule())
                    }
                    .buttonStyle(PressScaleButtonStyle())
                    .accessibilityHint(Text("Shows all topics"))
                }
            }
        }
    }

    private func routineSection(_ preferences: LearningPreferences) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Your routine") { editLink("Edit routine", action: onEditRoutine) }
            card {
                dataRow("Each session", value: preferences.sessionMinutes.map { Text("About \($0) min") } ?? Text("\(preferences.wordsPerDay) new words"))
                CardDivider()
                // Auto mode sizes reviews by time, so the number only applies to a fixed goal.
                if !preferences.isAutoSize {
                    dataRow("Reviews / session", value: Text("\(preferences.effectiveReviewsPerSession) words"))
                    CardDivider()
                }
                dataRow("Learning days", value: Text(verbatim: daysSummary(preferences)))
                CardDivider()
                dataRow("Reminder", value: preferences.reminderEnabled
                    ? Text(preferences.reminderDate, format: .dateTime.hour().minute())
                    : Text("Off"))
                CardDivider()
                toggleRow(label: "Speaking practice",
                          info: "Read words aloud in your lessons. Right or wrong, it never changes your progress.",
                          infoLabel: "About speaking practice",
                          isOn: preferences.dailySpeaking) { enabled in
                    try await learner.setDailySpeaking(enabled)
                }
                CardDivider()
                toggleRow(label: "Learn more meanings",
                          info: "Each session adds up to 3 more meanings of words you know well.",
                          infoLabel: "About learning more meanings",
                          isOn: preferences.expandKnownWords) { enabled in
                    try await learner.setExpandKnownWords(enabled)
                }
                // Balancing and a temporary lower goal are fixed-mode only: auto mode balances by time.
                if !preferences.isAutoSize {
                    CardDivider()
                    toggleRow(label: "Balance reviews and new words",
                              info: "Fewer new words while many words wait for review",
                              infoLabel: "About balancing reviews and new words",
                              isOn: learner.home?.reviewLoad?.autoBalance ?? learner.profile?.settings.autoBalanceNewWords ?? false) { enabled in
                        try await learner.setAutoBalance(enabled)
                    }
                }
                if !preferences.isAutoSize, let override = learner.home?.reviewLoad?.override {
                    CardDivider()
                    overrideRow(override)
                }
            }
        }
    }

    /// Collections the learner has learned from. The active one is always reviewed.
    private func reviewSection(_ preferences: LearningPreferences) -> some View {
        let collections = TopicCatalog.collections.filter { ($0.learned ?? 0) > 0 }
        return VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Review")
            if collections.isEmpty {
                Text("Collections you learn from will show up here.")
                    .font(Typography.secondary)
                    .foregroundStyle(Color.mutedInk)
            } else {
                card {
                    ForEach(Array(collections.enumerated()), id: \.element.id) { index, collection in
                        if index > 0 { CardDivider() }
                        reviewRow(collection, isActive: collection.id == preferences.collectionID)
                    }
                }
            }
        }
    }

    private func reviewRow(_ collection: VocabCollection, isActive: Bool) -> some View {
        let isReviewed = isActive || !learner.isReviewPaused(collectionID: collection.id)
        return Toggle(isOn: Binding(
            get: { isReviewed },
            set: { reviewed in save { try await learner.setReviewPaused(!reviewed, collectionID: collection.id) } }
        )) {
            HStack(spacing: Spacing.s) {
                CollectionMarkDot(color: CollectionMarkColor.color(for: collection), size: Spacing.s - 2)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: collection.name)
                        .font(Typography.body.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(isActive
                         ? "\(collection.learned ?? 0) words · Your current collection is always reviewed"
                         : "\(collection.learned ?? 0) words learned")
                        .font(Typography.micro)
                        .foregroundStyle(Color.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .disabled(isActive)
        .accessibilityHint(Text("Review this collection’s words"))
        .modifier(RowPadding())
    }

    /// Label and ⓘ (the explanation is in its popover, not a subtitle), then the system switch, saved at once.
    /// The switch keeps the label for VoiceOver; ⓘ is its own element.
    private func toggleRow(label: LocalizedStringKey, info: LocalizedStringKey, infoLabel: LocalizedStringKey, isOn: Bool,
                           onChange: @escaping (Bool) async throws -> Void) -> some View {
        HStack(spacing: Spacing.xxs) {
            Text(label)
                .font(Typography.body)
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            InfoPopoverButton(text: info, accessibilityLabel: infoLabel)
            Spacer(minLength: Spacing.s)
            Toggle(isOn: Binding(get: { isOn }, set: { value in save { try await onChange(value) } })) {
                Text(label)
            }
            .labelsHidden()
        }
        .modifier(RowPadding())
    }

    private func overrideRow(_ override: NewWordOverride) -> some View {
        HStack(spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Lowered to \(override.value) new words")
                    .font(Typography.body)
                    .foregroundStyle(Color.ink)
                Group {
                    if override.mode == .untilDate, let until = override.until {
                        Text("Until \(until.formatted(.dateTime.weekday(.wide).hour().minute().locale(AppLanguage.active.locale)))")
                    } else {
                        Text("Until 10 or fewer words are waiting")
                    }
                }
                .font(Typography.micro)
                .foregroundStyle(Color.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Spacing.s)
            TextLink(title: "Cancel") {
                save { try await learner.clearNewWordOverride() }
            }
            .accessibilityLabel(Text("Cancel lowered new words"))
        }
        .modifier(RowPadding())
    }

    private func save(_ change: @escaping () async throws -> Void) {
        Task {
            do {
                try await change()
                saveError = nil
            } catch {
                saveError = error.asAPIError.userMessage
            }
        }
    }

    /// "Edit" text link beside a section title; the VoiceOver label names what it edits.
    private func editLink(_ accessibilityName: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        TextLink(title: "Edit", action: action)
            .accessibilityLabel(Text(accessibilityName))
            // Keeps the 44 pt target without pushing the section title away from its card.
            .padding(.vertical, -Spacing.s)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .cardSurface()
    }

    /// A data row: label, then the value in bold. No icon (redesign 4.1).
    private func dataRow(_ label: LocalizedStringKey, value: Text) -> some View {
        CardRow {
            Text(label)
            Spacer(minLength: Spacing.s)
            value
                .fontWeight(.bold)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private func daysSummary(_ preferences: LearningPreferences) -> String {
        if preferences.isEveryDay { return String(localized: "Every day", bundle: .appLanguage) }
        return Weekday.ordered
            .filter { preferences.learningDays.contains($0.id) }
            .map(\.short)
            .formatted(.list(type: .and, width: .narrow).locale(AppLanguage.active.locale))
    }
}

/// A card row's padding: 16 pt sides, 12 pt top and bottom, 56 pt minimum.
private struct RowPadding: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity, minHeight: Spacing.rowMinHeight, alignment: .leading)
    }
}
