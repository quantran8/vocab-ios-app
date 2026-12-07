import SwiftUI

/// Home's journey block, after "Learning" (design/ui-design-mockup/ui-mockup.html, 1.1): this week's new words and study days,
/// the days drawn as a stamp card. History only. "See details" (and the whole card) opens `LearningJourneyView`.
/// A failed load shows a retry line and never zeros (backend FRONTEND_FLOW §17).
struct LearningJourneyCard: View {
    let onOpen: () -> Void
    @Environment(LearningJourneyStore.self) private var journey

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Your journey") {
                if journey.summary != nil {
                    TextLink(title: "See details", action: onOpen)
                }
            }
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        if let summary = journey.summary {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 0) {
                    if summary.hasHistory {
                        NewWordsBlock(week: summary.week)
                        CardDivider()
                        StudyDaysBlock(week: summary.week)
                    } else {
                        empty
                    }
                    if case .failed = journey.summaryLoad {
                        Text("Not up to date")
                            .font(Typography.micro)
                            .foregroundStyle(Color.mutedInk)
                            .padding(.horizontal, Spacing.m)
                            .padding(.bottom, Spacing.s)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardSurface()
                .contentShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityHint(Text("Opens your learning history"))
        } else if case .failed = journey.summaryLoad {
            HStack(spacing: Spacing.xs) {
                Text("Couldn’t load your journey")
                    .foregroundStyle(Color.mutedInk)
                TextLink(title: "Try again") {
                    Task { await journey.refreshSummary(force: true) }
                }
            }
            .font(Typography.secondary)
        } else {
            skeleton
        }
    }

    private var empty: some View {
        HStack(spacing: Spacing.s) {
            SpotTile(art: .stampBookSpot, tile: 64, artSize: 50)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Your journey starts with one word")
                    .font(Typography.secondary.weight(.bold))
                    .foregroundStyle(Color.ink)
                Text("Finish your first session to begin.")
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
            }
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.leading)
        .padding(Spacing.m)
        .accessibilityElement(children: .combine)
    }

    private var skeleton: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                figureSkeleton
                SkeletonLine(font: Typography.secondary)
            }
            .padding(Spacing.m)
            CardDivider()
            VStack(alignment: .leading, spacing: Spacing.s) {
                figureSkeleton
                HStack(spacing: Spacing.s) {
                    ForEach(0..<3, id: \.self) { _ in EmptyStampSlot(width: 56) }
                }
            }
            .padding(Spacing.m)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .skeletonSweep()
        .cardSurface()
        .skeletonAccessibility()
    }

    private var figureSkeleton: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            SkeletonLine(font: Typography.screenTitle.weight(.heavy), width: 56)
            SkeletonLine(font: Typography.micro, width: 136)
        }
    }
}

/// The count and caption shared by both blocks, so they read as peers.
private struct JourneyFigure: View {
    let value: String
    let caption: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(verbatim: value)
                .font(Typography.screenTitle.weight(.heavy).monospacedDigit())
                .foregroundStyle(Color.ink)
            Text(caption)
                .font(Typography.micro.weight(.semibold))
                .foregroundStyle(Color.mutedInk)
        }
    }
}

/// "+24 · New words this week", then the newest words by name so the number says what it is made of.
private struct NewWordsBlock: View {
    let week: LearningJourney.Week

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            JourneyFigure(value: "+\(week.newWords.formatted(.number.locale(AppLanguage.active.locale)))", caption: "New words this week")
            if let names {
                names
                    .font(Typography.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// "resilient, meticulous, ambiguous and 21 more"; nil in a week without new words.
    private var names: Text? {
        guard let words = week.recentWords, !words.isEmpty else { return nil }
        let list = words.map(\.lemma).formatted(.list(type: .and, width: .narrow).locale(AppLanguage.active.locale))
        let named = Text(verbatim: list).fontWeight(.semibold).foregroundColor(Color.ink800)
        guard week.otherNewWords > 0 else { return named }
        return Text("\(named) and \(week.otherNewWords) more").foregroundColor(Color.mutedInk)
    }
}

/// "2/3 · Study days this week" with its stamps right under it: the stamps are that count.
private struct StudyDaysBlock: View {
    let week: LearningJourney.Week

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(alignment: .top) {
                JourneyFigure(value: count, caption: "Study days this week")
                Spacer(minLength: Spacing.s)
                Text(verbatim: JourneyDate.weekRange(start: week.startDate, endExclusive: week.endDateExclusive))
                    .font(Typography.micro.weight(.bold))
                    .tracking(Typography.eyebrowTracking)
                    .foregroundStyle(Color.ink400)
            }
            StampCard(week: week)
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var count: String {
        week.weeklySessionGoal.map { "\(week.activeDays)/\($0)" } ?? "\(week.activeDays)"
    }

    private var label: Text {
        let days = week.studiedDays.map { JourneyDate.weekdayName($0.date) }
            .formatted(.list(type: .and).locale(AppLanguage.active.locale))
        let summary = week.weeklySessionGoal.map { Text("\(week.activeDays) of \($0) study days this week") }
            ?? Text("\(week.activeDays) study days this week")
        guard !days.isEmpty else { return summary }
        return Text("\(summary), studied on \(days)")
    }
}

/// One stamp per day learned in as many slots as the goal: never the seven weekdays, so a planned day off is never
/// a miss. Stamps past the goal are green; a postmark is struck once the goal is met.
struct StampCard: View {
    let week: LearningJourney.Week
    var stampWidth: CGFloat = 56

    var body: some View {
        let studied = week.studiedDays
        let goal = week.weeklySessionGoal ?? studied.count
        let slots = max(goal, studied.count)
        HStack(alignment: .top, spacing: 0) {
            WrapLayout(spacing: Spacing.s) {
                ForEach(0..<slots, id: \.self) { index in
                    if index < studied.count {
                        StampView(label: JourneyDate.stampLabel(studied[index].date), isBonus: index >= goal, width: stampWidth)
                    } else {
                        EmptyStampSlot(width: stampWidth)
                    }
                }
            }
            Spacer(minLength: 0)
            if week.goalReached {
                Postmark()
                    .padding(.top, -Spacing.xl)
            }
        }
    }
}

/// One stamp, drawn like the illustrations' (`stamps-small`, gen.py): coloured paper with a punched edge, a dark panel
/// with a sprig. Code rather than an asset because it carries the day.
private struct StampView: View {
    let label: String
    let isBonus: Bool
    let width: CGFloat

    var body: some View {
        let paper: Color = isBonus ? .green200 : .blue200
        let unit = width / StampShape.designSize.width
        ZStack(alignment: .bottom) {
            StampShape().fill(paper)
            Rectangle()
                .fill(isBonus ? Color.green700 : Color.blue700)
                .padding(6 * unit)
            SprigShape().fill(paper)
            Text(verbatim: label)
                .font(.system(size: 12.5 * unit, weight: .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(.white)
                .padding(.horizontal, 8 * unit)
                .frame(height: 16 * unit)
                .padding(.bottom, 7 * unit)
        }
        .frame(width: width, height: StampShape.height(width: width))
        .accessibilityHidden(true)
    }
}

/// A day still to come: the stamp's own outline, pale, as printed on the stamp book's page (`stampbook`).
private struct EmptyStampSlot: View {
    let width: CGFloat

    var body: some View {
        StampShape()
            .fill(Color.ink100)
            .frame(width: width, height: StampShape.height(width: width))
            .accessibilityHidden(true)
    }
}

/// One closed outline with half-round holes bitten out. Teeth are equally wide and each corner is a whole tooth.
private struct StampShape: Shape {
    static let designSize = CGSize(width: 56, height: 66)

    static func height(width: CGFloat) -> CGFloat {
        (width * designSize.height / designSize.width).rounded()
    }

    func path(in rect: CGRect) -> Path {
        let radius = rect.width * 0.045
        let corners = [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                       CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)]
        var path = Path()
        path.move(to: corners[0])
        for side in 0..<4 {
            let start = corners[side], end = corners[(side + 1) % 4]
            let holes = side.isMultiple(of: 2) ? 6 : 7
            let length = abs(end.x - start.x) + abs(end.y - start.y)
            let tooth = (length - CGFloat(holes) * 2 * radius) / CGFloat(holes + 1)
            let heading = Double(side) * 90
            for hole in 0..<holes {
                let along = (tooth + radius + CGFloat(hole) * (tooth + 2 * radius)) / length
                let center = CGPoint(x: start.x + (end.x - start.x) * along, y: start.y + (end.y - start.y) * along)
                path.addArc(center: center, radius: radius, startAngle: .degrees(heading + 180),
                            endAngle: .degrees(heading), clockwise: true)
            }
            path.addLine(to: end)
        }
        path.closeSubpath()
        return path
    }
}

/// The sprig, in the stamp's 56 × 66 design space (same numbers as `SPRIG` in gen.py).
struct SprigShape: Shape {
    private static let leaves: [(y: CGFloat, length: CGFloat, angle: CGFloat, halfWidth: CGFloat)] = [
        (21, 11, 0, 3.6), (28, 11, -48, 3.4), (28, 11, 48, 3.4), (36, 12.5, -56, 3.6), (36, 12.5, 56, 3.6),
    ]

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: CGRect(x: 27.25, y: 17.25, width: 1.5, height: 24.5), cornerRadius: 0.75)
        for (y, length, angle, half) in Self.leaves {
            var leaf = Path()
            let tip = CGPoint(x: 0, y: -length)
            leaf.move(to: .zero)
            leaf.addCurve(to: tip, control1: CGPoint(x: -half, y: -length * 0.35), control2: CGPoint(x: -half * 0.8, y: -length * 0.75))
            leaf.addCurve(to: .zero, control1: CGPoint(x: half * 0.8, y: -length * 0.75), control2: CGPoint(x: half, y: -length * 0.35))
            leaf.closeSubpath()
            path.addPath(leaf, transform: CGAffineTransform(translationX: 28, y: y).rotated(by: angle * .pi / 180))
        }
        let scale = rect.width / StampShape.designSize.width
        return path.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale))
    }
}

/// The "reached" postmark: a double ring cut by a bridge that carries the word, and cancelling waves towards the stamps.
/// The bridge runs the full width of the ring because "Reached" is long in some languages.
/// Year in Review strikes the same mark with its own word and ink.
struct Postmark: View {
    var word: Text = Text("Reached")
    var ink: Color = .green600
    var textInk: Color = .green700
    var accessibilityText: Text = Text("Weekly goal reached")
    private static let ring: CGFloat = 76

    var body: some View {
        ZStack(alignment: .trailing) {
            PostmarkWaves(ring: Self.ring)
                .stroke(ink, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                .flipsForRightToLeftLayoutDirection(true)
            ZStack {
                Circle().strokeBorder(ink, lineWidth: 2)
                PostmarkInnerRing().stroke(ink, lineWidth: 1)
                Text(verbatim: "SYLL")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.5)
                    .offset(x: 0.75, y: -19)
                SprigShape()
                    .frame(width: 28, height: 33)
                    .offset(y: 24)
                word
                    .font(.system(size: 13, weight: .black))
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: 60)
            }
            .foregroundStyle(textInk)
            .frame(width: Self.ring, height: Self.ring)
        }
        .frame(width: Self.ring + 22, height: Self.ring)
        .rotationEffect(.degrees(-12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }
}

/// The thin inner ring, open where the bridge crosses it, and the bridge's two edges.
private struct PostmarkInnerRing: Shape {
    func path(in rect: CGRect) -> Path {
        let outer = rect.width / 2 - 1, inner = rect.width / 2 - 5, bridge: CGFloat = 10
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let open = Angle(radians: asin(bridge / inner))
        let reach = (outer * outer - bridge * bridge).squareRoot()
        var path = Path()
        for (side, start) in [(CGFloat(1), Angle.zero), (-1, .degrees(180))] {
            let from = start + open
            path.move(to: CGPoint(x: center.x + inner * cos(from.radians), y: center.y + inner * sin(from.radians)))
            path.addArc(center: center, radius: inner, startAngle: from, endAngle: start + .degrees(180) - open, clockwise: false)
            path.move(to: CGPoint(x: center.x - reach, y: center.y + side * bridge))
            path.addLine(to: CGPoint(x: center.x + reach, y: center.y + side * bridge))
        }
        return path
    }
}

/// Four waves from the left edge, each ending on the ring.
private struct PostmarkWaves: Shape {
    let ring: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = ring / 2 - 1, centerX = rect.maxX - ring / 2
        var path = Path()
        for offset in [CGFloat(-18), -6, 6, 18] {
            let end = centerX - (radius * radius - offset * offset).squareRoot()
            path.move(to: CGPoint(x: rect.minX, y: rect.midY + offset))
            for x in stride(from: CGFloat(1), through: end - rect.minX, by: 1) {
                path.addLine(to: CGPoint(x: rect.minX + x, y: rect.midY + offset + 2 * sin(x / 14 * 2 * .pi)))
            }
        }
        return path
    }
}

/// Lays children out left to right, wrapping to a new row when one doesn't fit.
struct WrapLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let rowWidths: [CGFloat] = rows.map { row in
            let tiles: CGFloat = row.map(\.size.width).reduce(0, +)
            return tiles + spacing * CGFloat(max(row.count - 1, 0))
        }
        let rowHeights: [CGFloat] = rows.map { row in row.map(\.size.height).max() ?? 0 }
        let width: CGFloat = rowWidths.max() ?? 0
        let height: CGFloat = rowHeights.reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            let rowHeight = row.map(\.size.height).max() ?? 0
            for item in row {
                item.subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private struct Item {
        let subview: LayoutSubview
        let size: CGSize
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [[Item]] {
        var rows: [[Item]] = [[]]
        var rowWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            let needed = rows[rows.count - 1].isEmpty ? size.width : rowWidth + spacing + size.width
            if needed > width, !rows[rows.count - 1].isEmpty {
                rows.append([Item(subview: subview, size: size)])
                rowWidth = size.width
            } else {
                rows[rows.count - 1].append(Item(subview: subview, size: size))
                rowWidth = needed
            }
        }
        return rows
    }
}
