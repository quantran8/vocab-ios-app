import SwiftUI

/// The end of a session (design/ui-design-mockup/ui-mockup.html, 1.12 / 1.12a / 1.12b): `SessionCelebrationView` with the
/// result tiles that have something to show under Syllie, and a card for each milestone the celebration left out (it plays
/// only the rarest). LP is only the pill; there is no LP card. Takes plain data so the Practice Lab can show it from fixtures.
struct PracticeResultsView: View {
    let result: PracticeResult
    /// The commit hasn't answered yet: Syllie celebrates, the numbers and actions wait.
    var isSaving = false
    /// The celebration began before the commit answered, so it keeps the title that fits any session.
    var celebratesEarly = false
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
    let onDone: () -> Void

    @Environment(\.motion) private var motion
    @State private var sheetSection: ResultSection?

    /// Only a finished collection changes the actions; a finished topic is not called out.
    private var finishedCollection: Bool { scopeEvents?.collectionCompleted == true }

    private var celebration: SessionCelebration {
        if let sampleCelebration { return sampleCelebration }
        // In a daily chain the review's LP and milestone are already here; they wait for the rest.
        if isSaving { return .early(earnedLP: nil) }
        let celebration = SessionCelebration(result: result, effort: effort, scopeEvents: scopeEvents,
                                             wordMilestone: wordMilestone, finishedScopeName: finishedScopeName)
        return celebratesEarly && celebration.milestone == nil ? .early(earnedLP: celebration.earnedLP) : celebration
    }

    var body: some View {
        SessionCelebrationView(
            celebration: celebration,
            fixedVariant: fixedVariant,
            isReady: !isSaving
        ) { revealed in
            details(revealed: revealed || motion.reduceMotion)
        } actions: {
            if finishedCollection, let onChooseTopics {
                PrimaryButton(title: "Choose another collection", action: onChooseTopics)
                SecondaryButton(title: "Later", kind: .outline, action: onDone)
            } else {
                PrimaryButton(title: "Done", action: onDone)
                if let onPracticeAgain {
                    SecondaryButton(title: "Practice again", action: onPracticeAgain)
                }
            }
        }
        // A milestone that arrives late still gets its scene, from the start.
        .id(celebration.milestone?.variant)
        .transition(.opacity)
        .animation(motion.travel(MotionTokens.entrance), value: isSaving)
        .sheet(item: $sheetSection) { section in
            SessionResultDetailSheet(result: result, focus: section)
        }
    }

    @ViewBuilder private func details(revealed: Bool) -> some View {
        VStack(spacing: 0) {
            if isSaving {
                SkeletonBlock(height: Self.skeletonHeight, radius: Radii.card)
                    .skeletonSweep()
                    .skeletonAccessibility()
                    .appear(revealed, delay: Self.statsDelay)
            } else if let tiles = result.tiles {
                if !tiles.isEmpty {
                    tileRow(tiles, revealed: revealed)
                    detailsLink(opening: tiles[0].section, revealed: revealed)
                        .padding(.top, Spacing.xs)
                }
            } else {
                LegacyResultGrid(summary: result.summary, firstTryCount: firstTryCount, hasAppeared: revealed)
            }
            otherMilestones
                .appear(revealed, delay: Self.statsDelay + MotionTokens.celebrationStagger * 3)
        }
        .padding(.top, Spacing.l)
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

    /// The one way in to the detail sheet shown as a link; it opens at the top (the first tile's block).
    private func detailsLink(opening section: ResultSection, revealed: Bool) -> some View {
        Button { sheetSection = section } label: {
            HStack(spacing: Spacing.xxs) {
                Text("See session details")
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .accessibilityHidden(true)
            }
            .font(Typography.secondary.weight(.semibold))
            .foregroundStyle(Color.link)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .appear(revealed, delay: Self.statsDelay + MotionTokens.celebrationStagger * 3)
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

    /// About the height of a tile row.
    private static let skeletonHeight: CGFloat = 104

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
