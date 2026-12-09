import SwiftUI

/// Home's "Learning" card for a collection divided by level (docs/scope-and-level-proposal.md 3.2): the collection's
/// bar, the learner's vocabulary level, an optional priority line, then progress per level. Opening a level shows
/// its topics. Everything here is reading: nothing starts or changes the plan.
struct LevelLearningSection: View {
    let collection: VocabCollection
    let level: CEFRLevel?
    let priorityTopics: [Topic]
    let onChange: () -> Void
    @Environment(\.motion) private var motion
    @State private var showsAllLevels = false
    @State private var openLevel: CEFRLevel?
    @State private var topicsSheet: CEFRLevel?

    private static let collapsedLevelLimit = 3
    private static let collapsedTopicLimit = 3

    var body: some View {
        let mark = CollectionMarkColor.color(for: collection)
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Learning") {
                TextLink(title: "Change", action: onChange)
            }

            VStack(spacing: 0) {
                header(mark: mark)
                let levels = shownLevels
                ForEach(levels, id: \.level) { summary in
                    CardDivider()
                    levelRow(summary, mark: mark)
                    if openLevel == summary.level {
                        openTopics(summary, mark: mark)
                    }
                }
                if collection.levels.count > Self.collapsedLevelLimit {
                    CardDivider()
                    Button {
                        motion.perform(MotionTokens.transition) { showsAllLevels.toggle() }
                    } label: {
                        HStack(spacing: Spacing.xxs) {
                            Text(showsAllLevels ? "Show less" : "Show all (\(collection.levels.count))")
                            Image(systemName: showsAllLevels ? "chevron.up" : "chevron.down")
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
        .sheet(item: $topicsSheet) { level in
            LevelTopicsSheet(collection: collection, level: level, priorityIDs: Set(priorityTopics.map(\.id)))
        }
    }

    /// Three levels starting at the learner's own (the last three for C1 and C2); all six once expanded.
    private var shownLevels: [LevelSummary] {
        let all = collection.levels
        guard !showsAllLevels, all.count > Self.collapsedLevelLimit else { return all }
        let start = level.flatMap { mine in all.firstIndex { $0.level == mine } } ?? 0
        let from = min(start, all.count - Self.collapsedLevelLimit)
        return Array(all[from..<(from + Self.collapsedLevelLimit)])
    }

    private func header(mark: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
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
            // Read-only: the level is changed in Change, not here.
            if let level {
                Text("Vocabulary level \(level.rawValue)")
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.bodyInk)
                    .padding(.top, Spacing.xxs)
            }
            if let line = priorityLine {
                Text(verbatim: line)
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
                Text("\(learned) / \(total) words")
                    .font(Typography.secondary.monospacedDigit())
                    .foregroundStyle(Color.mutedInk)
                    .padding(.top, Spacing.xs)
            }
        }
        .accessibilityElement(children: .combine)
        .padding(Spacing.m)
    }

    /// "Prioritising Travel and 1 other topic": only topics that still have words count; none left, no line.
    private var priorityLine: String? {
        let open = priorityTopics.filter { !$0.isFinished }
        guard let first = open.first else { return nil }
        let prefix = String(localized: "Prioritising \(first.name)", bundle: .appLanguage)
        guard open.count > 1 else { return prefix }
        let others = String(localized: "\(open.count - 1) other topics", bundle: .appLanguage)
        return String(localized: "\(prefix) and \(others)", bundle: .appLanguage)
    }

    private func levelRow(_ summary: LevelSummary, mark: Color) -> some View {
        let total = summary.totalWords ?? 0
        let learned = summary.learnedWords ?? 0
        let isOpen = openLevel == summary.level
        return Button {
            motion.perform(MotionTokens.transition) { openLevel = isOpen ? nil : summary.level }
        } label: {
            HStack(spacing: Spacing.s) {
                Text(verbatim: summary.level.rawValue)
                    .font(Typography.secondary.weight(.heavy))
                    .foregroundStyle(summary.level == level ? Color.selectedInk : Color.ink700)
                    .frame(width: 44, height: 36)
                    .background(
                        summary.level == level ? Color.selectedSurface : Color.neutralSurface,
                        in: RoundedRectangle(cornerRadius: Radii.badge, style: .continuous)
                    )
                if total > 0 {
                    ProgressBar(fraction: CGFloat(learned) / CGFloat(total), color: learned >= total ? Color.success : mark, height: 6)
                    Text(verbatim: "\(learned)/\(total)")
                        .font(Typography.micro.monospacedDigit())
                        .foregroundStyle(Color.mutedInk)
                        .frame(minWidth: Spacing.xl + Spacing.m, alignment: .trailing)
                } else {
                    Spacer(minLength: 0)
                }
                Image(systemName: "chevron.down")
                    .font(Typography.micro.weight(.bold))
                    .foregroundStyle(Color.ink400)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(minHeight: Spacing.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOpen ? [.isButton, .isSelected] : .isButton)
        .accessibilityLabel(Text("\(summary.level.rawValue), \(learned) of \(total) words learned"))
    }

    /// Three topics of the level: priority first, then the ones with most words.
    @ViewBuilder
    private func openTopics(_ summary: LevelSummary, mark: Color) -> some View {
        let ordered = LevelTopicOrder.sorted(summary.topics, priority: Set(priorityTopics.map(\.id)))
        if ordered.isEmpty {
            Text("No topic details yet")
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.m)
                .padding(.bottom, Spacing.s)
        } else {
            ForEach(ordered.prefix(Self.collapsedTopicLimit), id: \.topicID) { item in
                LevelTopicRow(item: item, mark: mark)
            }
            if ordered.count > Self.collapsedTopicLimit {
                Button { topicsSheet = summary.level } label: {
                    HStack(spacing: Spacing.xxs) {
                        Text("See all \(ordered.count) topics of \(summary.level.rawValue)")
                        Image(systemName: "chevron.right").font(Typography.micro.weight(.bold))
                    }
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.link)
                    .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

enum LevelTopicOrder {
    /// Priority topics first, then by words; the name breaks ties so the order is stable.
    static func sorted(_ items: [LevelTopicProgress], priority: Set<String>) -> [LevelTopicProgress] {
        items.sorted {
            let a = priority.contains($0.topicID), b = priority.contains($1.topicID)
            if a != b { return a }
            if $0.totalWords != $1.totalWords { return $0.totalWords > $1.totalWords }
            return $0.topicID < $1.topicID
        }
    }
}

private struct LevelTopicRow: View {
    let item: LevelTopicProgress
    let mark: Color

    var body: some View {
        let topic = TopicCatalog.topic(id: item.topicID)
        HStack(spacing: Spacing.s) {
            IconBadge(systemImage: topic?.systemImage ?? "tag", tone: .neutral, size: Spacing.iconButton)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: topic?.name ?? item.topicID)
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if item.totalWords > 0 {
                    ProgressBar(fraction: CGFloat(item.learnedWords) / CGFloat(item.totalWords),
                                color: item.learnedWords >= item.totalWords ? Color.success : mark, height: 6)
                }
            }
            Text(verbatim: "\(item.learnedWords)/\(item.totalWords)")
                .font(Typography.micro.monospacedDigit())
                .foregroundStyle(Color.mutedInk)
                .frame(minWidth: Spacing.xl + Spacing.m, alignment: .trailing)
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(topic?.name ?? item.topicID), \(item.learnedWords) of \(item.totalWords) words learned"))
    }
}

/// Every topic with words at one level. Reading only: nothing is chosen here.
private struct LevelTopicsSheet: View {
    let collection: VocabCollection
    let level: CEFRLevel
    let priorityIDs: Set<String>

    var body: some View {
        let items = LevelTopicOrder.sorted(collection.levelSummary(level)?.topics ?? [], priority: priorityIDs)
        let mark = CollectionMarkColor.color(for: collection)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    SheetCloseButton()
                }
                SheetTitle("Topics in \(level.rawValue)")
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, Spacing.l)
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.topicID) { index, item in
                        if index > 0 { CardDivider() }
                        LevelTopicRow(item: item, mark: mark)
                    }
                }
                .cardSurface()
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.l)
        }
    }
}
