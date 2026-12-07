import SwiftUI

/// Opens each daily part (review, new words, new meanings) with the same frame: what was just finished, the part's
/// name, one sentence, its Spot and its words, never their meanings (design/DESIGN_SYSTEM.md 6.1).
/// Sits in the flow, which draws the header above it.
struct PartOpeningView: View {
    let opening: PartOpening
    let onStart: () -> Void
    /// Global y of the last word's end and of the pinned bar's top: words run under the bar while the first is lower.
    @State private var wordsBottom: CGFloat = 0
    @State private var barTop: CGFloat = .infinity
    @State private var hasAppeared = false
    @Environment(\.motion) private var motion

    private static let artSize: CGFloat = 136
    private static let tileMinHeight: CGFloat = 56
    private static let fadeHeight: CGFloat = 56

    private var hidesWordsBelow: Bool { wordsBottom > barTop }
    private var kind: SessionPart.Kind { opening.groups[0].kind }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                finishedLine
                title
                    .font(Typography.stat)
                    .tracking(Typography.displayTracking)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Spacing.xs)
                sentence
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xs)
                IllustrationImage(art: art)
                    .frame(width: Self.artSize, height: Self.artSize)
                    .padding(.top, Spacing.m)
                ForEach(Array(opening.groups.enumerated()), id: \.offset) { groupIndex, group in
                    if opening.groups.count > 1 {
                        groupTitle(group)
                            .font(Typography.wordClass.weight(.bold))
                            .foregroundStyle(Color.ink)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, Spacing.l)
                    }
                    FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .center) {
                        ForEach(Array(group.words.enumerated()), id: \.offset) { index, word in
                            tile(word)
                                .animation(motion.travel(MotionTokens.partTile.delay(tileDelay(index, inGroup: groupIndex)))) {
                                    $0.scaleEffect(showsTiles ? 1 : MotionTokens.partTileScale)
                                        .offset(y: showsTiles ? 0 : Spacing.xs)
                                        .opacity(showsTiles ? 1 : 0)
                                }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, opening.groups.count > 1 ? Spacing.m : Spacing.l)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.practiceGutter)
            .padding(.top, Spacing.m)
            .padding(.bottom, Spacing.l)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY - Spacing.l } action: { wordsBottom = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear { hasAppeared = true }
        .stepActionBar {
            PinnedActionBar(gutter: Spacing.practiceGutter) {
                PrimaryButton(title: "Start", action: onStart)
            }
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { barTop = $0 }
            .overlay(alignment: .top) {
                LinearGradient(colors: [Color.canvas.opacity(0), Color.canvas], startPoint: .top, endPoint: .bottom)
                    .frame(height: Self.fadeHeight)
                    .offset(y: -Self.fadeHeight)
                    .opacity(hidesWordsBelow ? 1 : 0)
                    .animation(motion.animation(MotionTokens.press), value: hidesWordsBelow)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private var showsTiles: Bool { hasAppeared || motion.reduceMotion }

    /// Tiles pop in one by one in reading order, across groups, once the screen has slid in.
    private func tileDelay(_ index: Int, inGroup groupIndex: Int) -> Double {
        let counts = opening.groups.map(\.words.count)
        let position = counts.prefix(groupIndex).reduce(0, +) + index
        let gaps = max(counts.reduce(0, +) - 1, 1)
        let stagger = min(MotionTokens.partTileStagger, MotionTokens.partTileStaggerLimit / Double(gaps))
        return MotionTokens.transitionDuration + Double(position) * stagger
    }

    /// Keeps its height when nothing came before, so the title never moves between parts.
    private var finishedLine: some View {
        HStack(spacing: Spacing.xxs) {
            if let finished = opening.finished {
                Image(systemName: "checkmark")
                    .font(.footnote.weight(.heavy))
                    .accessibilityHidden(true)
                Text(finished == .review ? LocalizedStringKey("Review complete") : LocalizedStringKey("New words complete"))
            }
        }
        .font(Typography.secondary.weight(.semibold))
        .foregroundStyle(Color.successInk)
        .frame(minHeight: Spacing.l)
    }

    private var art: Illustration {
        switch kind {
        case .review, .practice: .reviewCards
        case .newWords: .newWordBox
        case .newMeanings: .newMeaning
        }
    }

    private var title: Text {
        switch kind {
        case .review, .practice: Text("Review words")
        case .newWords: Text("Learn new words")
        case .newMeanings: Text("Learn new meanings")
        }
    }

    private var sentence: Text {
        let count = opening.groups[0].words.count
        if opening.groups.count > 1 {
            return Text("\(count) new words · \(opening.groups[1].words.count) new meanings")
        }
        return switch kind {
        case .review, .practice: Text("\(count) words you’ve learned. Review them to remember them longer.")
        case .newWords: Text("\(count) words you haven’t learned yet.")
        case .newMeanings: count == 1
            ? Text("You already know this word. Now learn one more meaning.")
            : Text("You already know these \(count) words. Now learn one more meaning for each.")
        }
    }

    private func groupTitle(_ group: PartOpening.Group) -> Text {
        group.kind == .newMeanings
            ? Text("\(group.words.count) new meanings of words you know")
            : Text("\(group.words.count) new words")
    }

    private func tile(_ word: PartOpening.Word) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radii.tile, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: word.text)
                .font(Typography.wordClass.weight(.bold))
                .foregroundStyle(Color.ink)
            if let topic = word.topic {
                Text(verbatim: topic)
                    .font(Typography.tab)
                    .foregroundStyle(Color.mutedInk)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.xs)
        .frame(minHeight: Self.tileMinHeight)
        .background(Color.surface, in: shape)
        .overlay(shape.strokeBorder(Color.stroke, lineWidth: Borders.card))
        .background(shape.fill(Color.tileDepth).offset(y: Spacing.tileDepth))
        .padding(.bottom, Spacing.tileDepth)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let cards = ["get", "run"].map {
        LearnCard(word: $0, meaning: "", definition: nil, ipa: nil, audio: nil, examples: nil, newItemKind: .expansion)
    }
    let steps = cards.map { PlanStep.learn(id: $0.word, card: $0) }
    if let opening = PartOpening(SessionPart.split(steps)[0], after: .newWords, steps: steps, reviewWords: []) {
        PartOpeningView(opening: opening) {}
    }
}
