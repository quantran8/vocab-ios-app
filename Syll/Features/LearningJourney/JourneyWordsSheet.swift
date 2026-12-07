import SwiftUI

/// Every new word of the period (design/ui-design-mockup/ui-mockup.html, 7.3–7.5), opened from the journey's word card.
/// Filter chips scroll sideways ("All N", then the period's topics, most words first; the topic's symbol in its
/// colour is the only colour on a chip, the selected chip is the shared selection style). The glossary is grouped by
/// time (Week → day, Month → week, All → month): each group a card under its own pinned label, open by default; a
/// tap on the label folds or unfolds that group, never saved. A word row opens the word. Pages of
/// `LearningJourneyStore.wordPage`, the next one asked for near the end; a failed page keeps the loaded rows.
struct JourneyWordsSheet: View {
    let period: JourneyPeriod
    /// The period's new words, for "All N".
    let total: Int
    let topics: [TopicNewWords]
    @Environment(LearningJourneyStore.self) private var journey
    @Environment(\.motion) private var motion
    /// Nil: every topic.
    @State private var topic: String?
    @State private var folded: Set<String> = []
    @State private var openWord: JourneyWord?

    /// Rows from the end at which the next page is asked for.
    private static let prefetchDistance = 5

    private var key: LearningJourneyStore.TopicWordsKey { .init(period: period, topic: topic) }
    private var selectedTopic: TopicNewWords? { topics.first { $0.key == topic } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, Spacing.screenGutter)
                if !topics.isEmpty {
                    chips
                        .padding(.top, Spacing.s)
                }
                list
                    .padding(.horizontal, Spacing.screenGutter)
                    .padding(.top, Spacing.xs)
            }
            .padding(.top, Spacing.m)
            .padding(.bottom, Spacing.l)
        }
        // A session committed since the last open may have added words.
        .task(id: topic) { await journey.loadTopicWords(period, topic: topic, force: true) }
        .onChange(of: topic) { folded = [] }
        .sheet(item: $openWord) { word in
            WordDetailSheet(wordID: word.wordId, lemma: word.lemma, ipa: nil, playAudio: nil)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Radii.sheet)
        .presentationBackground(Color.canvas)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(JourneyCopy.newWordsTitle(period))
                    .font(Typography.screenTitle.weight(.heavy))
                    .tracking(Typography.tightTracking)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                subtitle
                    .font(Typography.secondary.monospacedDigit())
                    .foregroundStyle(Color.mutedInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            SheetCloseButton()
        }
    }

    private var subtitle: Text {
        guard let selectedTopic else { return Text("\(total) words") }
        return Text("\(selectedTopic.count) words") + Text(verbatim: " · ") + JourneyTopicStyle.name(selectedTopic)
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                chip(isSelected: topic == nil, count: total, action: { topic = nil }) {
                    Text("All")
                }
                ForEach(topics) { item in
                    chip(isSelected: topic == item.key, count: item.count, action: { topic = item.key }) {
                        Image(systemName: JourneyTopicStyle.systemImage(item))
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(JourneyTopicStyle.iconColor(item))
                            .accessibilityHidden(true)
                        JourneyTopicStyle.name(item)
                    }
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, 2)
        }
    }

    private func chip<Label: View>(isSelected: Bool, count: Int, action: @escaping () -> Void, @ViewBuilder label: () -> Label) -> some View {
        Button(action: action) {
            HStack(spacing: Spacing.xxs) {
                label()
                    .lineLimit(1)
                Text(count, format: .number.locale(AppLanguage.active.locale))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? Color.selectedInk : Color.mutedInk)
            }
            .font(Typography.secondary.weight(.semibold))
            .chipSurface(isSelected: isSelected)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var list: some View {
        let words = journey.topicWords[key] ?? []
        let expected = journey.topicWordTotals[key] ?? (selectedTopic?.count ?? total)
        let load = journey.topicWordLoads[key]
        let groups = JourneyWordGroup.make(words, kind: period)
        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
            ForEach(Array(groups.enumerated()), id: \.element.id) { index, group in
                // The last group may still grow with the next page: no count until it's complete.
                let complete = index < groups.count - 1 || words.count >= expected
                Section {
                    if !folded.contains(group.id) {
                        VStack(spacing: 0) {
                            ForEach(Array(group.words.enumerated()), id: \.element.id) { row, word in
                                if row > 0 { CardDivider() }
                                wordRow(word)
                                    .onAppear { loadMoreIfNeeded(word, words: words, expected: expected, load: load) }
                            }
                        }
                        .padding(.horizontal, Spacing.m)
                        .cardSurface()
                    }
                } header: {
                    groupHeader(group, count: complete ? group.words.count : nil)
                }
            }
            footer(words: words, expected: expected, load: load)
        }
    }

    private func groupHeader(_ group: JourneyWordGroup, count: Int?) -> some View {
        let isFolded = folded.contains(group.id)
        return Button {
            motion.perform(MotionTokens.panelExpand) {
                if isFolded { folded.remove(group.id) } else { folded.insert(group.id) }
            }
        } label: {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "calendar")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.ink700)
                    .frame(width: 28, height: 28)
                    .background(Color.ink100, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .accessibilityHidden(true)
                Text(verbatim: group.title)
                    .font(Typography.wordClass)
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let count {
                    Text("+\(count) words")
                        .font(Typography.secondary.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Color.mutedInk)
                }
                Image(systemName: isFolded ? "chevron.down" : "chevron.up")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.ink400)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Spacing.minTouchTarget)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.xxs)
            .background(Color.canvas)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(isFolded ? "Collapsed" : "Expanded"))
    }

    private func wordRow(_ word: JourneyWord) -> some View {
        Button { openWord = word } label: {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                Text(verbatim: word.lemma)
                    .font(Typography.body.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 96, alignment: .leading)
                Text(Self.meanings(word))
                    .font(Typography.secondary)
                    .foregroundStyle(Color.ink600)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, Spacing.s)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        // VoiceOver reads every meaning, never the clamped text.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: word.meaningTexts.isEmpty ? word.lemma : "\(word.lemma), \(word.glossary)"))
    }

    @ViewBuilder
    private func footer(words: [JourneyWord], expected: Int, load: LearningJourneyStore.Load?) -> some View {
        switch load {
        case .failed?:
            failedRow(retryMore: !words.isEmpty && words.count < expected)
                .padding(.top, Spacing.s)
        case .loaded? where words.isEmpty:
            Text(JourneyCopy.noNewWords(period))
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .padding(.vertical, Spacing.s)
        case .loading?, .idle?, nil:
            if words.isEmpty || words.count < expected {
                JourneyWordRowsSkeleton(count: words.isEmpty ? 8 : 2, showsHeader: words.isEmpty)
                    .padding(.top, words.isEmpty ? 0 : Spacing.s)
            }
        default:
            EmptyView()
        }
    }

    private func loadMoreIfNeeded(_ word: JourneyWord, words: [JourneyWord], expected: Int, load: LearningJourneyStore.Load?) {
        guard let index = words.firstIndex(of: word), index >= words.count - Self.prefetchDistance,
              words.count < expected, load != .loading else { return }
        if case .failed = load { return }
        Task { await journey.loadTopicWords(period, topic: topic, more: true) }
    }

    /// The meanings as one run of text, joined by an Ink 300 " · ".
    private static func meanings(_ word: JourneyWord) -> AttributedString {
        var text = AttributedString()
        for (index, meaning) in word.meaningTexts.enumerated() {
            if index > 0 {
                var separator = AttributedString(JourneyWord.meaningSeparator)
                separator.foregroundColor = Color.ink300
                separator.font = Typography.secondary.weight(.bold)
                text += separator
            }
            text += AttributedString(meaning)
        }
        return text
    }

    private func failedRow(retryMore: Bool) -> some View {
        HStack(spacing: Spacing.xs) {
            Text("Couldn’t load")
                .foregroundStyle(Color.mutedInk)
            Text(verbatim: "·")
                .foregroundStyle(Color.ink300)
                .accessibilityHidden(true)
            TextLink(title: "Try again") {
                Task { await journey.loadTopicWords(period, topic: topic, more: retryMore, force: !retryMore) }
            }
        }
        .font(Typography.secondary)
        .padding(.vertical, Spacing.xxs)
    }
}

/// A group's label and its card of words; the next page only needs the card.
private struct JourneyWordRowsSkeleton: View {
    let count: Int
    let showsHeader: Bool

    private static let widths: [CGFloat] = [72, 96, 64, 88]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsHeader {
                HStack(spacing: Spacing.xs) {
                    SkeletonBlock(width: 28, height: 28, radius: Radii.badge)
                    SkeletonLine(font: Typography.wordClass, width: 144)
                }
                .frame(minHeight: Spacing.minTouchTarget)
                .skeletonSweep()
                .padding(.top, Spacing.s)
                .padding(.bottom, Spacing.xxs)
            }
            VStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { index in
                    if index > 0 { CardDivider() }
                    HStack(spacing: Spacing.s) {
                        SkeletonLine(font: Typography.body, width: Self.widths[index % Self.widths.count])
                            .frame(width: 96, alignment: .leading)
                        SkeletonLine(font: Typography.secondary, width: 176)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, Spacing.s)
                }
            }
            .padding(.horizontal, Spacing.m)
            .skeletonSweep()
            .cardSurface()
        }
        .skeletonAccessibility()
    }
}
