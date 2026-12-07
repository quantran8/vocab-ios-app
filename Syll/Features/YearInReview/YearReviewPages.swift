import SwiftUI

// Pages of Year in Review, in order (design/ui-design-mockup/ui-mockup.html 11.1–11.11). Each page plays its entrance once when it opens.

// MARK: - Cover

struct YearCoverPage: View {
    let review: YearReview
    @State private var isShown = false

    var body: some View {
        ZStack {
            review.edition.accent.ignoresSafeArea()
            switch review.edition.cover {
            case .driftingWords: YearDriftingWords(lemmas: review.lemmas, isShown: isShown)
            case .wordRings: YearSpinningRings(lemmas: review.lemmas)
            }
            VStack(spacing: 0) {
                Spacer(minLength: Spacing.xl)
                SyllieReactionView(reaction: .excited)
                    .frame(width: 160, height: 160)
                    .accessibilityHidden(true)
                    .yearReveal(isShown, after: 0.1, .pop)
                Eyebrow(text: "Your year of learning", color: .white.opacity(0.8))
                    .padding(.top, Spacing.m)
                    .yearReveal(isShown, after: 0.5)
                HStack(spacing: 0) {
                    ForEach(Array(String(review.year).enumerated()), id: \.offset) { offset, digit in
                        Text(verbatim: String(digit))
                            .yearReveal(isShown, after: 0.7 + Double(offset) * 0.11, review.edition.cover == .wordRings ? .pop : .rise)
                    }
                }
                .font(.system(size: 112, weight: .heavy))
                .tracking(-6)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: String(review.year)))
                VStack(spacing: Spacing.xs) {
                    // The period is part of the year's name: "2027" holds December 2026.
                    Text(verbatim: YearDay.period(review.period))
                        .font(Typography.body.weight(.bold))
                        .monospacedDigit()
                        .padding(.horizontal, Spacing.m)
                        .frame(minHeight: 32)
                        .background(Capsule().fill(.white.opacity(0.15)))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.3), lineWidth: 2))
                    Text("First session of the year: \(YearDay.full(review.firstDay))")
                        .font(Typography.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(.top, Spacing.s)
                .yearReveal(isShown, after: 1.3)
                Spacer(minLength: Spacing.xl)
                HStack(spacing: Spacing.xxs) {
                    Text("Tap to continue")
                    Image(systemName: "chevron.forward")
                        .accessibilityHidden(true)
                }
                .font(Typography.secondary.weight(.semibold))
                .foregroundStyle(.white.opacity(0.8))
                .frame(minHeight: Spacing.minTouchTarget)
                .yearReveal(isShown, after: 2, .fade)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, Spacing.screenGutter)
        }
        .onAppear { isShown = true }
    }
}

/// The year's words drifting slowly behind the cover, away from its text.
private struct YearDriftingWords: View {
    let lemmas: [String]
    let isShown: Bool
    private static let spots: [(x: CGFloat, y: CGFloat)] = [(0.04, 0.1), (0.6, 0.13), (0.08, 0.24), (0.64, 0.25),
                                                           (0.02, 0.76), (0.66, 0.78), (0.34, 0.84)]

    var body: some View {
        GeometryReader { geometry in
            ForEach(Array(zip(Self.spots.indices, lemmas.prefix(Self.spots.count))), id: \.0) { index, lemma in
                YearDriftingWord(lemma: lemma, period: MotionTokens.yearDrift + Double(index % 3) * 0.7)
                    .position(x: geometry.size.width * Self.spots[index].x + 60, y: geometry.size.height * Self.spots[index].y)
                    .yearReveal(isShown, after: 0.2 + Double(index) * 0.12, .fade)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

private struct YearDriftingWord: View {
    let lemma: String
    let period: Double
    @State private var isUp = false
    @Environment(\.motion) private var motion

    var body: some View {
        Text(verbatim: lemma)
            .font(Typography.secondary.weight(.bold))
            .foregroundStyle(.white.opacity(0.7))
            .padding(.horizontal, Spacing.s)
            .frame(height: 40)
            .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: Radii.chip, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radii.chip, style: .continuous).strokeBorder(.white.opacity(0.2), lineWidth: Borders.card))
            .offset(y: isUp ? -12 : 0)
            .animation(motion.travel(.easeInOut(duration: period / 2).repeatForever(autoreverses: true)), value: isUp)
            .onAppear { isUp = true }
    }
}

/// The 2028 issue's cover: the year's words on rings around Syllie, turning very slowly.
private struct YearSpinningRings: View {
    let lemmas: [String]
    @State private var isTurning = false
    @Environment(\.motion) private var motion

    var body: some View {
        YearWordRings(lemmas: lemmas, color: .white.opacity(0.2), fontSize: 9, firstRadius: 96, step: 22, rings: 11,
                      center: UnitPoint(x: 0.5, y: 0.36))
            .rotationEffect(.degrees(isTurning ? 360 : 0), anchor: UnitPoint(x: 0.5, y: 0.36))
            .animation(motion.travel(.linear(duration: MotionTokens.yearRingTurn).repeatForever(autoreverses: false)), value: isTurning)
            .onAppear { isTurning = true }
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// Words set letter by letter on concentric rings (the 2028 cover and its big stamp).
struct YearWordRings: View {
    let lemmas: [String]
    let color: Color
    let fontSize: CGFloat
    let firstRadius: CGFloat
    let step: CGFloat
    let rings: Int
    var center = UnitPoint.center

    var body: some View {
        Canvas { context, size in
            let origin = CGPoint(x: size.width * center.x, y: size.height * center.y)
            let letters = Array(lemmas.joined(separator: " · ") + " · ")
            guard !letters.isEmpty else { return }
            var glyphs: [Character: GraphicsContext.ResolvedText] = [:]
            let advance = fontSize * 0.62
            for ring in 0..<rings {
                let radius = firstRadius + CGFloat(ring) * step
                let count = Int(2 * .pi * radius / advance)
                for slot in 0..<count {
                    let letter = letters[(slot + ring * 7) % letters.count]
                    let glyph = glyphs[letter] ?? context.resolve(Text(String(letter)).font(.system(size: fontSize, weight: .bold))
                        .foregroundColor(color))
                    glyphs[letter] = glyph
                    let angle = Double(slot) / Double(count) * 2 * .pi
                    var place = context
                    place.translateBy(x: origin.x + radius * sin(angle), y: origin.y - radius * cos(angle))
                    place.rotate(by: .radians(angle))
                    place.draw(glyph, at: .zero)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

// MARK: - Vocabulary

struct YearWordsPage: View {
    let review: YearReview
    @State private var isShown = false

    var body: some View {
        YearPage(ground: .blue50) {
            YearEyebrow(text: "Vocabulary", color: .blue700, isShown: isShown)
            Text("New words this year")
                .font(Typography.sectionTitle)
                .padding(.top, Spacing.l)
                .yearReveal(isShown, after: 0.15)
            YearHero(value: review.newWords, isShown: isShown, color: .blue700)
                .padding(.top, Spacing.xs)
                .yearReveal(isShown, after: 0.3)
            if review.extraMeanings > 0 {
                Text("+\(review.extraMeanings) new meanings of words you already knew")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .padding(.top, Spacing.s)
                    .yearReveal(isShown, after: 1.5)
            }
            Spacer(minLength: Spacing.l)
            YearMonthChart(review: review, isShown: isShown)
                .padding(Spacing.m)
                .cardSurface()
                .yearReveal(isShown, after: 0.5)
        }
        .onAppear { isShown = true }
    }
}

/// New words per month: twelve slots always, December of the year before first (the period's order), so a late start
/// reads as a start, not as little learning. The calendar years are named under the axis where they begin.
/// The 2027 issue prints columns, the 2028 issue dots; both keep the data in Blue.
private struct YearMonthChart: View {
    let review: YearReview
    let isShown: Bool
    @Environment(\.locale) private var locale

    private var maxWords: Int { max(1, review.monthlyWords.compactMap { $0 }.max() ?? 1) }
    /// Zero-based, like the columns.
    private var peak: Int? { review.peakMonth.flatMap { month in (0..<12).first { review.period.month(at: $0).month == month } } }
    /// Words per dot: the smallest step that keeps the busiest month at 12 dots or fewer.
    private var perDot: Int { [20, 50, 100, 200, 500].first { maxWords <= $0 * 12 } ?? 1000 }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("New words per month")
                    .font(Typography.micro.weight(.bold))
                    .foregroundStyle(Color.mutedInk)
                Spacer()
                if review.edition.monthChart == .dots {
                    HStack(spacing: Spacing.xxs) {
                        Circle().fill(Color.blue300).frame(width: 9, height: 9)
                        Text("= \(perDot) words")
                    }
                    .font(Typography.caption)
                    .foregroundStyle(Color.mutedInk)
                }
            }
            HStack(alignment: .bottom, spacing: Spacing.xxs) {
                ForEach(0..<12, id: \.self) { month in
                    column(month)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 180, alignment: .bottom)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            VStack(spacing: Spacing.xxs) {
                HStack(spacing: Spacing.xxs) {
                    ForEach(0..<12, id: \.self) { column in
                        Text(verbatim: "\(review.period.month(at: column).month)")
                            .font(Typography.caption.weight(.semibold))
                            .foregroundStyle(review.monthlyWords[column] == nil ? Color.ink300 : .mutedInk)
                            .frame(maxWidth: .infinity)
                    }
                }
                HStack(spacing: Spacing.xxs) {
                    ForEach(0..<12, id: \.self) { column in
                        yearMark(column)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            if let busiest = review.busiestMonth {
                Text("Busiest month: \(YearDay.monthName(busiest, year: review.year))")
                    .font(Typography.secondary)
                    .foregroundStyle(Color.bodyInk)
                    .yearReveal(isShown, after: 1.9)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The calendar year, under the first column and under every January after it, a rule before all but the first.
    @ViewBuilder
    private func yearMark(_ column: Int) -> some View {
        let month = review.period.month(at: column)
        if column == 0 || month.month == 1 {
            HStack(spacing: Spacing.xxs) {
                if column > 0 {
                    Rectangle().fill(Color.ink200).frame(width: 2, height: 12)
                }
                Text(verbatim: String(month.year))
                    .font(.system(size: 10, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.ink400)
                    .fixedSize()
            }
            .frame(maxWidth: .infinity, alignment: column == 0 ? .center : .leading)
        } else {
            Color.clear.frame(height: 12)
        }
    }

    @ViewBuilder
    private func column(_ month: Int) -> some View {
        let delay = 0.7 + Double(month) * 0.07
        if let words = review.monthlyWords[month] {
            let isPeak = month == peak
            if words == 0 {
                Capsule().fill(Color.ink200).frame(height: 4)
            } else if review.edition.monthChart == .dots {
                VStack(spacing: 3) {
                    ForEach(0..<Int((Double(words) / Double(perDot)).rounded(.up)), id: \.self) { dot in
                        Circle()
                            .fill(isPeak ? Color.blue500 : .blue300)
                            .frame(width: 11, height: 11)
                            .yearReveal(isShown, after: delay + Double(dot) * 0.03, .pop)
                    }
                }
                .rotationEffect(.degrees(180))
            } else {
                VStack(spacing: Spacing.xxs) {
                    if isPeak {
                        Text(verbatim: words.formatted(.number.locale(locale)))
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(Color.blue700)
                            .fixedSize()
                            .yearReveal(isShown, after: delay + 0.5, .fade)
                    }
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isPeak ? Color.blue500 : .blue300)
                        .frame(height: max(6, 156 * CGFloat(words) / CGFloat(maxWords)))
                        .yearReveal(isShown, after: delay, .grow)
                }
            }
        } else {
            Color.clear.frame(height: 1)
        }
    }
}

// MARK: - First and latest word

/// The year as a ticket (design/ui-design-mockup/ui-mockup.html 11.3): from the first word to the latest, its distance in new words and its
/// length in days. A paper plane flies the route while the distance counts on the same curve, then stays at the
/// destination. One object, the same shape for 9 words or 12.480.
struct YearFirstLatestPage: View {
    let review: YearReview
    @State private var isShown = false

    var body: some View {
        YearPage(ground: .blue50) {
            YearEyebrow(text: "First and latest word", color: .blue700, isShown: isShown)
            if let first = review.first {
                if let latest = review.latest, review.newWords > 1 {
                    Text("Where you started and where you are")
                        .font(Typography.sectionTitle)
                        .padding(.top, Spacing.s)
                        .yearReveal(isShown, after: 0.1)
                    Spacer(minLength: Spacing.l)
                    YearTicket(review: review, first: first, latest: latest, isShown: isShown)
                        .yearReveal(isShown, after: 0.2)
                    Spacer(minLength: Spacing.l)
                } else {
                    Text("Where you started")
                        .font(Typography.sectionTitle)
                        .padding(.top, Spacing.s)
                        .yearReveal(isShown, after: 0.1)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(verbatim: first.lemma)
                            .font(.system(size: 30, weight: .heavy))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text(verbatim: [first.meaning, YearDay.short(first.date)].compactMap { $0 }.joined(separator: " · "))
                            .font(Typography.body)
                            .foregroundStyle(Color.mutedInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.l)
                    .cardSurface()
                    .padding(.top, Spacing.l)
                    .yearReveal(isShown, after: 0.2)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .onAppear { isShown = true }
    }
}

private struct YearTicket: View {
    let review: YearReview
    let first: YearReview.Word
    let latest: YearReview.Word
    let isShown: Bool
    @State private var notchY: CGFloat = 0
    @State private var isFlying = false
    @Environment(\.motion) private var motion

    private var flown: Double { isFlying || motion.reduceMotion ? 1 : 0 }
    private var arrival: Double { MotionTokens.yearFlightDelay + MotionTokens.yearFlightDuration }
    private var days: Int {
        JourneyDate.calendar.dateComponents([.day], from: first.date, to: latest.date).day ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.l) {
                HStack {
                    (Text(verbatim: "Syll · ") + Text("Journey ticket"))
                    Spacer()
                    Text(verbatim: String(review.year))
                }
                .font(Typography.micro.weight(.heavy))
                .tracking(1.4)
                .textCase(.uppercase)
                .foregroundStyle(Color.blue700)
                HStack(alignment: .top, spacing: Spacing.m) {
                    place(first, label: Text("From · \(YearDay.short(first.date))"), alignment: .leading)
                    place(latest, label: Text("To · \(YearDay.short(latest.date))"), alignment: .trailing)
                        .yearReveal(isShown, after: arrival)
                }
                YearFlightRoute(progress: flown)
                    .frame(height: 56)
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.m)
            .background(GeometryReader { proxy in
                Color.clear.onAppear { notchY = proxy.size.height }.onChange(of: proxy.size.height) { _, height in notchY = height }
            })
            HStack(alignment: .top, spacing: Spacing.m) {
                stat(Text("Distance")) {
                    YearWordCount(value: flown * Double(review.newWords - 1) + 1, target: review.newWords)
                        .foregroundStyle(Color.blue700)
                }
                stat(Text("Duration")) {
                    Text("\(days) days")
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.m)
        }
        .background(YearTicketShape(notchY: notchY).fill(Color.surface))
        .overlay(YearTicketShape(notchY: notchY).stroke(Color.stroke, lineWidth: Borders.card))
        .overlay(alignment: .topLeading) {
            Line()
                .stroke(Color.stroke, style: StrokeStyle(lineWidth: Borders.card, dash: [6, 6]))
                .frame(height: Borders.card)
                .padding(.horizontal, YearTicketShape.notch + Spacing.xxs)
                .offset(y: notchY - Borders.card / 2)
        }
        .task(id: isShown) {
            guard isShown else { return }
            await yearCount(after: MotionTokens.yearFlightDelay, motion: motion, animation: MotionTokens.yearFlight) { isFlying = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("From \(first.lemma), \(YearDay.short(first.date)), to \(latest.lemma), \(YearDay.short(latest.date))"))
        .accessibilityValue(Text("\(review.newWords) new words") + Text(verbatim: ", ") + Text("\(days) days"))
    }

    private func place(_ word: YearReview.Word, label: Text, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: Spacing.xxs) {
            label
                .font(Typography.micro.weight(.bold))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(Color.mutedInk)
            Text(verbatim: word.lemma)
                .font(.system(size: 28, weight: .heavy))
                .tracking(-0.5)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let meaning = word.meaning {
                Text(verbatim: meaning)
                    .font(Typography.secondary)
                    .foregroundStyle(Color.mutedInk)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
    }

    private func stat<Value: View>(_ caption: Text, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            caption
                .font(Typography.micro.weight(.bold))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(Color.mutedInk)
            value()
                .font(.system(size: 24, weight: .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "1,248 new words" counting up as the plane flies, in the language's plural form; sized by the final count.
private struct YearWordCount: View, Animatable {
    var value: Double
    let target: Int

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text("\(target) new words")
            .hidden()
            .overlay(alignment: .leading) { Text("\(Int(value.rounded())) new words") }
            .monospacedDigit()
    }
}

/// The route between the two words: a faint dashed line, the trail drawn behind the plane, the plane itself. Its own
/// view so `progress` is animated on one curve and the plane's attitude follows it.
private struct YearFlightRoute: View, Animatable {
    var progress: Double
    @Environment(\.yearPageDirection) private var direction

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private static let inset: CGFloat = 10
    private static let plane = CGSize(width: 40, height: 32)

    var body: some View {
        GeometryReader { geometry in
            let y = geometry.size.height / 2
            let start = Self.inset, end = geometry.size.width - Self.inset
            let x = start + (end - start) * progress
            ZStack(alignment: .topLeading) {
                Line()
                    .stroke(Color.blue200, style: StrokeStyle(lineWidth: 2, dash: [6, 7]))
                    .frame(width: end - start, height: 2)
                    .offset(x: start, y: y - 1)
                Capsule()
                    .fill(LinearGradient(colors: [Color.blue300.opacity(0), .blue400], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, x - start), height: 3)
                    .offset(x: start, y: y - 1.5)
                Circle().fill(Color.blue600).frame(width: 12, height: 12).offset(x: start - 6, y: y - 6)
                Circle().fill(Color.surface).overlay(Circle().strokeBorder(Color.blue600, lineWidth: 3))
                    .frame(width: 14, height: 14).offset(x: end - 7, y: y - 7)
                IllustrationImage(art: .flyingPlane)
                    .environment(\.layoutDirection, .leftToRight)
                    .frame(width: Self.plane.width, height: Self.plane.height)
                    .rotationEffect(.degrees(Self.attitude(progress).tilt))
                    .offset(x: x - Self.plane.width / 2, y: y - Self.plane.height / 2 + Self.attitude(progress).lift)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        .accessibilityHidden(true)
    }

    /// Nose up at takeoff, a little rocking in cruise, nose down to land.
    private static func attitude(_ p: Double) -> (tilt: Double, lift: CGFloat) {
        let keys: [(p: Double, tilt: Double, lift: Double)] = [(0, -14, 0), (0.15, -5, -3), (0.45, 1, 1), (0.7, -1, -2), (0.92, 6, 0), (1, 0, 0)]
        guard let next = keys.firstIndex(where: { $0.p >= p }), next > 0 else { return (keys[0].tilt, 0) }
        let a = keys[next - 1], b = keys[next], t = (p - a.p) / (b.p - a.p)
        return (a.tilt + (b.tilt - a.tilt) * t, CGFloat(a.lift + (b.lift - a.lift) * t))
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

/// A ticket: rounded corners and a half-round notch on each side where the stub tears off.
private struct YearTicketShape: Shape {
    var notchY: CGFloat
    static let notch: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        let r = Radii.card, n = Self.notch, y = min(max(notchY, r + n), rect.maxY - r - n)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        path.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        path.addLine(to: CGPoint(x: rect.maxX, y: y - n))
        path.addArc(center: CGPoint(x: rect.maxX, y: y), radius: n, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX, y: y + n))
        path.addArc(center: CGPoint(x: rect.minX, y: y), radius: n, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        path.closeSubpath()
        return path
    }
}

// MARK: - Topics

struct YearTopicsPage: View {
    let review: YearReview
    @State private var isShown = false
    @Environment(\.locale) private var locale

    /// Six slots designed on a 342 × 340 board, biggest first; one grey bubble gathers the rest.
    private static let slots: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [(72, 80, 67), (206, 74, 63), (70, 210, 55), (188, 196, 50),
                                                                       (150, 290, 45), (296, 170, 43)]
    private static let rest: (x: CGFloat, y: CGFloat, r: CGFloat) = (262, 282, 30)
    private static let board = CGSize(width: 342, height: 340)

    var body: some View {
        YearPage(ground: .white) {
            YearEyebrow(text: "Topics", isShown: isShown)
            Text("You explored \(review.topicCount) topics")
                .font(Typography.sheetTitle)
                .tracking(Typography.sheetTracking)
                .padding(.top, Spacing.s)
                .yearReveal(isShown, after: 0.15)
            bubbles
                .frame(height: 252)
                .padding(.top, Spacing.xs)
            VStack(spacing: 0) {
                ForEach(Array(review.topics.enumerated()), id: \.offset) { index, topic in
                    legendRow(color: topic.color, title: Text(verbatim: topic.title), words: topic.words)
                        .yearReveal(isShown, after: 1.3 + Double(index) * 0.06)
                }
                if review.otherTopics > 0 {
                    legendRow(color: .ink200, title: Text("\(review.otherTopics) other topics"), words: review.otherTopicWords)
                        .yearReveal(isShown, after: 1.7)
                }
                if review.ownWords > 0 {
                    legendRow(color: .markCustom, title: Text("Your own words"), words: review.ownWords)
                        .yearReveal(isShown, after: 1.75)
                }
            }
            .padding(.top, Spacing.s)
            if !review.finishedTopics.isEmpty {
                HStack(spacing: Spacing.s) {
                    SpotTile(art: .jarSpot, tile: 48, artSize: 36)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text("Finished \(review.finishedTopics.count) topics")
                            .font(Typography.body.weight(.bold))
                        Text(verbatim: Array(review.finishedTopics.prefix(3)).formatted(.list(type: .and).locale(locale))
                             + (review.finishedTopics.count > 3 ? "…" : ""))
                            .font(Typography.secondary)
                            .foregroundStyle(Color.bodyInk)
                            .lineLimit(1)
                    }
                }
                .padding(.top, Spacing.m)
                .yearReveal(isShown, after: 1.9)
            }
        }
        .onAppear { isShown = true }
    }

    private var bubbles: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width / Self.board.width, geometry.size.height / Self.board.height)
            let inset = (geometry.size.width - Self.board.width * scale) / 2
            let top = review.topics.first?.words ?? 1
            ZStack {
                ForEach(Array(review.topics.enumerated()), id: \.offset) { index, topic in
                    let slot = review.topics.count == 1 ? (x: Self.board.width / 2, y: Self.board.height / 2, r: CGFloat(72)) : Self.slots[index]
                    let radius = review.topics.count == 1 ? slot.r : max(30, min(slot.r, 67 * (CGFloat(topic.words) / CGFloat(top)).squareRoot()))
                    bubble(color: topic.color, text: topic.words.formatted(.number.locale(locale)), radius: radius * scale)
                        .position(x: inset + slot.x * scale, y: slot.y * scale)
                        .yearReveal(isShown, after: 0.3 + Double(index) * 0.14, .pop)
                }
                if review.otherTopics > 0 {
                    bubble(color: .ink200, text: "+\(review.otherTopics.formatted(.number.locale(locale)))", radius: Self.rest.r * scale,
                           ink: .ink700)
                        .position(x: inset + Self.rest.x * scale, y: Self.rest.y * scale)
                        .yearReveal(isShown, after: 0.3 + Double(review.topics.count) * 0.14, .pop)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func bubble(color: Color, text: String, radius: CGFloat, ink: Color = .white) -> some View {
        Circle()
            .fill(color)
            .frame(width: radius * 2, height: radius * 2)
            .overlay {
                Text(verbatim: text)
                    .font(.system(size: radius > 50 ? 22 : 16, weight: .heavy))
                    .foregroundStyle(ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(Spacing.xxs)
            }
    }

    private func legendRow(color: Color, title: Text, words: Int) -> some View {
        HStack(spacing: Spacing.xs) {
            Circle().fill(color).frame(width: 12, height: 12)
            title
                .font(Typography.secondary.weight(.semibold))
                .lineLimit(1)
            Spacer(minLength: Spacing.xs)
            Text(verbatim: words.formatted(.number.locale(locale)))
                .font(Typography.micro.weight(.bold))
                .foregroundStyle(Color.bodyInk)
        }
        .frame(height: 28)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Comeback word

/// The emotional page: each miss shakes the Coral tile, the last answer flips it Green and the page follows.
struct YearComebackPage: View {
    let review: YearReview
    @State private var shownMarks = 0
    @State private var shakes: CGFloat = 0
    @State private var flipAngle: Double = 0
    @State private var isRemembered = false
    @State private var isShown = false
    @Environment(\.motion) private var motion
    @Environment(\.soundEffects) private var sounds

    var body: some View {
        if let comeback = review.comeback {
            YearPage(ground: isRemembered ? .green50 : .coral50) {
                YearEyebrow(text: "Comeback word", isShown: isShown)
                VStack(spacing: Spacing.l) {
                    tile(comeback)
                        .modifier(ShakeEffect(travel: 9, animatableData: shakes))
                        .rotation3DEffect(.degrees(flipAngle), axis: (x: 0, y: 1, z: 0))
                    marks(comeback)
                    VStack(spacing: 0) {
                        Text("Forgotten \(comeback.misses.count) times.")
                            .yearReveal(shownMarks >= comeback.misses.count, after: 0.2)
                        Text("Now you remember it.")
                            .foregroundStyle(Color.green700)
                            .yearReveal(isRemembered, after: 0.3)
                    }
                    .font(.system(size: 30, weight: .heavy))
                    .multilineTextAlignment(.center)
                    Text("On \(YearDay.short(comeback.remembered)) you remembered it.")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
                    .yearReveal(isRemembered, after: 0.7)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .animation(motion.animation(MotionTokens.yearFade), value: isRemembered)
            .task { await play(comeback) }
        }
    }

    private func tile(_ comeback: YearReview.Comeback) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radii.card, style: .continuous)
        return VStack(spacing: Spacing.xxs) {
            Text(verbatim: comeback.lemma)
                .font(.system(size: 40, weight: .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let meaning = comeback.meaning {
                Text(verbatim: meaning)
                    .font(Typography.body.weight(.semibold))
                    .opacity(0.8)
            }
        }
        .foregroundStyle(isRemembered ? Color.green800 : .coral800)
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.m)
        .background(isRemembered ? Color.green50 : .coral50, in: shape)
        .overlay(shape.strokeBorder(isRemembered ? Color.green500 : .coral500, lineWidth: Borders.card))
        .background((isRemembered ? Color.green200 : .coral200), in: shape.offset(y: 5))
        .accessibilityElement(children: .combine)
    }

    private func marks(_ comeback: YearReview.Comeback) -> some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            ForEach(Array((comeback.misses + [comeback.remembered]).enumerated()), id: \.offset) { index, date in
                let isLast = index == comeback.misses.count
                VStack(spacing: Spacing.xxs) {
                    Image(systemName: isLast ? "checkmark" : "xmark")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(isLast ? Color.green500 : .coral500, in: Circle())
                    Text(verbatim: YearDay.short(date))
                        .font(Typography.caption.weight(.semibold))
                        .foregroundStyle(Color.mutedInk)
                }
                .yearReveal(index < shownMarks, after: 0, .pop)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Forgotten \(comeback.misses.count) times."))
    }

    /// The misses one by one, then the flip. With reduced motion the page opens on its end state.
    private func play(_ comeback: YearReview.Comeback) async {
        isShown = true
        guard !motion.reduceMotion else {
            shownMarks = comeback.misses.count + 1
            isRemembered = true
            return
        }
        do {
            for _ in comeback.misses {
                try await Task.sleep(for: .seconds(0.7))
                shownMarks += 1
                withAnimation(MotionTokens.shake) { shakes += 1 }
            }
            try await Task.sleep(for: .seconds(0.6))
            shownMarks += 1
            withAnimation(.easeIn(duration: MotionTokens.yearFlipHalf)) { flipAngle = 90 }
            try await Task.sleep(for: .seconds(MotionTokens.yearFlipHalf))
            isRemembered = true
            sounds.playCorrect()
            withAnimation(.easeOut(duration: MotionTokens.yearFlipHalf)) { flipAngle = 0 }
        } catch {
            return
        }
    }
}

// MARK: - Review and mastery

/// The reviewed words as a pile of review cards (design/ui-design-mockup/ui-mockup.html 11.6). The cards are the number: the hero counts
/// with them. A small year deals one card per word; a big one deals three slowly, riffles the rest and lays the last one
/// straight on top as the count stops. The pile is capped, so 12.480 words keep the same shape.
struct YearReviewedPage: View {
    let review: YearReview
    @State private var startedAt: Date?
    @State private var isShown = false
    @State private var isCountingMastered = false
    @Environment(\.motion) private var motion

    private var plan: [YearPile.Card] { YearPile.plan(words: review.reviewedWords) }
    private var landed: Double { (plan.last?.at ?? 0) + 0.3 }

    var body: some View {
        YearPage(ground: .green50) {
            YearEyebrow(text: "Review", color: .green800, isShown: isShown)
            Text("Words you reviewed")
                .font(Typography.sectionTitle)
                .padding(.top, Spacing.l)
                .yearReveal(isShown, after: 0.15)
            YearPileCount(plan: plan, total: review.reviewedWords, startedAt: startedAt, showsTotal: motion.reduceMotion)
                .font(.system(size: review.reviewedWords > 9_999 ? 79 : 88, weight: .heavy))
                .tracking(-3)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(Color.green700)
                .environment(\.layoutDirection, .leftToRight)
                .padding(.top, Spacing.xs)
                .yearReveal(isShown, after: 0.3)
            Text("in \(review.reviews) reviews")
                .font(Typography.body)
                .foregroundStyle(Color.bodyInk)
                .padding(.top, Spacing.xs)
                .yearReveal(isShown, after: 0.9)
            Spacer(minLength: Spacing.m)
            YearCardPile(plan: plan, lemmas: review.lemmas, isShown: isShown)
            if review.mastered > 0 {
                HStack(spacing: Spacing.m) {
                    YearCountUp(value: isCountingMastered || motion.reduceMotion ? Double(review.mastered) : 0, target: Double(review.mastered))
                        .font(.system(size: 40, weight: .heavy))
                        .foregroundStyle(Color.green700)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text("Words mastered")
                            .font(Typography.body.weight(.bold))
                        Text("As of today")
                            .font(Typography.micro)
                            .foregroundStyle(Color.mutedInk)
                    }
                    Spacer(minLength: 0)
                }
                .padding(Spacing.m)
                .cardSurface()
                .padding(.top, Spacing.m)
                .yearReveal(isShown, after: landed)
            }
        }
        .onAppear {
            isShown = true
            startedAt = .now
        }
        .task { await yearCount(after: landed, motion: motion) { isCountingMastered = true } }
    }
}

/// When each card of the pile lands and the count it lands with: one plan drives the cards and the hero.
enum YearPile {
    struct Card: Equatable {
        /// Seconds after the page opens.
        let at: Double
        let count: Int
        let isSlow: Bool
    }

    static let maxCards = 18
    static let start = 1.1
    static let slowGap = 0.45
    static let riffle = 1.1
    /// Slow cards of a small year together take at most this long.
    static let slowSpan = 2.4

    static func plan(words: Int) -> [Card] {
        guard words > 0 else { return [] }
        let cards = min(words, maxCards)
        let slow = words <= maxCards ? cards : 3
        let gap = min(slowGap, slowSpan / Double(slow))
        let fastStart = start + Double(slow) * gap
        let fast = cards - slow - 1
        return (0..<cards).map { k in
            if k < slow { return Card(at: start + Double(k) * gap, count: k + 1, isSlow: true) }
            if k == cards - 1 { return Card(at: fastStart + riffle + 0.2, count: words, isSlow: true) }
            let share = Double(k - slow + 1) / Double(fast + 1)
            let count = slow + Int((share * Double(words - 1 - slow)).rounded())
            return Card(at: fastStart + Double(k - slow) * riffle / Double(fast), count: count, isSlow: false)
        }
    }

    /// The count at `elapsed` seconds: it rises between two landings and reaches each card's count as it lands.
    static func count(at elapsed: Double, in plan: [Card]) -> Int {
        guard let last = plan.last else { return 0 }
        guard elapsed < last.at else { return last.count }
        guard let next = plan.firstIndex(where: { $0.at > elapsed }) else { return last.count }
        let from = next == 0 ? (at: start - 0.3, count: 0) : (at: plan[next - 1].at, count: plan[next - 1].count)
        let to = plan[next]
        guard elapsed > from.at else { return from.count }
        return from.count + Int(Double(to.count - from.count) * (elapsed - from.at) / (to.at - from.at))
    }
}

/// The hero number, stepping with the cards: 0 until the page opens, the total at once with reduced motion.
private struct YearPileCount: View {
    let plan: [YearPile.Card]
    let total: Int
    let startedAt: Date?
    let showsTotal: Bool
    @State private var isDone = false

    var body: some View {
        TimelineView(.animation(paused: showsTotal || startedAt == nil || isDone)) { context in
            let elapsed = showsTotal || isDone ? .infinity : startedAt.map { context.date.timeIntervalSince($0) } ?? 0
            YearCountUp(value: Double(YearPile.count(at: elapsed, in: plan)), target: Double(total))
                // Driven by time only: the page's entrance spring would otherwise interpolate it, overshooting below 0.
                .transaction { $0.animation = nil }
        }
        .task(id: startedAt) {
            guard let startedAt, let last = plan.last else { return }
            try? await Task.sleep(for: .seconds(max(0, last.at - Date.now.timeIntervalSince(startedAt))))
            isDone = true
        }
    }
}

private struct YearCardPile: View {
    let plan: [YearPile.Card]
    let lemmas: [String]
    let isShown: Bool

    static let card = CGSize(width: 264, height: 156)
    static let step: CGFloat = 2.5
    private static let tilts: [Double] = [-3, 2.5, -1.5, 3.5, -2, 1]

    var body: some View {
        ZStack(alignment: .bottom) {
            ForEach(Array(plan.enumerated()), id: \.offset) { index, card in
                YearPileCard(lemma: lemmas.isEmpty ? "" : lemmas[index % lemmas.count], card: card, isShown: isShown,
                             tilt: index == plan.count - 1 ? 0 : Self.tilts[index % Self.tilts.count])
                    .offset(y: -CGFloat(index) * Self.step)
            }
        }
        .frame(width: Self.card.width, height: Self.card.height + Spacing.l + CGFloat(plan.count) * Self.step, alignment: .bottom)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

/// One review card (white, Green edge, like the review part's art) dealt onto the pile and left there.
private struct YearPileCard: View {
    let lemma: String
    let card: YearPile.Card
    let isShown: Bool
    let tilt: Double
    @State private var hasLanded = false
    @Environment(\.motion) private var motion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radii.card, style: .continuous)
        let down = hasLanded || motion.reduceMotion
        VStack(spacing: 0) {
            Capsule().fill(Color.green400).frame(height: 6).padding(.horizontal, Spacing.l)
            Spacer(minLength: 0)
            Text(verbatim: lemma)
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(Color.green700)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, Spacing.m)
            Spacer(minLength: 0)
            Capsule().fill(Color.green200).frame(width: 84, height: 8)
        }
        .padding(.vertical, Spacing.l)
        .frame(width: YearCardPile.card.width, height: YearCardPile.card.height)
        .background(Color.surface, in: shape)
        .overlay(shape.strokeBorder(Color.stroke, lineWidth: Borders.card))
        .background(Color.green400, in: shape.offset(y: 6))
        .rotationEffect(.degrees(down ? tilt : -24))
        .offset(x: down ? 0 : 70, y: down ? 0 : -260)
        .opacity(down ? 1 : 0)
        .task(id: isShown) {
            guard isShown, !motion.reduceMotion, !hasLanded else { return }
            let duration = card.isSlow ? 0.6 : 0.26
            try? await Task.sleep(for: .seconds(max(0, card.at - duration * 0.8)))
            motion.perform(card.isSlow ? MotionTokens.yearDeal : MotionTokens.yearRiffle) { hasLanded = true }
        }
    }
}

// MARK: - Rhythm

struct YearRhythmPage: View {
    let review: YearReview
    @State private var isShown = false
    @Environment(\.soundEffects) private var sounds
    @Environment(\.motion) private var motion

    private var postmarkDelay: Double { 0.6 + Double(review.weeksStudied) * MotionTokens.yearStampStagger + 0.3 }

    var body: some View {
        YearPage(ground: .white) {
            YearEyebrow(text: "Rhythm", isShown: isShown)
            Text("Days you studied")
                .font(Typography.sectionTitle)
                .padding(.top, Spacing.l)
                .yearReveal(isShown, after: 0.1)
            YearHero(value: review.studyDays, isShown: isShown, delay: 0.15)
                .padding(.top, Spacing.xs)
                .yearReveal(isShown, after: 0.15)
            HStack(spacing: Spacing.xs) {
                Text("\(review.sessions) sessions")
                if let goal = review.goalWeeks, goal.reached > 0 {
                    Text(verbatim: "·")
                    Text("Weeks on goal: \(goal.reached)/\(goal.total)")
                }
            }
            .font(Typography.body)
            .foregroundStyle(Color.bodyInk)
            .padding(.top, Spacing.xs)
            .yearReveal(isShown, after: 0.4)
            Text("Each stamp is a week you studied")
                .font(Typography.micro.weight(.semibold))
                .foregroundStyle(Color.mutedInk)
                .padding(.top, Spacing.l)
                .yearReveal(isShown, after: 0.5)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(34), spacing: Spacing.xs), count: 8), alignment: .leading,
                      spacing: Spacing.xs) {
                ForEach(0..<review.weeksStudied, id: \.self) { week in
                    YearWeekStamp(width: 34)
                        .yearReveal(isShown, after: 0.6 + Double(week) * MotionTokens.yearStampStagger, .pop)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if let goal = review.goalWeeks, goal.reached > 0 {
                    Postmark(word: Text("\(goal.reached) weeks"), ink: .green600, textInk: .green700,
                             accessibilityText: Text("Weeks on goal: \(goal.reached)/\(goal.total)"))
                        .offset(x: Spacing.s, y: Spacing.xl)
                        .yearSlam(isShown, after: postmarkDelay)
                }
            }
            .padding(.top, Spacing.s)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(review.weeksStudied) weeks with study"))
            Spacer(minLength: Spacing.m)
            if let busiest = review.busiestDay {
                HStack(spacing: Spacing.s) {
                    IconBadge(systemImage: "calendar", tone: .accent)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text("Busiest day")
                            .font(Typography.micro)
                            .foregroundStyle(Color.mutedInk)
                        (Text(verbatim: YearDay.weekdayAndDay(busiest.date))
                            + Text(verbatim: " · ") + Text("\(busiest.sessions) sessions"))
                            .font(Typography.body.weight(.bold))
                    }
                    Spacer(minLength: 0)
                }
                .padding(Spacing.m)
                .cardSurface()
                .yearReveal(isShown, after: postmarkDelay + 0.4)
            }
        }
        .onAppear { isShown = true }
        .task {
            guard !motion.reduceMotion, review.goalWeeks?.reached ?? 0 > 0 else { return }
            try? await Task.sleep(for: .seconds(postmarkDelay))
            sounds.playCue("challenge_piece")
        }
    }
}

/// One week with study: the weekly stamp's paper and sprig, without a day.
struct YearWeekStamp: View {
    let width: CGFloat

    var body: some View {
        let unit = width / 56
        ZStack {
            YearPerforatedShape(toothRadius: width * 0.045).fill(Color.blue200)
            Rectangle().fill(Color.blue700).padding(6 * unit)
            SprigShape().fill(Color.blue200).offset(y: 7.5 * unit)
        }
        .frame(width: width, height: width * 66 / 56)
        .accessibilityHidden(true)
    }
}

extension View {
    /// The postmark's arrival: from large and turned to its place, with a bounce.
    func yearSlam(_ isShown: Bool, after delay: Double) -> some View {
        modifier(YearSlam(isShown: isShown, delay: delay))
    }
}

private struct YearSlam: ViewModifier {
    let isShown: Bool
    let delay: Double
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        let shown = isShown || motion.reduceMotion
        content
            .scaleEffect(shown ? 1 : 2.4)
            .rotationEffect(.degrees(shown ? 0 : -22))
            .opacity(shown ? 1 : 0)
            .animation(motion.travel(MotionTokens.yearSlam.delay(delay)), value: isShown)
    }
}

// MARK: - Time of day

struct YearTimePage: View {
    let review: YearReview
    @State private var isShown = false
    @Environment(\.motion) private var motion

    var body: some View {
        YearPage(ground: .blue50) {
            YearEyebrow(text: "Study time", color: .blue700, isShown: isShown)
            if let main = review.mainDayPart {
                title(main.part)
                    .font(Typography.sheetTitle)
                    .tracking(Typography.sheetTracking)
                    .padding(.top, Spacing.l)
                    .yearReveal(isShown, after: 0.15)
                dial(main)
                    .frame(width: 320, height: 320)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.m)
                if let hour = review.busiestHour {
                    Text("Most sessions start at \(YearDay.hour(hour))")
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                        .padding(.top, Spacing.m)
                        .yearReveal(isShown, after: 2.4)
                }
            }
        }
        .onAppear { isShown = true }
    }

    private func title(_ part: YearReview.DayPart) -> Text {
        switch part {
        case .morning: Text("You mostly study in the morning")
        case .afternoon: Text("You mostly study in the afternoon")
        case .evening: Text("You mostly study in the evening")
        case .night: Text("You mostly study late at night")
        }
    }

    /// Midnight at the top, one bar per hour; the main part of the day in Blue 500.
    private func dial(_ main: (part: YearReview.DayPart, share: Double)) -> some View {
        let most = max(1, review.sessionsByHour.max() ?? 1)
        return ZStack {
            Circle()
                .stroke(Color.blue100, style: StrokeStyle(lineWidth: 2, dash: [2, 6]))
                .frame(width: 276, height: 276)
            ForEach(0..<24, id: \.self) { hour in
                let sessions = review.sessionsByHour[hour]
                if sessions > 0 {
                    let length = 8 + 58 * CGFloat(sessions) / CGFloat(most)
                    Capsule()
                        .fill(main.part.hours.contains(hour) ? Color.blue500 : .blue200)
                        .frame(width: 9, height: length)
                        .yearReveal(isShown, after: 0.3 + Double(hour) * 0.045, .grow)
                        .offset(y: -(62 + length / 2))
                        .rotationEffect(.degrees(Double(hour) * 15))
                }
            }
            ForEach([0, 6, 12, 18], id: \.self) { hour in
                Text(verbatim: "\(hour)h")
                    .font(Typography.caption.weight(.semibold))
                    .foregroundStyle(Color.mutedInk)
                    .offset(x: 150 * sin(Double(hour) * .pi / 12), y: -150 * cos(Double(hour) * .pi / 12))
            }
            Circle()
                .fill(Color.sun500)
                .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                .frame(width: 16, height: 16)
                .offset(y: -138)
                .rotationEffect(.degrees(isShown || motion.reduceMotion ? Double(review.busiestHour ?? 0) * 15 : 0))
                .animation(motion.travel(.timingCurve(0.4, 0, 0.2, 1, duration: 1.6).delay(1.5)), value: isShown)
            VStack(spacing: Spacing.xxs) {
                Text(main.share, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 40, weight: .heavy))
                    .foregroundStyle(Color.blue700)
                Text(verbatim: "\(main.part.hours.first ?? 0)–\((main.part.hours.last ?? 0) + 1)h")
                    .font(Typography.micro)
                    .foregroundStyle(Color.bodyInk)
            }
            .yearReveal(isShown, after: 1.2, .fade)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title(main.part))
        .accessibilityValue(Text(main.share, format: .percent.precision(.fractionLength(0))))
    }
}

// MARK: - Speaking

struct YearSpeakingPage: View {
    let review: YearReview
    @State private var isShown = false
    @State private var isCountingScore = false
    @State private var isBreathing = false
    @Environment(\.motion) private var motion

    var body: some View {
        if let speaking = review.speaking {
            YearPage(ground: .green50) {
                YearEyebrow(text: "Speaking", color: .green800, isShown: isShown)
                ZStack {
                    ForEach(0..<2, id: \.self) { ring in
                        Circle()
                            .fill(Color.green200)
                            .scaleEffect(isBreathing ? 1.6 : 0.8)
                            .opacity(isBreathing ? 0 : 0.7)
                            .animation(motion.travel(.easeOut(duration: 2).repeatForever(autoreverses: false).delay(Double(ring))),
                                       value: isBreathing)
                    }
                    Circle().fill(Color.white).frame(width: 124, height: 124)
                    IllustrationImage(art: .speaking).frame(width: 84, height: 84)
                }
                .frame(width: 140, height: 140)
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.l)
                .yearReveal(isShown, after: 0.1, .pop)
                Text("Words you practised aloud")
                    .font(Typography.sectionTitle)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.l)
                    .yearReveal(isShown, after: 0.5)
                YearHero(value: speaking.words, isShown: isShown, delay: 0.6, color: .green700, size: 72, alignment: .center)
                    .frame(maxWidth: .infinity)
                    .yearReveal(isShown, after: 0.6)
                if speaking.fluent > 0 {
                Label { Text("\(speaking.fluent) spoken fluently") } icon: { Image(systemName: "checkmark") }
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.green800)
                    .padding(.horizontal, Spacing.s)
                    .frame(minHeight: 32)
                    .background(Color.white, in: Capsule())
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.s)
                    .yearReveal(isShown, after: 1.3)
                }
                Spacer(minLength: Spacing.m)
                if let best = speaking.best {
                    HStack(spacing: Spacing.m) {
                        ZStack {
                            Circle().stroke(Color.ink100, lineWidth: 6)
                            Circle()
                                .trim(from: 0, to: isCountingScore || motion.reduceMotion ? CGFloat(best.score) / 100 : 0)
                                .stroke(Color.green500, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            YearCountUp(value: isCountingScore || motion.reduceMotion ? Double(best.score) : 0, target: Double(best.score), alignment: .center)
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundStyle(Color.green700)
                        }
                        .frame(width: 58, height: 58)
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Text("Your best score")
                                .font(Typography.micro)
                                .foregroundStyle(Color.mutedInk)
                            Text(verbatim: best.lemma)
                                .font(Typography.statSmall)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(Spacing.m)
                    .cardSurface()
                    .accessibilityElement(children: .combine)
                    .yearReveal(isShown, after: 1.7)
                }
            }
            .onAppear {
                isShown = true
                isBreathing = true
            }
            .task { await yearCount(after: 1.7, motion: motion) { isCountingScore = true } }
        }
    }
}

// MARK: - Effort

struct YearEffortPage: View {
    let review: YearReview
    @State private var isShown = false

    var body: some View {
        if let effort = review.effort {
            YearPage(ground: .sun400, foreground: .sun900) {
                YearEyebrow(text: "Effort", color: .sun900.opacity(0.7), isShown: isShown)
                Text("LP earned this year")
                    .font(Typography.sectionTitle)
                    .padding(.top, Spacing.l)
                    .yearReveal(isShown, after: 0.15)
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                    YearHero(value: effort.lp, isShown: isShown, color: .sun900, size: 84)
                    Text(verbatim: "LP")
                        .font(.system(size: 28, weight: .heavy))
                }
                .padding(.top, Spacing.xs)
                .yearReveal(isShown, after: 0.3)
                if let week = effort.bestWeekStart, let lp = effort.bestWeekLP {
                    Text("Best week: \(YearDay.short(week)) · \(lp) LP")
                        .font(Typography.body)
                        .foregroundStyle(Color.sun900.opacity(0.8))
                        .padding(.top, Spacing.xs)
                        .yearReveal(isShown, after: 1)
                }
                Spacer(minLength: Spacing.m)
                VStack(spacing: Spacing.s) {
                    if let level = effort.tierLevel, level > 0 {
                        card(caption: Text("New Tier this year"), value: Text((effort.tierKey ?? .unknown).name)) {
                            IllustrationImage(art: .tierBadge(level: level, key: effort.tierKey))
                                .frame(width: 64, height: 64)
                                .yearReveal(isShown, after: 1.6, .pop)
                        }
                        .yearReveal(isShown, after: 1.4)
                    }
                    if let rank = effort.rank {
                        card(caption: Text("Best weekly rank · \(YearDay.short(rank.weekStart))"),
                             value: Text("Rank \(rank.rank) of \(rank.listed)")) {
                            IllustrationImage(art: .trophy).frame(width: 56, height: 56).frame(width: 64, height: 64)
                        }
                        .yearReveal(isShown, after: 1.9)
                    }
                }
            }
            .onAppear { isShown = true }
        }
    }

    private func card<Art: View>(caption: Text, value: Text, @ViewBuilder art: () -> Art) -> some View {
        HStack(spacing: Spacing.m) {
            art()
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                caption
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
                value
                    .font(Typography.statSmall)
                    .foregroundStyle(Color.ink)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.m)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Puzzle

struct YearPuzzlePage: View {
    let review: YearReview
    @State private var isShown = false
    @Environment(\.motion) private var motion

    var body: some View {
        if let puzzle = review.puzzle {
            YearPage(ground: .galleryWall) {
                YearEyebrow(text: "Puzzle", isShown: isShown)
                // Nothing finished yet: the pieces are the number, and no empty wall.
                Text(puzzle.completed > 0 ? LocalizedStringKey("Pictures completed this year") : LocalizedStringKey("Pieces placed this year"))
                    .font(Typography.sectionTitle)
                    .padding(.top, Spacing.l)
                    .yearReveal(isShown, after: 0.1)
                YearHero(value: puzzle.completed > 0 ? puzzle.completed : puzzle.pieces, isShown: isShown, delay: 0.15, size: 72)
                    .yearReveal(isShown, after: 0.15)
                if puzzle.completed > 0 {
                    Text("\(puzzle.pieces) pieces placed")
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                        .yearReveal(isShown, after: 0.3)
                }
                if !puzzle.pictures.isEmpty {
                    gallery(puzzle.pictures)
                        .padding(.top, Spacing.l)
                        .accessibilityHidden(true)
                }
            }
            .onAppear { isShown = true }
        }
    }

    /// Every picture of the year, each on its nail: a year's set is about 12, so they all hang. Four a row for one set,
    /// six for the rare year that finishes more, so the wall keeps its height.
    private func gallery(_ pictures: [PuzzleArt]) -> some View {
        GeometryReader { geometry in
            let (columns, cell) = Self.layout(count: pictures.count, in: geometry.size)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell), spacing: Spacing.s), count: columns),
                      alignment: .leading, spacing: Spacing.m) {
                ForEach(Array(pictures.enumerated()), id: \.offset) { index, art in
                    frame(art, side: max(16, cell - 20))
                        .rotationEffect(.degrees(isShown || motion.reduceMotion ? 0 : -14), anchor: .top)
                        .offset(y: isShown || motion.reduceMotion ? 0 : -140)
                        .opacity(isShown || motion.reduceMotion ? 1 : 0)
                        .animation(motion.travel(MotionTokens.yearHang.delay(0.4 + Double(index) * 0.12)), value: isShown)
                }
            }
        }
    }

    /// The fewest columns (2–6) whose rows still fit the wall: the pictures as large as the space allows.
    private static func layout(count: Int, in size: CGSize) -> (columns: Int, cell: CGFloat) {
        let nail: CGFloat = 8 + Spacing.xxs
        for columns in 2...6 {
            let cell = (size.width - Spacing.s * CGFloat(columns - 1)) / CGFloat(columns)
            let rows = (count + columns - 1) / columns
            let height = CGFloat(rows) * (cell + nail) + CGFloat(max(0, rows - 1)) * Spacing.m
            if height <= size.height { return (columns, cell) }
        }
        return (6, (size.width - Spacing.s * 5) / 6)
    }

    /// A small gallery frame on a nail: the moulding and mat of the gallery wall, at thumbnail size.
    private func frame(_ art: PuzzleArt, side: CGFloat) -> some View {
        VStack(spacing: Spacing.xxs) {
            Circle().fill(Color.ink700).frame(width: 8, height: 8)
            PuzzlePainting(art: art, side: side)
                .padding(6)
                .background(Color.galleryMat)
                .padding(4)
                .background(LinearGradient(colors: [.galleryMouldingTop, .galleryMoulding, .galleryMouldingBottom],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: .galleryShadow.opacity(0.4), radius: 8, y: 8)
                // Flattened once, with room for the shadow: twelve live shadows and image scales swinging at once dropped frames.
                .padding(Self.shadowRoom)
                .drawingGroup()
                .padding(-Self.shadowRoom)
        }
    }

    private static let shadowRoom: CGFloat = 20
}
