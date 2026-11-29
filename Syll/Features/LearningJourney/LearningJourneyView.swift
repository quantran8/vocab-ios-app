import SwiftUI

/// Pushed from Home's journey card (docs/app-redesign-v1.html, 7.1): the period control under the title scopes the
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
        }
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
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 180)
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
                            ProgressView().frame(maxWidth: .infinity, minHeight: 80)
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

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            IconBadge(systemImage: "point.topleft.down.to.point.bottomright.curvepath", tone: .accent)
            Text("Your journey starts with one word")
                .font(Typography.emphasis)
                .foregroundStyle(Color.ink)
            Text("Finish your first session to begin.")
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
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

/// One bar of new words per bucket. Blue 300, the bucket in progress Blue 500, the tallest bar carries its number;
/// a bucket with nothing learned is a 4 pt Ink 200 stub, a day still ahead only its label. No axes, no grid.
private struct JourneyBars: View {
    let bars: [JourneyBar]
    private static let height: CGFloat = 112

    var body: some View {
        let top = bars.compactMap(\.words).max() ?? 0
        let topIndex = top > 0 ? bars.firstIndex { $0.words == top } : nil
        HStack(alignment: .bottom, spacing: bars.count > 8 ? Spacing.xxs : Spacing.xs) {
            ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                VStack(spacing: Spacing.xxs + 2) {
                    if index == topIndex, let words = bar.words {
                        Text(words, format: .number.locale(AppLanguage.active.locale))
                            .font(Typography.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color.ink700)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    column(bar, top: top)
                    Text(verbatim: bar.label)
                        .font(Typography.caption)
                        .foregroundStyle(Color.mutedInk)
                        .lineLimit(1)
                        .fixedSize()
                        .frame(height: 16)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: Self.height + 44, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("New words per period"))
        .accessibilityValue(Text(verbatim: bars.compactMap { bar in bar.words.map { "\(bar.label) \($0)" } }.joined(separator: ", ")))
    }

    @ViewBuilder
    private func column(_ bar: JourneyBar, top: Int) -> some View {
        switch bar.words {
        case nil:
            Color.clear.frame(height: 0)
        case 0?:
            Capsule().fill(Color.ink200).frame(maxWidth: 28).frame(height: 4)
        case let words?:
            UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 2, bottomTrailingRadius: 2, topTrailingRadius: 6, style: .continuous)
                .fill(bar.isCurrent ? Color.blue500 : Color.blue300)
                .frame(maxWidth: 28)
                .frame(height: max(6, Self.height * CGFloat(words) / CGFloat(max(top, 1))))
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
                    HStack(spacing: Spacing.s + 2) {
                        row.art
                            .frame(width: 48, height: 44)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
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
                    .padding(.vertical, Spacing.s + 2)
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
            rows.append(Row(art: AnyView(DaysArt()), title: Text("\(days) days learned"), detail: goalLine))
        }
        if let peak = p.peakDay, let typical = p.typicalDaySessions, peak.sessions > typical {
            rows.append(Row(art: AnyView(TrophyArt()), title: Text("Busiest day: \(peak.sessions) sessions"),
                            detail: Text(verbatim: JourneyDate.long(peak.date))))
        }
        if let words = p.reviewedWords, words > 0 {
            let sessions = p.studySessions ?? p.completedSessions
            rows.append(Row(art: AnyView(ReviewArt()), title: Text("Reviewed \(words) words"),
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

/// Days learned: Home's stamp, two of them, small and tilted, on white.
private struct DaysArt: View {
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            StampView(label: "", isBonus: false, index: 1, width: 26, holeColor: .surface)
                .opacity(0.5)
            StampView(label: "", isBonus: false, index: 0, width: 30, holeColor: .surface)
                .offset(x: 16, y: -3)
        }
        .frame(width: 48, height: 44, alignment: .bottomLeading)
    }
}

/// Busiest day: a cup in Sun.
private struct TrophyArt: View {
    var body: some View {
        Image(systemName: "trophy.fill")
            .font(.system(size: 30, weight: .semibold))
            .foregroundStyle(Color.sun400)
            .overlay {
                Image(systemName: "trophy")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.sun700)
            }
    }
}

/// Reviews: a meaning card on a loop of two arrows, in Green (drawn on a 50 × 44 grid).
private struct ReviewArt: View {
    var body: some View {
        let stroke = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        let card = RoundedRectangle(cornerRadius: 3, style: .continuous).path(in: CGRect(x: 17, y: 14, width: 16, height: 17))
        ZStack {
            LoopArrows().stroke(Color.green400, style: stroke)
            card.fill(Color.green50)
            card.stroke(Color.green700, lineWidth: 2)
            Path { path in
                path.move(to: CGPoint(x: 21, y: 20)); path.addLine(to: CGPoint(x: 29, y: 20))
                path.move(to: CGPoint(x: 21, y: 25)); path.addLine(to: CGPoint(x: 26, y: 25))
            }
            .stroke(Color.green700, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        .frame(width: 50, height: 44)
    }

    /// Two arcs of radius 17 round the card, each ending in an arrowhead.
    private struct LoopArrows: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.addArc(center: CGPoint(x: 25, y: 24.6), radius: 17, startAngle: .degrees(182), endAngle: .degrees(325.6), clockwise: false)
            path.move(to: CGPoint(x: 33, y: 13)); path.addLine(to: CGPoint(x: 40, y: 15)); path.addLine(to: CGPoint(x: 41, y: 8))
            path.move(to: CGPoint(x: 42, y: 22))
            path.addArc(center: CGPoint(x: 25, y: 21.4), radius: 17, startAngle: .degrees(2), endAngle: .degrees(145.6), clockwise: false)
            path.move(to: CGPoint(x: 17, y: 33)); path.addLine(to: CGPoint(x: 10, y: 31)); path.addLine(to: CGPoint(x: 9, y: 38))
            return path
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
