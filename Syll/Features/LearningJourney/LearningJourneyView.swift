import SwiftUI

/// Pushed from Home's journey card (design/ui-design-mockup/ui-mockup.html, 7.1): the period control under the title scopes the
/// whole page: the vocabulary (total + one bar of new words per bucket), the period's newest words as tiles (the
/// whole list opens in `JourneyWordsSheet`, 7.3), and three activity highlights. Every block keeps its shape in
/// Week, Month and All; nothing is drawn once per day or per topic (DESIGN_SYSTEM 3.11). History only; it starts
/// nothing (backend FRONTEND_FLOW §17).
struct LearningJourneyView: View {
    @Environment(LearningJourneyStore.self) private var journey
    @State private var period: JourneyPeriod = .month
    @State private var isShowingWords = false
    @State private var openWord: JourneyWord?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenTitle("Learning journey")

                if let data = journey.periods[period], !data.hasHistory {
                    emptyState
                        .padding(.top, Spacing.l)
                } else {
                    SegmentedControl(
                        options: [(value: JourneyPeriod.week, title: "Week"), (value: JourneyPeriod.month, title: "Month"), (value: JourneyPeriod.all, title: "All time")],
                        selection: $period
                    )
                    .padding(.top, Spacing.m)
                    if let from = journey.periods[period]?.historyAvailableFrom {
                        Text("Tracking since \(JourneyDate.long(from))")
                            .font(Typography.micro)
                            .foregroundStyle(Color.mutedInk)
                            .frame(maxWidth: .infinity)
                            .padding(.top, Spacing.xs)
                    }

                    content
                        .padding(.top, Spacing.xl)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.xxs)
            .padding(.bottom, Spacing.l)
        }
        .background(Color.canvas)
        .refreshable {
            await journey.load(period, force: true)
            await journey.loadTopicWords(period, topic: nil, force: true)
        }
        .task(id: period) {
            await journey.load(period)
            // The tiles are the first page of the sheet's list: the newest words come first.
            await journey.loadTopicWords(period, topic: nil, force: true)
        }
        .sheet(isPresented: $isShowingWords) {
            if let data = journey.periods[period] {
                JourneyWordsSheet(period: period, total: data.period.newWords ?? 0, topics: data.period.newWordsByTopic ?? [])
            }
        }
        .sheet(item: $openWord) { word in
            WordDetailSheet(wordID: word.wordId, lemma: word.lemma, ipa: nil, playAudio: nil)
        }
    }

    @ViewBuilder
    private var content: some View {
        let data = journey.periods[period]
        SectionTitle("Your vocabulary")
        vocabularyCard(data)

        if let data {
            let total = data.period.newWords ?? 0
            SectionTitle(JourneyCopy.newWordsTitle(period)) {
                if total > 0 {
                    Text(verbatim: "+\(total.formatted(.number.locale(AppLanguage.active.locale)))")
                        .font(Typography.secondary.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Color.mutedInk)
                }
            }
            .padding(.top, Spacing.xl)
            wordPreview(total: total)

            SectionTitle(JourneyCopy.activityTitle(period))
                .padding(.top, Spacing.xl)
            JourneyActivityCard(period: period, data: data)
        } else if !hasFailed {
            SectionTitle(JourneyCopy.newWordsTitle(period))
                .padding(.top, Spacing.xl)
            JourneyTilesSkeleton()
                .padding(Spacing.m)
                .cardSurface()

            SectionTitle(JourneyCopy.activityTitle(period))
                .padding(.top, Spacing.xl)
            JourneyActivitySkeleton()
        }
    }

    private var hasFailed: Bool {
        if case .failed? = journey.periodLoads[period] { true } else { false }
    }

    // MARK: Vocabulary

    private func vocabularyCard(_ data: LearningJourney?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            switch (data, journey.periodLoads[period]) {
            case (let data?, _):
                vocabulary(data.period)
            case (nil, .failed(let message)?):
                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(verbatim: message)
                        .font(Typography.secondary)
                        .foregroundStyle(Color.errorInk)
                    SecondaryButton(title: "Try again", systemImage: "arrow.clockwise") {
                        Task { await journey.load(period, force: true) }
                    }
                }
            default:
                JourneyVocabularySkeleton()
            }
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    /// The whole vocabulary leads (it never goes down); the period's new words under it, then the bars.
    @ViewBuilder
    private func vocabulary(_ data: LearningJourney.Period) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            if let end = data.wordsAtEnd {
                Text("\(end) words")
                    .font(Typography.display.monospacedDigit())
                    .tracking(Typography.tightTracking)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            let added = data.newWords ?? 0
            // Meanings learned in the period that weren't a word's first: exactly the new meanings of known words.
            let extraMeanings = max(0, (data.newMeanings ?? added) - added)
            let words = added > 0 ? JourneyCopy.newWordsLine(period, count: added) : Text(JourneyCopy.noNewWords(period))
            Group {
                if extraMeanings > 0, added > 0 {
                    words + Text(verbatim: " · ") + Text("+\(extraMeanings) new meanings")
                } else if extraMeanings > 0 {
                    // "No new words this month yet." would read oddly before a count.
                    Text("+\(extraMeanings) new meanings")
                } else {
                    words
                }
            }
            .font(Typography.secondary.monospacedDigit())
            .foregroundStyle(Color.mutedInk)
        }
        .accessibilityElement(children: .combine)

        JourneyBars(bars: JourneyBar.make(data, kind: period))
            .id(period)
    }

    // MARK: New words

    /// The newest words as tiles (word only); "+N" and "See all N words" when there are more, "See meanings" when
    /// every word is already on the card: the sheet is where the meanings are.
    @ViewBuilder
    private func wordPreview(total: Int) -> some View {
        let key = LearningJourneyStore.TopicWordsKey(period: period, topic: nil)
        let words = Array((journey.topicWords[key] ?? []).prefix(LearningJourneyStore.previewWords))
        if total == 0 {
            Text(JourneyCopy.noNewWords(period))
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .padding(Spacing.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardSurface()
        } else {
            let more = max(0, total - words.count)
            VStack(spacing: 0) {
                Group {
                    if words.isEmpty {
                        if case .failed? = journey.topicWordLoads[key] {
                            Text("Couldn’t load")
                                .font(Typography.secondary)
                                .foregroundStyle(Color.mutedInk)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            JourneyTilesSkeleton()
                        }
                    } else {
                        FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .leading) {
                            ForEach(words) { word in
                                Button { openWord = word } label: { WordTileLabel(lemma: word.lemma) }
                                    .buttonStyle(PressScaleButtonStyle())
                            }
                            if more > 0 {
                                Text(verbatim: "+\(more.formatted(.number.locale(AppLanguage.active.locale)))")
                                    .font(Typography.tile.monospacedDigit())
                                    .foregroundStyle(Color.ink600)
                                    .padding(.horizontal, Spacing.s)
                                    .frame(minHeight: 32)
                                    .background(Color.ink100, in: RoundedRectangle(cornerRadius: Radii.tile, style: .continuous))
                                    .padding(.bottom, Spacing.tileDepth)
                                    .accessibilityLabel(Text("\(more) more words"))
                            }
                        }
                    }
                }
                .padding(Spacing.m)
                CardDivider()
                Button { isShowingWords = true } label: {
                    HStack(spacing: Spacing.xxs) {
                        if more > 0 {
                            Text("See all \(total) words")
                        } else {
                            Text("See meanings")
                        }
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.bold))
                            .accessibilityHidden(true)
                    }
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.link)
                    .frame(maxWidth: .infinity, minHeight: Spacing.fieldHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .cardSurface()
        }
    }

    // MARK: Empty

    /// A learner with no history yet (E5): the stamp book, its places still empty. A period that is empty for a learner
    /// who has history keeps every block at zero instead (7.8).
    private var emptyState: some View {
        VStack(spacing: Spacing.s) {
            IllustrationScene(art: .stampBook)
                .padding(.bottom, Spacing.xs)
            Text("Your journey starts with one word")
                .font(Typography.emphasis)
                .foregroundStyle(Color.ink)
            Text("Finish your first session to begin.")
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
        }
        .multilineTextAlignment(.center)
        .padding(.vertical, Spacing.l)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Loading

private struct JourneyVocabularySkeleton: View {
    private static let bars: [CGFloat] = [48, 80, 64, 112, 72]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                SkeletonLine(font: Typography.display, width: 176)
                SkeletonLine(font: Typography.secondary, width: 208)
            }
            HStack(alignment: .bottom, spacing: Spacing.xs) {
                ForEach(Self.bars, id: \.self) { height in
                    VStack(spacing: Spacing.xxs) {
                        SkeletonBlock(width: 28, height: height, radius: Radii.highlight)
                        SkeletonBlock(width: 28, height: Spacing.s, radius: Spacing.xxs)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: JourneyBars.frameHeight, alignment: .bottom)
        }
        .skeletonSweep()
        .skeletonAccessibility()
    }
}

private struct JourneyTilesSkeleton: View {
    private static let widths: [CGFloat] = [88, 112, 72, 96, 120, 80, 104, 64]

    var body: some View {
        FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .leading) {
            ForEach(Self.widths, id: \.self) { width in
                SkeletonBlock(width: width, height: 32 + Spacing.tileDepth, radius: Radii.tile)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .skeletonSweep()
        .skeletonAccessibility()
    }
}

private struct JourneyActivitySkeleton: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { index in
                if index > 0 { CardDivider() }
                HStack(spacing: Spacing.s) {
                    SkeletonBlock(width: 48, height: 44)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        SkeletonLine(font: Typography.wordClass, width: 160)
                        SkeletonLine(font: Typography.secondary, width: 112)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(Spacing.m)
            }
        }
        .skeletonSweep()
        .cardSurface()
        .skeletonAccessibility()
    }
}

/// The period-dependent copy of the page and its sheet.
enum JourneyCopy {
    static func newWordsTitle(_ period: JourneyPeriod) -> LocalizedStringKey {
        switch period {
        case .week: "New words this week"
        case .month: "New words this month"
        case .all: "New words since you started"
        }
    }

    static func activityTitle(_ period: JourneyPeriod) -> LocalizedStringKey {
        switch period {
        case .week: "Activity this week"
        case .month: "Activity this month"
        case .all: "Activity since you started"
        }
    }

    /// "+128 new words this month".
    static func newWordsLine(_ period: JourneyPeriod, count: Int) -> Text {
        switch period {
        case .week: Text("+\(count) new words this week")
        case .month: Text("+\(count) new words this month")
        case .all: Text("+\(count) new words since you started")
        }
    }

    static func noNewWords(_ period: JourneyPeriod) -> LocalizedStringKey {
        switch period {
        case .week: "No new words this week yet."
        case .month: "No new words this month yet."
        case .all: "No new words yet."
        }
    }
}

/// A word tile: the practice word tile's look (2 pt Ink 200 border, 4 pt depth edge), the word only.
struct WordTileLabel: View {
    let lemma: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radii.tile, style: .continuous)
        Text(verbatim: lemma)
            .font(Typography.tile)
            .foregroundStyle(Color.ink)
            .lineLimit(1)
            .padding(.horizontal, Spacing.s)
            .frame(minHeight: 32)
            .background(Color.surface, in: shape)
            .overlay(shape.strokeBorder(Color.ink200, lineWidth: Borders.card))
            // The depth edge, as `WordTile` draws it.
            .background(shape.fill(Color.ink200).offset(y: Spacing.tileDepth))
            .padding(.bottom, Spacing.tileDepth)
    }
}

/// One bar of new words per bucket over a y-axis. Blue 300, the bucket in progress Blue 500; a tap on a column shows
/// its count in the band above the plot (Blue 700 bar), a second tap hides it. A bucket with nothing learned is a
/// 4 pt Ink 200 stub, a day still ahead only its label.
private struct JourneyBars: View {
    @Environment(\.motion) private var motion
    let bars: [JourneyBar]
    @State private var selectedID: String?

    private static let height: CGFloat = 112
    private static let labelHeight: CGFloat = 16
    /// Always reserved, so the callout never covers a bar or moves the page.
    private static let calloutBand: CGFloat = 32
    static let frameHeight: CGFloat = calloutBand + height + Spacing.xxs + labelHeight

    var body: some View {
        let ticks = JourneyScale.ticks(max: bars.compactMap(\.words).max() ?? 0)
        let top = max(ticks.last ?? 0, 1)
        HStack(alignment: .top, spacing: Spacing.xs) {
            axis(ticks, top: top)
            HStack(spacing: 0) {
                ForEach(bars) { bar in
                    column(bar, top: top)
                }
            }
            .background(alignment: .top) { grid(ticks, top: top) }
            .overlay(alignment: .top) { callout }
        }
        .frame(height: Self.frameHeight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("New words per period"))
    }

    /// Distance of a value's line from the top of the frame.
    private func lineY(_ value: Int, top: Int) -> CGFloat {
        Self.calloutBand + Self.height * (1 - CGFloat(value) / CGFloat(top))
    }

    private func axis(_ ticks: [Int], top: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            ForEach(ticks, id: \.self) { tick in
                Text(tick, format: .number.locale(AppLanguage.active.locale))
                    .font(Typography.caption.monospacedDigit())
                    .foregroundStyle(Color.mutedInk)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(height: Self.labelHeight)
                    .offset(y: lineY(tick, top: top) - Self.labelHeight / 2)
            }
        }
        .accessibilityHidden(true)
    }

    private func grid(_ ticks: [Int], top: Int) -> some View {
        ZStack(alignment: .top) {
            ForEach(ticks, id: \.self) { tick in
                Rectangle()
                    .fill(tick == 0 ? Color.ink200 : Color.ink100)
                    .frame(height: 1)
                    .offset(y: lineY(tick, top: top))
            }
        }
        .accessibilityHidden(true)
    }

    private func column(_ bar: JourneyBar, top: Int) -> some View {
        let isSelected = bar.id == selectedID
        return VStack(spacing: Spacing.xxs) {
            VStack(spacing: 0) {
                Rectangle()
                    .fill(isSelected ? Color.ink300 : Color.clear)
                    .frame(width: 1)
                    .frame(maxHeight: .infinity)
                mark(bar, top: top, isSelected: isSelected)
                    .padding(.horizontal, bars.count > 8 ? Spacing.xxs / 2 : Spacing.xxs)
            }
            .frame(height: Self.calloutBand + Self.height)
            // A zero-width base lets a long label spill over its neighbours without widening the column.
            Color.clear
                .frame(height: Self.labelHeight)
                .overlay {
                    Text(verbatim: bar.label)
                        .font(Typography.caption)
                        .foregroundStyle(Color.mutedInk)
                        .lineLimit(1)
                        .fixedSize()
                }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            motion.perform(MotionTokens.press) {
                selectedID = isSelected || bar.words == nil ? nil : bar.id
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: bar.title))
        .accessibilityValue(Text("+\(bar.words ?? 0) words"))
        .accessibilityHidden(bar.words == nil)
    }

    @ViewBuilder
    private func mark(_ bar: JourneyBar, top: Int, isSelected: Bool) -> some View {
        switch bar.words {
        case nil:
            Color.clear.frame(height: 0)
        case 0?:
            Capsule().fill(isSelected ? Color.ink400 : Color.ink200).frame(maxWidth: 28).frame(height: 4)
        case let words?:
            UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 2, bottomTrailingRadius: 2, topTrailingRadius: 6, style: .continuous)
                .fill(isSelected ? Color.blue700 : bar.isCurrent ? Color.blue500 : Color.blue300)
                .frame(maxWidth: 28)
                .frame(height: max(6, Self.height * CGFloat(words) / CGFloat(top)))
        }
    }

    @ViewBuilder
    private var callout: some View {
        if let index = bars.firstIndex(where: { $0.id == selectedID }), let words = bars[index].words {
            CalloutLayout(center: (CGFloat(index) + 0.5) / CGFloat(bars.count)) {
                (Text("+\(words) words").fontWeight(.bold) + Text(verbatim: " · \(bars[index].title)"))
                    .font(Typography.caption.monospacedDigit())
                    .foregroundStyle(Color.surface)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, Spacing.xs)
                    .frame(height: 24)
                    .background(Color.ink800, in: RoundedRectangle(cornerRadius: Radii.badge, style: .continuous))
            }
            .frame(height: 24)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .transition(.opacity)
        }
    }
}

/// Centres its child on a share of the width, kept inside both edges.
private struct CalloutLayout: Layout {
    let center: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            let width = min(subview.sizeThatFits(ProposedViewSize(bounds.size)).width, bounds.width)
            let x = min(max(0, bounds.width * center - width / 2), bounds.width - width)
            subview.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }
}

/// Three highlights, each a small piece of art and one sentence; a row with nothing to say is left out, and with
/// nothing at all one quiet line stands in. Numbers sit in the sentence, so 4–5 digits never overflow a tile.
private struct JourneyActivityCard: View {
    let period: JourneyPeriod
    let data: LearningJourney

    var body: some View {
        let items = rows
        if items.isEmpty {
            Text(emptyLine)
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .padding(Spacing.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardSurface()
        } else {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, row in
                    if index > 0 { CardDivider() }
                    HStack(spacing: Spacing.s) {
                        row.art
                            .frame(width: 48, height: 44)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            row.title
                                .font(Typography.wordClass.monospacedDigit())
                                .foregroundStyle(Color.ink)
                            if let detail = row.detail {
                                detail
                                    .font(Typography.secondary.monospacedDigit())
                                    .foregroundStyle(Color.mutedInk)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, Spacing.m)
                    .padding(.vertical, Spacing.m)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }

    private struct Row {
        let art: AnyView
        let title: Text
        let detail: Text?
    }

    private var rows: [Row] {
        let p = data.period
        var rows: [Row] = []
        if let days = p.activeDays, days > 0 {
            rows.append(Row(art: AnyView(IllustrationImage(art: .stamps)), title: Text("\(days) days learned"), detail: goalLine))
        }
        if let peak = p.peakDay, let typical = p.typicalDaySessions, peak.sessions > typical {
            rows.append(Row(art: AnyView(IllustrationImage(art: .trophy)), title: Text("Busiest day: \(peak.sessions) sessions"),
                            detail: Text(verbatim: JourneyDate.long(peak.date))))
        }
        if let words = p.reviewedWords, words > 0 {
            let sessions = p.studySessions ?? p.completedSessions
            rows.append(Row(art: AnyView(IllustrationImage(art: .reviewCards)), title: Text("Reviewed \(words) words"),
                            detail: sessions.map { Text("in \($0) sessions") }))
        }
        return rows
    }

    /// Weeks on the study-day goal; the week itself counts its days. Nothing without a goal.
    private var goalLine: Text? {
        if period == .week {
            guard let goal = data.week.weeklySessionGoal, goal > 0 else { return nil }
            return Text("\(data.week.activeDays)/\(goal) goal days")
        }
        guard let weeks = data.period.goalWeeks, weeks.total > 0 else { return nil }
        return Text("\(weeks.reached)/\(weeks.total) weeks on goal")
    }

    private var emptyLine: LocalizedStringKey {
        switch period {
        case .week: "No sessions this week yet. Finish one and your activity shows here."
        case .month: "No sessions this month yet. Finish one and your activity shows here."
        case .all: "No sessions yet. Finish one and your activity shows here."
        }
    }
}

/// How a topic is drawn in the word sheet's filter chips: its symbol in its backend colour, darkened a quarter
/// so light colours read on white (Ink 600 for own words or no colour), and its name.
enum JourneyTopicStyle {
    static func iconColor(_ topic: TopicNewWords) -> Color {
        guard let hex = topic.colorHex else { return Color.ink600 }
        return Color(hex: darkened(hex))
    }

    /// Each channel three quarters of the way from black: the colour darkened by a quarter.
    static func darkened(_ hex: UInt32) -> UInt32 {
        let channel = { (shift: UInt32) in UInt32((Double((hex >> shift) & 0xFF) * 0.75).rounded()) << shift }
        return channel(16) | channel(8) | channel(0)
    }

    static func name(_ topic: TopicNewWords) -> Text {
        if topic.isOwnWords { return Text("Your own words") }
        let catalogName = topic.topicId.flatMap { id in TopicCatalog.collections.lazy.flatMap(\.topics).first { $0.id == id }?.name }
        return Text(verbatim: topic.title ?? catalogName ?? "")
    }

    static func systemImage(_ topic: TopicNewWords) -> String {
        topic.isOwnWords ? "square.and.pencil" : TopicCatalog.systemImage(iosIcon: topic.iosIcon, topicID: topic.topicId)
    }
}
