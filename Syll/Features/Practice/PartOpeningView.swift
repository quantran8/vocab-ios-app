import SwiftUI

/// Opens each daily part (review, new words, new meanings) with the same frame: what was just finished, the part's
/// name, one sentence, its Spot and its words, never their meanings (design/DESIGN_SYSTEM.md 6.1).
/// After another part it first counts that part's words (`FinishedPartCountView`), then rests here by itself.
/// Sits in the flow, which draws the header above it.
struct PartOpeningView: View {
    let opening: PartOpening
    var isCounting = false
    /// Once, when the finished part is fully counted, or at once when no count is shown. Not after a skip.
    var onCounted: () -> Void = {}
    var onCountEnded: () -> Void = {}
    let onStart: () -> Void
    @State private var mascot = SyllieMood.idle
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// Global y of the last word's end and of the pinned bar's top: words run under the bar while the first is lower.
    @State private var wordsBottom: CGFloat = 0
    @State private var barTop: CGFloat = .infinity
    @State private var hasAppeared = false
    @Environment(\.motion) private var motion

    private static let artSize: CGFloat = 136
    private static let fadeHeight: CGFloat = 56

    private var hidesWordsBelow: Bool { wordsBottom > barTop }
    private var kind: SessionPart.Kind { opening.groups[0].kind }
    /// A screen that moves on by itself is no use to VoiceOver, which reads the finished line instead.
    private var counted: FinishedPart? {
        isCounting && !motion.reduceMotion && !voiceOver ? opening.finished : nil
    }

    var body: some View {
        ZStack {
            if let counted {
                FinishedPartCountView(finished: counted, onCounted: {
                    mascot = .nextHappyReaction()
                    onCounted()
                }, onEnd: onCountEnded, onWordsBottom: { wordsBottom = $0 })
                .transition(.identity)
            } else {
                content
                    .transition(.identity)
            }
        }
        .onAppear {
            guard opening.finished != nil, counted == nil else { return }
            onCounted()
            onCountEnded()
        }
        .stepActionBar { actionBar }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 0) {
                finishedLine
                arriving(title
                    .font(Typography.stat)
                    .tracking(Typography.displayTracking)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Spacing.xs))
                arriving(sentence
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xs))
                arriving(IllustrationMotion(art: art)
                    .frame(width: Self.artSize, height: Self.artSize)
                    .padding(.top, Spacing.m))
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
                            PartWordTile(word: word)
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
    }

    private var actionBar: some View {
        PinnedActionBar(gutter: Spacing.practiceGutter) {
            if counted != nil {
                // Syllie's place beside the action while answering; the button waits until its part is on screen.
                MascotActionRow {
                    SyllieReactionView(reaction: mascot)
                        .frame(width: 100, height: 83)
                        .accessibilityHidden(true)
                    Color.clear.frame(height: Spacing.buttonHeight)
                }
            } else {
                PrimaryButton(title: "Start", action: onStart)
                    .animation(motion.travel(MotionTokens.partArrival)) { $0.opacity(showsContent ? 1 : 0) }
            }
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

    private var showsTiles: Bool { hasAppeared || motion.reduceMotion }

    /// After a count the finished line is already in place, so only what sits under it comes in.
    private var showsContent: Bool { showsTiles || voiceOver || opening.finished?.words.isEmpty != false }

    private func arriving(_ view: some View) -> some View {
        view.animation(motion.travel(MotionTokens.partArrival)) {
            $0.opacity(showsContent ? 1 : 0).offset(y: showsContent ? 0 : Spacing.s)
        }
    }

    /// Tiles pop in one by one in reading order, across groups, once the picture has started to move.
    private func tileDelay(_ index: Int, inGroup groupIndex: Int) -> Double {
        let counts = opening.groups.map(\.words.count)
        let position = counts.prefix(groupIndex).reduce(0, +) + index
        let gaps = max(counts.reduce(0, +) - 1, 1)
        let stagger = min(MotionTokens.partTileStagger, MotionTokens.partTileStaggerLimit / Double(gaps))
        return MotionTokens.illustrationLead + MotionTokens.partTilesAfterArt + Double(position) * stagger
    }

    /// Keeps its height when nothing came before, so the title never moves between parts.
    private var finishedLine: some View {
        HStack(spacing: Spacing.xxs) {
            if let finished = opening.finished {
                Image(systemName: "checkmark")
                    .font(.footnote.weight(.heavy))
                    .accessibilityHidden(true)
                finished.text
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

}

extension FinishedPart {
    /// What was done, as a fact: reviewed or learned, never how well.
    var text: Text { text(count: words.count) }

    func text(count: Int) -> Text {
        if words.isEmpty {
            if knownCount == 1 { return Text("You already know this word") }
            if knownCount > 1 { return Text("You already know all \(knownCount) words") }
            return kind == .review ? Text("Review complete") : Text("New words complete")
        }
        return kind == .review ? Text("\(count) words reviewed") : Text("\(count) new words learned")
    }
}

struct PartWordTile: View {
    let word: PartOpening.Word

    private static let minHeight: CGFloat = 56

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radii.tile, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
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
        .frame(minHeight: Self.minHeight)
        .background(Color.surface, in: shape)
        .overlay(shape.strokeBorder(Color.stroke, lineWidth: Borders.card))
        .background(shape.fill(Color.tileDepth).offset(y: Spacing.tileDepth))
        .padding(.bottom, Spacing.tileDepth)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @State var isCounting = true
    let cards = ["get", "run"].map {
        LearnCard(word: $0, meaning: "", definition: nil, ipa: nil, audio: nil, examples: nil, newItemKind: .expansion)
    }
    let steps = cards.map { PlanStep.learn(id: $0.word, card: $0) }
    let finished = FinishedPart(kind: .newWords, words: ["symptom", "recover", "immune", "fatigue", "resilient"])
    if let opening = PartOpening(SessionPart.split(steps)[0], after: finished, steps: steps, reviewWords: []) {
        PartOpeningView(opening: opening, isCounting: isCounting, onCountEnded: { isCounting = false }) {}
    }
}
