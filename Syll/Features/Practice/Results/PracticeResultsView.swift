import SwiftUI

/// The end of a session (design/ui-design-mockup/ui-mockup.html, 1.12 / 1.12a / 1.12b): `SessionCelebrationView` with the
/// result tiles that have something to show under Syllie, and a card for each milestone the celebration left out (it plays
/// only the rarest). LP is only the pill; there is no LP card. Takes plain data so the Practice Lab can show it from fixtures.
/// After a Daily in auto mode the actions also rate the session (1.12c–1.12g).
struct PracticeResultsView: View {
    let result: PracticeResult
    var effort: SessionEffort?
    var scopeEvents: ScopeEvents?
    var wordMilestone: WordMilestone?
    /// The collection this session finished, for the title; nil otherwise.
    var finishedScopeName: String?
    var onChooseTopics: (() -> Void)?
    /// Only for the fallback grid of a session saved before the result groups existed.
    var firstTryCount = 0
    /// Random, Weak and Speaking: plan the same practice again.
    var onPracticeAgain: (() -> Void)?
    /// Settings' "End of session" demo picks what Syllie does and says; a session leaves both nil.
    var fixedVariant: CelebrationVariant?
    var sampleCelebration: SessionCelebration?
    var loadFeedback: SessionLoadFeedback?
    /// Sends a rating; returns the answer the server kept.
    var onRateSession: ((SessionLoad) async throws -> SessionLoad)?
    let onDone: () -> Void

    @Environment(\.motion) private var motion
    @Environment(\.showToast) private var showToast
    @State private var sheetSection: ResultSection?
    @State private var isRatingSheetShown = false
    /// Tapped on the chips and still on its way: shown at once, taken back if it fails.
    @State private var sendingLoad: SessionLoad?

    /// Only a finished collection changes the actions; a finished topic is not called out.
    private var finishedCollection: Bool { scopeEvents?.collectionCompleted == true }

    private var celebration: SessionCelebration {
        if let sampleCelebration { return sampleCelebration }
        return SessionCelebration(result: result, effort: effort, scopeEvents: scopeEvents,
                                  wordMilestone: wordMilestone, finishedScopeName: finishedScopeName)
    }

    var body: some View {
        SessionCelebrationView(
            celebration: celebration,
            fixedVariant: fixedVariant
        ) { revealed in
            details(revealed: revealed || motion.reduceMotion)
        } actions: {
            if finishedCollection, let onChooseTopics {
                PrimaryButton(title: "Choose another collection", action: onChooseTopics)
                SecondaryButton(title: "Later", kind: .outline, action: onDone)
            } else {
                if let feedback = ratableFeedback, feedback.asks {
                    askedRating(feedback)
                }
                PrimaryButton(title: "Done", action: onDone)
                if let onPracticeAgain {
                    SecondaryButton(title: "Practice again", action: onPracticeAgain)
                }
                if let feedback = ratableFeedback, !feedback.asks, feedback.answer == nil {
                    SecondaryButton(title: "Rate this session", kind: .plain) { isRatingSheetShown = true }
                }
            }
        }
        .transition(.opacity)
        .sheet(item: $sheetSection) { section in
            SessionResultDetailSheet(result: result, focus: section)
        }
        .sheet(isPresented: $isRatingSheetShown) {
            if let feedback = ratableFeedback {
                SessionLoadSheet(feedback: feedback, onPick: rateFromSheet)
            }
        }
    }

    private var ratableFeedback: SessionLoadFeedback? { onRateSession == nil ? nil : loadFeedback }

    /// The app asks (1.12f): the chips, then one line in their place saying what changes (1.12g).
    @ViewBuilder private func askedRating(_ feedback: SessionLoadFeedback) -> some View {
        if let answer = feedback.answer ?? sendingLoad {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "checkmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.green600)
                    .accessibilityHidden(true)
                Text(feedback.outcome(of: answer))
                    .font(Typography.secondary)
                    .foregroundStyle(Color.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget)
            .accessibilityElement(children: .combine)
        } else {
            HStack(spacing: Spacing.xs) {
                Text("This session:")
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.mutedInk)
                    .fixedSize()
                ForEach(SessionLoad.allCases, id: \.self) { load in
                    Button { rateInline(load) } label: {
                        Text(load.title)
                            .font(Typography.secondary.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget)
                            .chipSurface(isSelected: false)
                    }
                    .buttonStyle(PressScaleButtonStyle())
                }
            }
        }
    }

    private func rateInline(_ load: SessionLoad) {
        guard let onRateSession, sendingLoad == nil else { return }
        sendingLoad = load
        Task {
            do {
                _ = try await onRateSession(load)
            } catch {
                sendingLoad = nil
                showToast(.error(String(localized: "Couldn't send. Try again later.", bundle: .appLanguage)))
            }
        }
    }

    private func rateFromSheet(_ load: SessionLoad) async {
        guard let onRateSession, let feedback = ratableFeedback else { return }
        do {
            let kept = try await onRateSession(load)
            isRatingSheetShown = false
            showToast(.success(feedback.outcome(of: kept)))
        } catch {
            isRatingSheetShown = false
            showToast(.error(String(localized: "Couldn't send. Try again later.", bundle: .appLanguage)))
        }
    }

    @ViewBuilder private func details(revealed: Bool) -> some View {
        VStack(spacing: 0) {
            if let tiles = result.tiles {
                if !tiles.isEmpty {
                    resultsHeader(opening: tiles[0].section, revealed: revealed)
                    tileRow(tiles, revealed: revealed)
                }
            } else {
                LegacyResultGrid(summary: result.summary, firstTryCount: firstTryCount, hasAppeared: revealed)
            }
            otherMilestones
                .appear(revealed, delay: Self.statsDelay + MotionTokens.celebrationStagger * 3)
        }
        // The tiles' header row already gives them room.
        .padding(.top, result.tiles?.isEmpty == false ? Spacing.s : Spacing.l)
    }

    /// What else this session reached, besides the milestone Syllie celebrates.
    private var otherMilestones: some View {
        let celebrated = celebration.milestone?.variant
        return VStack(spacing: 0) {
            if celebrated != .unlock, let tierUp = effort?.celebratedTierUp, let key = tierUp.key {
                TierUnlockedCard(level: tierUp.level, key: key)
                    .padding(.top, Spacing.s)
            }
            if let celebrated, celebrated != .count, let wordMilestone {
                WordMilestoneCard(words: wordMilestone.words)
                    .padding(.top, Spacing.s)
            }
        }
    }

    /// The tiles' header; its "Details" opens the sheet at the top (the first tile's block).
    private func resultsHeader(opening section: ResultSection, revealed: Bool) -> some View {
        HStack {
            Eyebrow(text: "Results")
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Spacing.s)
            Button { sheetSection = section } label: {
                HStack(spacing: Spacing.xxs) {
                    Text("Details")
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .accessibilityHidden(true)
                }
                .font(Typography.secondary.weight(.semibold))
                .foregroundStyle(Color.link)
                .frame(minHeight: Spacing.minTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityLabel(Text("Session details"))
        }
        .appear(revealed, delay: Self.statsDelay)
    }

    /// Tiles of equal height and width; a part with nothing to report has no tile.
    private func tileRow(_ tiles: [ResultTile], revealed: Bool) -> some View {
        HStack(alignment: .top, spacing: Spacing.xs) {
            ForEach(Array(tiles.enumerated()), id: \.element.id) { index, tile in
                ResultTileView(tile: tile, revealed: revealed, onTap: { sheetSection = tile.section })
                    .appear(revealed, delay: Self.statsDelay + Double(index) * MotionTokens.celebrationStagger)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The tiles come in after the title and the LP pill.
    private static var statsDelay: Double { SessionCelebrationView<EmptyView, EmptyView>.stagger * 2 }
}

/// Shown under the tiles only when this session unlocked a Tier: its badge, its name and its story. Never a rank change.
private struct TierUnlockedCard: View {
    let level: Int
    let key: TierKey

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            IllustrationImage(art: .tierBadge(level: level, key: key))
                .frame(width: Self.badgeSize, height: Self.badgeSize)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("You unlocked \(key.localizedName)")
                    .font(Typography.emphasis)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(key.story)
                    .font(Typography.secondary)
                    .foregroundStyle(Color.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.m)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    /// The Profile Tier card's size (DESIGN_SYSTEM 4.7).
    private static let badgeSize: CGFloat = 40
}

/// A word milestone reached in the same session as a rarer one.
private struct WordMilestoneCard: View {
    let words: Int

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: "sparkles")
                .font(Typography.screenTitle)
                .foregroundStyle(Color.reward)
                .frame(width: Self.iconSize, height: Self.iconSize)
                .accessibilityHidden(true)
            Text("\(words) words learned")
                .font(Typography.emphasis)
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.m)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    /// Lines up with the Tier card's badge.
    private static let iconSize: CGFloat = 40
}

private extension View {
    /// Fades and rises into place once Syllie has landed.
    func appear(_ shown: Bool, delay: Double) -> some View {
        modifier(Appear(shown: shown, delay: delay))
    }
}

private struct Appear: ViewModifier {
    let shown: Bool
    let delay: Double
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || motion.reduceMotion ? 0 : MotionTokens.enterOffset)
            .animation(motion.travel(MotionTokens.entrance.delay(delay)), value: shown)
    }
}

/// The count grid for a commit without result groups: a checkpoint challenge, or a session an older backend saved.
private struct LegacyResultGrid: View {
    let summary: CommitSummary
    let firstTryCount: Int
    let hasAppeared: Bool
    @Environment(\.motion) private var motion

    private struct Stat {
        let label: LocalizedStringKey
        let value: Int
    }

    /// Only the stats this session actually moved; zeros would just distract.
    /// A review reports recall instead, with no pass mark: forgotten words simply come back sooner.
    private var stats: [Stat] {
        if let review = summary.checkpoint {
            return [
                Stat(label: "Words reviewed", value: review.reviewedCount),
                Stat(label: "Remembered on your own", value: review.unaidedRecalledCount),
                Stat(label: "Coming back for review", value: review.needsReviewCount),
            ]
            .filter { $0.value > 0 }
        }
        let known = summary.knownMeanings ?? 0
        return [
            Stat(label: "Exercises done", value: summary.practiceTasks ?? 0),
            Stat(label: "Right first time", value: firstTryCount),
            Stat(label: "Meanings reviewed", value: summary.reviewedMeanings ?? 0),
            Stat(label: "New words", value: (summary.newWordGoalSlots ?? 0) - known),
            Stat(label: "Words you already knew", value: known),
        ]
        .filter { $0.value > 0 }
    }

    /// Two per row; a stat left on its own takes the full row.
    var body: some View {
        let stats = stats
        return VStack(spacing: Spacing.s) {
            ForEach(Array(stride(from: 0, to: stats.count, by: 2)), id: \.self) { start in
                HStack(spacing: Spacing.s) {
                    ForEach(start..<min(start + 2, stats.count), id: \.self) { index in
                        stat(stats[index].label, value: stats[index].value, index: index)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func stat(_ label: LocalizedStringKey, value: Int, index: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(value, format: .number)
                .font(Typography.stat.monospacedDigit())
                .foregroundStyle(Color.ink)
            Text(label)
                .font(Typography.micro)
                .foregroundStyle(Color.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .cardSurface()
        .accessibilityElement(children: .combine)
        .opacity(hasAppeared || motion.reduceMotion ? 1 : 0)
        .offset(y: hasAppeared || motion.reduceMotion ? 0 : MotionTokens.enterOffset)
        .animation(
            motion.travel(MotionTokens.entrance.delay(MotionTokens.celebrationStatsDelay + Double(index) * MotionTokens.celebrationStagger)),
            value: hasAppeared
        )
    }
}

extension SessionLoad {
    var title: LocalizedStringKey {
        switch self {
        case .light: "Light (session load)"
        case .right: "Just right"
        case .heavy: "Heavy"
        }
    }
}

/// "Rate this session" (ui-mockup 1.12d): each choice says what it does; one tap sends it and closes the sheet.
private struct SessionLoadSheet: View {
    let feedback: SessionLoadFeedback
    let onPick: (SessionLoad) async -> Void
    @State private var sending: SessionLoad?

    var body: some View {
        FittedSheet {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: Spacing.s) {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        SheetTitle("Rate this session")
                        Text("Did this session feel light or heavy? Your answer sets the length of your next sessions.")
                            .font(Typography.secondary)
                            .foregroundStyle(Color.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    SheetCloseButton()
                }
                VStack(spacing: 0) {
                    ForEach(Array(SessionLoad.allCases.enumerated()), id: \.element) { index, load in
                        if index > 0 { CardDivider() }
                        row(load)
                    }
                }
                .cardSurface()
                .padding(.top, Spacing.l)
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.m)
        }
    }

    private func row(_ load: SessionLoad) -> some View {
        Button {
            guard sending == nil else { return }
            sending = load
            Task {
                await onPick(load)
                sending = nil
            }
        } label: {
            CardRow {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(load.title)
                        .font(Typography.emphasis)
                        .foregroundStyle(Color.ink)
                    Text(feedback.effect(of: load))
                        .font(Typography.secondary)
                        .foregroundStyle(Color.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if sending == load {
                    ProgressView()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(sending != nil && sending != load)
        .accessibilityElement(children: .combine)
    }
}
