import Photos
import SwiftUI

// The year's stamp set (design/ui-design-mockup/ui-mockup.html 11.12): the share image, and the album's picture of a year.

/// A stamp's punched outline at any size: half-round holes of `toothRadius`, equally spaced, a whole tooth at each corner.
struct YearPerforatedShape: Shape {
    let toothRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let radius = toothRadius
        let corners = [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                       CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)]
        var path = Path()
        path.move(to: corners[0])
        for side in 0..<4 {
            let start = corners[side], end = corners[(side + 1) % 4]
            let length = abs(end.x - start.x) + abs(end.y - start.y)
            let holes = max(3, Int((length / (radius * 4.4)).rounded()))
            let tooth = (length - CGFloat(holes) * 2 * radius) / CGFloat(holes + 1)
            let heading = Double(side) * 90
            for hole in 0..<holes {
                let along = (tooth + radius + CGFloat(hole) * (tooth + 2 * radius)) / length
                let center = CGPoint(x: start.x + (end.x - start.x) * along, y: start.y + (end.y - start.y) * along)
                path.addArc(center: center, radius: radius, startAngle: .degrees(heading + 180), endAngle: .degrees(heading), clockwise: true)
            }
            path.addLine(to: end)
        }
        path.closeSubpath()
        return path
    }
}

/// The big stamp: the year's own words woven into the ground (rows for 2027, rings for 2028), the new words in the middle,
/// "2027" as its value in the corner. Every learner's stamp differs because the weave is theirs.
struct YearBigStamp: View {
    let review: YearReview
    let width: CGFloat

    private var height: CGFloat { width / review.edition.bigStampAspect }
    private var margin: CGFloat { width * 0.04 }

    var body: some View {
        ZStack {
            YearPerforatedShape(toothRadius: width * 0.017).fill(Color.white)
            // The weave is an overlay: its rows are wider than the stamp and must not size it.
            Rectangle()
                .fill(review.edition.stampPanel)
                .frame(width: width - 2 * margin, height: height - 2 * margin)
                .overlay(alignment: .topLeading) {
                    switch review.edition.weave {
                    case .rows: rows
                    case .rings: rings
                    }
                }
                .overlay {
                    Rectangle().strokeBorder(.white.opacity(0.6), lineWidth: 1).padding(4)
                    Rectangle().strokeBorder(.white.opacity(0.3), lineWidth: 0.6).padding(7)
                }
                .clipped()
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    Text(verbatim: "SYLL")
                        .font(.system(size: width * 0.046, weight: .heavy))
                        .tracking(1.6)
                    Spacer()
                    Text(verbatim: String(review.year))
                        .font(.system(size: width * 0.077, weight: .heavy))
                }
                Spacer(minLength: 0)
                VStack(spacing: 2) {
                    Text(verbatim: review.newWords.formatted(.number.locale(AppLanguage.active.locale)))
                        .font(.system(size: width * (review.edition.weave == .rings ? 0.17 : 0.27), weight: .heavy))
                        .tracking(-1.5)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text("New words")
                        .font(.system(size: width * 0.066, weight: .bold))
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(margin + 7)
        }
        .frame(width: width, height: height)
        .compositingGroup()
        .shadow(color: .galleryShadow.opacity(0.3), radius: 1.5, y: 1)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// Rows of the year's words; the comeback word and the first word lit in white.
    private var rows: some View {
        let lemmas: [String] = review.lemmas.isEmpty ? ["syll"] : review.lemmas
        let lit: [String] = [review.comeback?.lemma, review.first?.lemma].compactMap { $0 }
        let lineHeight: CGFloat = width * 0.056
        let count: Int = Int(height / lineHeight) + 1
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<count, id: \.self) { row in
                let rowLit: String? = litWord(row: row, count: count, lit: lit)
                let shift: CGFloat = -CGFloat(row % 3) * width * 0.07
                Self.weaveLine(Self.weaveWords(lemmas, row: row, lit: rowLit), lit: rowLit)
                    .font(.system(size: width * 0.043, weight: .bold))
                    .foregroundStyle(review.edition.stampWeave.opacity(0.5))
                    .lineLimit(1)
                    .fixedSize()
                    .offset(x: shift)
                    .frame(height: lineHeight)
            }
        }
        .frame(width: width - 2 * margin, height: height - 2 * margin, alignment: .topLeading)
        .overlay {
            RadialGradient(colors: [review.edition.stampPanel.opacity(0.95), review.edition.stampPanel.opacity(0.5), .clear],
                           center: .center, startRadius: 0, endRadius: width * 0.5)
        }
    }

    /// The comeback word lights the fifth row, the first word a row near the bottom.
    private func litWord(row: Int, count: Int, lit: [String]) -> String? {
        if row == 4 { return lit.last }
        if row == count - 6 { return lit.first }
        return nil
    }

    /// Nine of the year's words for one row; a lit word takes the second place.
    private static func weaveWords(_ lemmas: [String], row: Int, lit: String?) -> [String] {
        var words: [String] = (0..<9).map { lemmas[(row * 7 + $0 * 3) % lemmas.count] }
        if let lit { words[1] = lit }
        return words
    }

    /// One row of the weave: the words joined by " · ", the lit word in white.
    private static func weaveLine(_ words: [String], lit: String?) -> Text {
        var line = Text(verbatim: "")
        for (index, word) in words.enumerated() {
            if index > 0 {
                line = line + Text(verbatim: " · ")
            }
            let piece: Text = word == lit ? Text(verbatim: word).foregroundColor(.white) : Text(verbatim: word)
            line = line + piece
        }
        return line
    }

    private var rings: some View {
        ZStack {
            YearWordRings(lemmas: review.lemmas, color: review.edition.stampWeave.opacity(0.55), fontSize: max(4, width / 22),
                          firstRadius: width * 0.26, step: width * 0.0625, rings: 9)
            Circle()
                .fill(review.edition.stampPanel)
                .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 1))
                .frame(width: width * 0.454, height: width * 0.454)
        }
        .frame(width: width - 2 * margin, height: height - 2 * margin)
    }
}

/// A small stamp of the set: one figure, its caption, and an engraved one-colour vignette cropped by the frame.
struct YearSmallStamp: View {
    enum Vignette { case sprig, symbol(String) }

    let paper: Color
    let panel: Color
    let ink: Color
    let value: String
    let caption: LocalizedStringKey
    let vignette: Vignette
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            YearPerforatedShape(toothRadius: 2.6).fill(paper)
            ZStack(alignment: .bottomTrailing) {
                panel
                engraving
                    .foregroundStyle(ink.opacity(0.3))
                    .frame(width: height * 0.95, height: height * 0.95)
                    .offset(x: height * 0.18, y: height * 0.12)
                Rectangle().strokeBorder(ink.opacity(0.45), lineWidth: 0.8).padding(3)
            }
            .clipped()
            .padding(5)
            VStack(alignment: .leading, spacing: 2) {
                // A topic name may be long: two lines, then smaller, never cut.
                Text(verbatim: value)
                    .font(.system(size: 16, weight: .heavy))
                    .lineLimit(2)
                    .minimumScaleFactor(0.55)
                Text(caption)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.6)
                    .textCase(.uppercase)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .opacity(0.85)
            }
            .foregroundStyle(ink)
            .padding(.leading, 13)
            .padding(.trailing, height * 0.5)
        }
        .frame(width: width, height: height)
        .compositingGroup()
        .shadow(color: .galleryShadow.opacity(0.3), radius: 1.5, y: 1)
    }

    @ViewBuilder
    private var engraving: some View {
        switch vignette {
        case .sprig:
            SprigShape().aspectRatio(56 / 66, contentMode: .fit)
        case .symbol(let name):
            Image(systemName: name).resizable().scaledToFit().fontWeight(.light)
        }
    }
}

enum YearStampSetFormat: Hashable {
    case story, square

    var size: CGSize {
        switch self {
        case .story: CGSize(width: 252, height: 448)
        case .square: CGSize(width: 300, height: 300)
        }
    }
}

/// The whole set on its album page. `isShown` false lays nothing down yet; the page strikes the stamps in turn.
struct YearStampSetCard: View {
    let review: YearReview
    let format: YearStampSetFormat
    var isShown = true

    private struct Small: Identifiable {
        let id: Int
        let paper: Color, panel: Color, ink: Color
        let value: String
        let caption: LocalizedStringKey
        let vignette: YearSmallStamp.Vignette
    }

    private var locale: Locale { AppLanguage.active.locale }

    /// One small stamp per page the year has, in a fixed order; the comeback word comes last and lies wide.
    private var smalls: [Small] {
        var stamps = [Small(id: 0, paper: .ink300, panel: .ink800, ink: .white, value: review.studyDays.formatted(.number.locale(locale)),
                            caption: "Study days", vignette: .sprig)]
        if let topic = review.topics.first {
            let ink: Color = topic.color.isLight ? .ink900 : .white
            stamps.append(Small(id: 1, paper: .white, panel: topic.color, ink: ink, value: topic.title, caption: "Top topic",
                                vignette: .symbol(topic.systemImage)))
        }
        if let speaking = review.speaking, speaking.words > 0 {
            stamps.append(Small(id: 2, paper: .blue200, panel: .blue600, ink: .white, value: speaking.words.formatted(.number.locale(locale)),
                                caption: "Words spoken", vignette: .symbol("mic")))
        }
        // A figure of 0 is no stamp: no data, nothing shown.
        if let puzzle = review.puzzle, puzzle.completed > 0 {
            stamps.append(Small(id: 3, paper: .sun200, panel: .sun500, ink: .sun900, value: puzzle.completed.formatted(.number.locale(locale)),
                                caption: "Pictures", vignette: .symbol("puzzlepiece")))
        }
        return stamps
    }

    private var comeback: Small? {
        review.comeback.map {
            Small(id: 4, paper: .green200, panel: .green700, ink: .white, value: $0.lemma, caption: "Comeback word",
                  vignette: .symbol("arrow.counterclockwise"))
        }
    }

    var body: some View {
        let size = format.size
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.xs) {
                Image("LaunchSyllieV2").resizable().scaledToFit().frame(width: 28)
                // The period travels with the image: a shared set says what it counts.
                VStack(alignment: .leading, spacing: 0) {
                    Text("Syll · \(String(review.year)) stamp set")
                        .font(.system(size: 10.5, weight: .heavy))
                        .tracking(1)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.ink800)
                    Text(verbatim: YearDay.period(review.period))
                        .font(.system(size: 10, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.ink500)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            .frame(height: 28)
            switch format {
            case .story: story
            case .square: square
            }
        }
        .padding(Spacing.m)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .background { paper }
        .clipShape(RoundedRectangle(cornerRadius: Radii.tile, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Syll · \(String(review.year)) stamp set") + Text(verbatim: ", \(YearDay.period(review.period))"))
    }

    private var story: some View {
        let rows = Int((Double(smalls.count) / 2).rounded(.up))
        let smallArea = CGFloat(rows) * 52 + CGFloat(max(0, rows - 1)) * 8 + (comeback == nil ? 0 : 52)
        let bigHeight = min(review.edition.weave == .rings ? 196 : 250, 416 - 40 - Spacing.s - smallArea)
        let bigWidth = min(196, bigHeight * review.edition.bigStampAspect)
        return VStack(spacing: Spacing.s) {
            big(width: bigWidth)
            LazyVGrid(columns: [GridItem(.fixed(104), spacing: Spacing.s), GridItem(.fixed(104))], spacing: Spacing.xs) {
                ForEach(Array(smalls.enumerated()), id: \.element.id) { index, stamp in
                    small(stamp, width: 104, height: 52, index: index)
                }
            }
            if let comeback {
                small(comeback, width: 216, height: 44, index: smalls.count)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var square: some View {
        let column = Array((smalls.prefix(2) + (comeback.map { [$0] } ?? Array(smalls.dropFirst(2).prefix(1)))).prefix(3))
        return HStack(alignment: .top, spacing: Spacing.s) {
            big(width: 150)
            VStack(spacing: Spacing.xs) {
                ForEach(Array(column.enumerated()), id: \.element.id) { index, stamp in
                    small(stamp, width: 104, height: 60, index: index)
                }
            }
        }
    }

    private func big(width: CGFloat) -> some View {
        YearBigStamp(review: review, width: width)
            .rotationEffect(review.edition.stampTilt)
            .yearStamp(isShown, after: 0.25)
            .overlay(alignment: review.edition == .y2027 ? .bottomLeading : .topTrailing) {
                Postmark(word: Text(verbatim: String(review.year)), ink: review.edition.postmarkInk, textInk: review.edition.postmarkInk,
                         accessibilityText: Text(verbatim: String(review.year)))
                    .rotationEffect(review.edition == .y2027 ? .zero : .degrees(26))
                    .offset(x: review.edition == .y2027 ? -30 : 34, y: review.edition == .y2027 ? 26 : -20)
                    .yearSlam(isShown, after: 1.0 + Double(smalls.count + 1) * 0.2 + 0.25)
            }
    }

    private func small(_ stamp: Small, width: CGFloat, height: CGFloat, index: Int) -> some View {
        YearSmallStamp(paper: stamp.paper, panel: stamp.panel, ink: stamp.ink, value: stamp.value, caption: stamp.caption,
                       vignette: stamp.vignette, width: width, height: height)
            .rotationEffect(.degrees([-3, 2, 2, -2, 1][index % 5]))
            .yearStamp(isShown, after: 1.0 + Double(index) * 0.2)
    }

    @ViewBuilder
    private var paper: some View {
        let ground = review.edition.paperColor
        switch review.edition.paper {
        case .ruled:
            ground.overlay {
                Canvas { context, size in
                    for y in stride(from: CGFloat(27), to: size.height, by: 28) {
                        context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.galleryShadow.opacity(0.05)))
                    }
                }
            }
        case .dotted:
            ground.overlay {
                Canvas { context, size in
                    for x in stride(from: CGFloat(6), to: size.width, by: 12) {
                        for y in stride(from: CGFloat(6), to: size.height, by: 12) {
                            context.fill(Path(ellipseIn: CGRect(x: x - 1.1, y: y - 1.1, width: 2.2, height: 2.2)), with: .color(.ink200))
                        }
                    }
                }
            }
        }
    }
}

extension View {
    /// A stamp struck onto the page: from large and turned, onto its place.
    func yearStamp(_ isShown: Bool, after delay: Double) -> some View {
        modifier(YearStampStrike(isShown: isShown, delay: delay))
    }
}

private struct YearStampStrike: ViewModifier {
    let isShown: Bool
    let delay: Double
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        let shown = isShown || motion.reduceMotion
        content
            .scaleEffect(shown ? 1 : 1.9)
            .rotationEffect(.degrees(shown ? 0 : -14))
            .opacity(shown ? 1 : 0)
            .animation(motion.travel(MotionTokens.yearStamp.delay(delay)), value: isShown)
    }
}

private extension Color {
    /// Dark ink on light topic colours (yellow, light green), white on the rest.
    var isLight: Bool {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return 0.299 * red + 0.587 * green + 0.114 * blue > 0.62
    }
}

// MARK: - Share page

struct YearSharePage: View {
    let review: YearReview
    @State private var format = YearStampSetFormat.story
    @State private var isShown = false
    @State private var image: UIImage?
    @State private var savedFormats: Set<YearStampSetFormat> = []
    @State private var couldNotSave = false

    var body: some View {
        YearPage(ground: review.edition == .y2027 ? .blue50 : .green50) {
            Text("Your \(String(review.year)) stamp set")
                .font(Typography.sheetTitle)
                .tracking(Typography.sheetTracking)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .yearReveal(isShown, after: 0.1)
            YearStampSetCard(review: review, format: format, isShown: isShown)
                .id(format)
                .shadow(color: .galleryShadow.opacity(0.45), radius: 15, y: 12)
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s)
            SegmentedControl(options: [(value: YearStampSetFormat.story, title: "Story"), (value: .square, title: "Square")],
                             selection: $format)
                .frame(width: 220)
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s)
            Spacer(minLength: Spacing.s)
            if couldNotSave {
                Text("The image couldn’t be saved. Check photo access for Syll in the Settings app.")
                    .font(Typography.secondary)
                    .foregroundStyle(Color.errorInk)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, Spacing.s)
            }
            VStack(spacing: Spacing.s) {
                if let image {
                    ShareLink(item: Image(uiImage: image),
                              preview: SharePreview(Text("Your \(String(review.year)) stamp set"), image: Image(uiImage: image))) {
                        ActionButtonLabel(title: "Share", systemImage: "square.and.arrow.up", iconLeading: true)
                    }
                    .buttonStyle(ActionButtonStyle(kind: .app))
                }
                let isSaved = savedFormats.contains(format)
                SecondaryButton(title: isSaved ? "Image saved" : "Save image",
                                systemImage: isSaved ? "checkmark" : "square.and.arrow.down", kind: .outline) {
                    Task { await save() }
                }
                .disabled(isSaved || image == nil)
            }
            .yearReveal(isShown, after: 2.2, .fade)
        }
        .onAppear {
            isShown = true
            render()
        }
        .onChange(of: format) { render() }
    }

    private func render() {
        image = YearStampSetCard.render(review: review, format: format)
    }

    private func save() async {
        guard let image else { return }
        do {
            try await YearStampSetCard.save(image)
            savedFormats.insert(format)
            couldNotSave = false
        } catch {
            couldNotSave = true
        }
    }
}

extension YearStampSetCard {
    /// The exported image is the end state, at 3×, in the app's language.
    @MainActor
    static func render(review: YearReview, format: YearStampSetFormat) -> UIImage? {
        let renderer = ImageRenderer(content: YearStampSetCard(review: review, format: format)
            .environment(\.locale, AppLanguage.active.locale)
            .environment(\.layoutDirection, AppLanguage.active.layoutDirection))
        renderer.scale = 3
        return renderer.uiImage
    }

    static func save(_ image: UIImage) async throws {
        try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAsset(from: image) }
    }
}
