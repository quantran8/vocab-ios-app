import SwiftUI
import UIKit

/// One run: the header stays, the questions change below it. The wager takes over the whole screen.
struct DailyChallengePlayView: View {
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var confirmsLeave = false

    var body: some View {
        // After a first try runs out of hearts its last answer stays here, under the replay sheet.
        if let run = store.run ?? store.frozenRun {
            ZStack {
                if run.phase == .wagerOffer {
                    WagerOfferView(letterCount: run.content.wager?.word.count ?? 0)
                        .transition(.opacity)
                } else {
                    play(run)
                        .transition(.opacity)
                }
            }
            .animation(motion.animation(MotionTokens.transition), value: run.phase == .wagerOffer)
            .onChange(of: run.phase) { _, phase in announce(phase) }
            .sheet(isPresented: $confirmsLeave) {
                ConfirmSheet(
                    style: .leavePractice,
                    title: "Leave for now?",
                    message: "You can pick up where you left off.",
                    cancelTitle: "Keep playing",
                    confirmTitle: "Exit"
                ) {
                    confirmsLeave = false
                    store.leave()
                }
            }
            .sheet(isPresented: Binding(get: { store.offersReplay }, set: { if !$0 { store.declineReplay() } })) {
                ReplayOfferSheet()
            }
        }
    }

    private func play(_ run: DailyChallengeRun) -> some View {
        VStack(spacing: Spacing.m) {
            HStack(spacing: Spacing.s) {
                CloseRunButton(label: "Exit challenge") { confirmsLeave = true }
                ProgressTrack(fraction: run.progress)
                    .accessibilityHidden(true)
                if run.isWager { WagerStake(phase: run.phase, isHolding: store.isHoldingWager) } else { HeartRow(hearts: run.hearts, total: run.rules.hearts) }
            }

            ZStack {
                stage(run)
                    .id(stageID(run))
                    .transition(motion.stepTransition)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(motion.animation(MotionTokens.transition), value: stageID(run))
        }
        .padding(.horizontal, Spacing.practiceGutter)
        .safeAreaInset(edge: .bottom) {
            if run.phase == .wagerSpelling {
                // There from the start, and always usable: showing it only after a change would hint that something is wrong,
                // and the keyboard stays on screen, so nothing has to be closed first.
                PrimaryButton(title: "This word is right") { store.confirmWagerWord() }
                    .disabled(!run.canConfirmWagerWord)
                    .padding(.horizontal, Spacing.practiceGutter)
                    .padding(.bottom, PinnedBarInset.bottom)
                    // Fades where it is once the word is locked in.
                    .transition(.opacity)
            } else {
                AnswerLabel(run: run, isHolding: store.isHoldingWager)
            }
        }
        .animation(motion.animation(MotionTokens.snap), value: run.canConfirmWagerWord)
        .overlay {
            if run.isWager {
                ConfettiBurst(fires: run.phase == .wagerAnswered(correct: true) && !store.isHoldingWager)
            }
        }
    }

    @ViewBuilder
    private func stage(_ run: DailyChallengeRun) -> some View {
        if run.isWager, let wager = run.content.wager {
            WagerStage(run: run, wager: wager)
        } else if run.phase == .intro {
            SegmentIntro(segment: run.segment) { store.skipIntro() }
        } else if let question = run.question {
            switch question {
            case .stress(let item): StressStage(item: item, isAnswered: run.phase != .question, isHeardFirst: run.isHeardFirst, isCorrect: run.phase == .answered(correct: true))
            case .spelling(let item): SpellingStage(run: run, item: item)
            }
        } else if run.phase != .finished {
            MatchStage(run: run)
        }
    }

    /// Changes exactly when new content should slide in.
    private func stageID(_ run: DailyChallengeRun) -> String {
        if run.isWager { return "wager" }
        return run.phase == .intro ? "intro-\(run.segmentIndex)" : "\(run.segmentIndex)-\(run.questionIndex)"
    }

    private func announce(_ phase: DailyChallengeRun.Phase) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        let text: String? = switch phase {
        case .answered(correct: true), .wagerAnswered(correct: true): String(localized: "Correct", bundle: .appLanguage)
        case .answered(correct: false), .wagerAnswered(correct: false): String(localized: "Not quite", bundle: .appLanguage)
        case .intro, .question, .wagerOffer, .wagerSpelling, .wagerSpelled, .wagerStress, .finished: nil
        }
        if let text { UIAccessibility.post(notification: .announcement, argument: text) }
    }
}

/// Offered at once when the first try runs out of hearts, over its last answer (flow 10.8a). No countdown and no pressure:
/// "Later" (or a swipe) leads to the results, which keep the same offer.
private struct ReplayOfferSheet: View {
    @Environment(DailyChallengeStore.self) private var store

    var body: some View {
        FittedSheet {
            VStack(spacing: 0) {
                SyllieReactionView(reaction: .oopsSquish)
                    .frame(width: 120, height: 120)
                    .accessibilityHidden(true)
                Text("Too bad, you’re out of hearts")
                    .font(Typography.screenTitle.weight(.heavy))
                    .tracking(Typography.tightTracking)
                    .foregroundStyle(Color.ink)
                    .padding(.top, Spacing.xs)
                    .accessibilityAddTraits(.isHeader)
                ReplayRoundText(segment: store.replaySegment)
                    .font(Typography.secondary)
                    .foregroundStyle(Color.bodyInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xs)
                VStack(spacing: Spacing.s) {
                    ReplayButton()
                    SecondaryButton(title: "Later") { store.declineReplay() }
                }
                .padding(.top, Spacing.l)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.m)
        }
        .actionContext(.practice)
        // The Lab's sample ad, presented from here: the game's own cover can't open over this sheet.
        .fullScreenCover(isPresented: Binding(get: { store.isShowingAd }, set: { if !$0 { Task { await store.closeAd() } } })) {
            SampleAdView { Task { await store.closeAd() } }
        }
    }
}

/// What a replay plays: the round the hearts ran out in, or (from an older backend) the whole turn again.
struct ReplayRoundText: View {
    let segment: DailyChallengeSet.Segment?

    var body: some View {
        if let segment {
            Text("Play the “\(segment.name)” round again with 3 new hearts. Rounds you’ve cleared stay cleared.")
        } else {
            Text("Same words, 3 new hearts. Clear all three rounds to place 1 piece.")
        }
    }
}

extension DailyChallengeSet.Segment {
    /// The title, as a string for a sentence.
    var name: String {
        switch self {
        case .match: String(localized: "Match the pairs", bundle: .appLanguage)
        case .stress: String(localized: "Word stress", bundle: .appLanguage)
        case .spelling: String(localized: "Fix the spelling", bundle: .appLanguage)
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .match: "Match the pairs"
        case .stress: "Word stress"
        case .spelling: "Fix the spelling"
        }
    }

    var instruction: LocalizedStringKey {
        switch self {
        case .match: "Tap a word, then its meaning."
        case .stress: "Tap the stressed syllable"
        case .spelling: "Tap the wrong letter"
        }
    }

    var systemImage: String {
        switch self {
        case .match: "rectangle.on.rectangle.angled"
        case .stress: "waveform"
        case .spelling: "scissors"
        }
    }
}

// MARK: - Frame

private struct HeartRow: View {
    let hearts: Int
    let total: Int

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            ForEach(0..<total, id: \.self) { index in
                HeartIcon(isLost: index >= hearts)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Hearts"))
        .accessibilityValue(Text("\(hearts) of \(total)"))
    }
}

/// A lost heart splits down the middle and both halves drop away from its outline.
/// The halves overlap a little at the middle, so a whole heart reads as one piece:
/// two masks meeting edge to edge leave an anti-aliased seam down the centre.
private struct HeartIcon: View {
    let isLost: Bool
    @Environment(\.motion) private var motion

    /// Share of the width each half reaches past the middle.
    private static let seamOverlap: CGFloat = 0.04

    var body: some View {
        ZStack {
            // Only shown once the heart is lost: under a whole heart its edge
            // would fringe the filled shape in grey.
            Image(systemName: "heart")
                .foregroundStyle(Color.ink300)
                .opacity(isLost ? 1 : 0)
            half(leading: true)
            half(leading: false)
        }
        .font(.system(size: 20, weight: .bold))
        .environment(\.layoutDirection, .leftToRight)
        .animation(motion.animation(MotionTokens.heartBreak), value: isLost)
    }

    private func half(leading: Bool) -> some View {
        let falls = isLost && !motion.reduceMotion
        return Image(systemName: "heart.fill")
            .foregroundStyle(Color.error)
            .mask(alignment: leading ? .leading : .trailing) {
                Rectangle().scaleEffect(x: 0.5 + Self.seamOverlap, anchor: leading ? .leading : .trailing)
            }
            .rotationEffect(.degrees(falls ? (leading ? -35 : 35) : 0))
            .offset(x: falls ? (leading ? -8 : 8) : 0, y: falls ? 24 : 0)
            .opacity(isLost ? 0 : 1)
    }
}

/// What the last question is played for, in the hearts' place: they no longer count.
private struct WagerStake: View {
    let phase: DailyChallengeRun.Phase
    /// The answer is locked in and its result held back: the stake beats like a heart. Still while the learner is choosing.
    let isHolding: Bool
    @Environment(\.motion) private var motion

    var body: some View {
        PuzzlePiecesPill(text: Text("\(count) pieces"))
            .contentTransition(.numericText(value: Double(count)))
            .opacity(count == 0 ? 0.5 : 1)
            .scaleEffect(count == 2 && !motion.reduceMotion ? 1.08 : 1)
            .animation(motion.animation(MotionTokens.entrance), value: count)
            .keyframeAnimator(initialValue: 1.0, repeating: isHolding && !motion.reduceMotion) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                let beat = MotionTokens.wagerHeartbeat
                CubicKeyframe(1.12, duration: beat * 0.14)
                CubicKeyframe(1, duration: beat * 0.18)
                CubicKeyframe(1.06, duration: beat * 0.12)
                CubicKeyframe(1, duration: beat * 0.16)
                LinearKeyframe(1, duration: beat * 0.4)
            }
    }

    private var count: Int {
        if isHolding { return 1 }
        switch phase {
        case .wagerAnswered(let correct): return correct ? 2 : 0
        default: return 1
        }
    }
}

private struct SegmentIntro: View {
    let segment: DailyChallengeSet.Segment
    let onSkip: () -> Void

    var body: some View {
        Button(action: onSkip) {
            VStack(spacing: Spacing.m) {
                Image(systemName: segment.systemImage)
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Color.interactive)
                    .accessibilityHidden(true)
                Text(segment.title)
                    .font(Typography.display)
                    .tracking(Typography.displayTracking)
                    .foregroundStyle(Color.ink)
                Text(segment.instruction)
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Names the result under the question. Nothing to tap: the next question comes by itself.
private struct AnswerLabel: View {
    let run: DailyChallengeRun
    /// The wager's result is still held back.
    var isHolding = false
    @Environment(\.motion) private var motion

    var body: some View {
        ZStack {
            if let correct {
                Label {
                    Text(title(correct))
                } icon: {
                    Image(systemName: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                }
                .font(Typography.feedbackTitle)
                .foregroundStyle(correct ? Color.successInk : Color.errorInk)
                .transition(motion.popTransition)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.buttonHeight)
        .animation(motion.animation(MotionTokens.snap), value: correct)
        .accessibilityHidden(true)
    }

    private func title(_ correct: Bool) -> LocalizedStringKey {
        if run.phase == .wagerAnswered(correct: true) { return "You get to place 2 pieces!" }
        return correct ? "Correct!" : "Not quite"
    }

    private var correct: Bool? {
        // A finished match board shows its own result; a held wager shows nothing yet.
        if run.question == nil, !run.isWager { return nil }
        if isHolding { return nil }
        return switch run.phase {
        case .answered(let correct), .wagerAnswered(let correct): correct
        case .intro, .question, .wagerOffer, .wagerSpelling, .wagerSpelled, .wagerStress, .finished: nil
        }
    }
}

// MARK: - Match

private struct MatchStage: View {
    let run: DailyChallengeRun
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var selectedWord: Int?
    @State private var selectedMeaning: Int?
    @State private var wrong: WrongPair?
    @State private var wordShakes: [Int: Int] = [:]
    @State private var meaningShakes: [Int: Int] = [:]
    /// Matched tiles still in their slots, keyed by slot, until they have flown together.
    @State private var leavingWords: [Int: Leaving] = [:]
    @State private var leavingMeanings: [Int: Leaving] = [:]
    @State private var boardWidth: CGFloat = 0
    @State private var tileHeight: CGFloat = Spacing.matchTileMinHeight

    private struct WrongPair: Equatable {
        let word: Int
        let meaning: Int
    }

    private struct Leaving: Equatable {
        let pair: Int
        let partnerSlot: Int
        var isMerging = false
    }

    private static let flash: Double = 0.3

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.m) {
                ExerciseHeading("Match the pairs")
                HStack(alignment: .top, spacing: Spacing.gridGutter) {
                    column(.word)
                    column(.meaning)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { boardWidth = $0 }
            }
            .padding(.bottom, Spacing.m)
        }
        .scrollClipDisabled()
    }

    private func column(_ side: MatchMadnessTile.Side) -> some View {
        let slots = side == .word ? run.wordSlots : run.meaningSlots
        let leaving = side == .word ? leavingWords : leavingMeanings
        return VStack(spacing: Spacing.xs) {
            ForEach(slots.indices, id: \.self) { slot in
                ZStack {
                    if let pair = leaving[slot]?.pair ?? slots[slot] {
                        tile(side, slot: slot, pair: pair, leaving: leaving[slot])
                            .id(pair)
                            .transition(.asymmetric(
                                insertion: .opacity.animation(motion.animation(MotionTokens.matchFadeIn)),
                                removal: .identity
                            ))
                    }
                }
                .frame(maxWidth: .infinity, minHeight: tileHeight + Spacing.tileDepth)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func tile(_ side: MatchMadnessTile.Side, slot: Int, pair: Int, leaving: Leaving?) -> some View {
        let isWord = side == .word
        let isMerging = leaving?.isMerging ?? false
        return MatchMadnessTile(
            text: isWord ? run.content.pairs[pair].word : run.content.pairs[pair].meaning,
            side: side,
            isSelected: (isWord ? selectedWord : selectedMeaning) == slot,
            isWrong: (isWord ? wrong?.word : wrong?.meaning) == slot,
            isCorrect: leaving != nil,
            minHeight: tileHeight,
            shakes: (isWord ? wordShakes : meaningShakes)[slot] ?? 0
        ) {
            tap(side, slot)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height - Spacing.tileDepth } action: { face in
            if face > tileHeight { tileHeight = face }
        }
        .scaleEffect(isMerging && !motion.reduceMotion ? 0.6 : 1)
        .offset(isMerging && !motion.reduceMotion ? mergeOffset(side, slot: slot, partner: leaving?.partnerSlot ?? slot) : .zero)
        .opacity(isMerging ? 0 : 1)
        .zIndex(leaving == nil ? 0 : 1)
    }

    /// To the point halfway between the two tiles.
    private func mergeOffset(_ side: MatchMadnessTile.Side, slot: Int, partner: Int) -> CGSize {
        let towardMeanings: CGFloat = layoutDirection == .rightToLeft ? -1 : 1
        let x = (boardWidth + Spacing.gridGutter) / 4 * (side == .word ? towardMeanings : -towardMeanings)
        let row = tileHeight + Spacing.tileDepth + Spacing.xs
        return CGSize(width: x, height: CGFloat(partner - slot) * row / 2)
    }

    private func tap(_ side: MatchMadnessTile.Side, _ slot: Int) {
        guard run.phase == .question, wrong == nil else { return }
        switch side {
        case .word: selectedWord = selectedWord == slot ? nil : slot
        case .meaning: selectedMeaning = selectedMeaning == slot ? nil : slot
        }
        guard let word = selectedWord, let meaning = selectedMeaning else {
            store.picked()
            return
        }
        let pair = run.wordSlots[word]
        guard let correct = store.match(wordSlot: word, meaningSlot: meaning) else { return }
        selectedWord = nil
        selectedMeaning = nil
        if correct, let pair {
            flyTogether(pair, word: word, meaning: meaning)
        } else {
            wrong = WrongPair(word: word, meaning: meaning)
            wordShakes[word, default: 0] += 1
            meaningShakes[meaning, default: 0] += 1
            Task {
                try? await Task.sleep(for: .seconds(Self.flash))
                wrong = nil
            }
        }
    }

    private func flyTogether(_ pair: Int, word: Int, meaning: Int) {
        leavingWords[word] = Leaving(pair: pair, partnerSlot: meaning)
        leavingMeanings[meaning] = Leaving(pair: pair, partnerSlot: word)
        Task {
            try? await Task.sleep(for: .seconds(MotionTokens.matchCorrectHold))
            motion.perform(MotionTokens.matchMerge) {
                leavingWords[word]?.isMerging = true
                leavingMeanings[meaning]?.isMerging = true
            }
            try? await Task.sleep(for: .seconds(MotionTokens.matchMergeDuration))
            motion.perform(MotionTokens.matchFadeIn) {
                leavingWords[word] = nil
                leavingMeanings[meaning] = nil
            }
        }
    }
}

// MARK: - Stress

private struct StressStage: View {
    let item: DailyChallengeSet.StressItem
    let isAnswered: Bool
    let isHeardFirst: Bool
    let isCorrect: Bool
    /// The wager's hint at the meaning, shown in place of `item.meaning`.
    var context: DailyChallengeSet.Context? = nil
    /// The wager's syllable is chosen and its result held back: it stays lifted, the others dim, and one light sweeps over it.
    var isHolding = false
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var chosen: Int?
    @State private var isSwelling = false

    /// Both prompts are this tall, so the syllables sit in the same place in every question.
    private static let promptHeight: CGFloat = 136

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                // No subtitle: the word plays by itself and the large speaker says the rest.
                ExerciseHeading("Tap the stressed syllable")

                // Several learned meanings may stress differently, so the question names the one it asks about.
                if let context {
                    ChallengeContextText(context: context)
                } else if let meaning = item.meaning {
                    StressMeaningCue(partOfSpeech: item.partOfSpeech, meaning: meaning)
                }

                VStack(spacing: Spacing.xs) {
                    prompt
                        .frame(maxWidth: .infinity)
                        .frame(height: Self.promptHeight)
                    // Keeps its line: it marks the stress, so it shows only with the answer.
                    Text(verbatim: item.ipa)
                        .font(Typography.ipaHero)
                        .foregroundStyle(Color.mutedInk)
                        .opacity(isAnswered ? 1 : 0)
                        .animation(motion.animation(MotionTokens.snap), value: isAnswered)
                        .accessibilityHidden(!isAnswered)
                }

                HStack(spacing: Spacing.xs) {
                    ForEach(Array(item.syllables.enumerated()), id: \.offset) { index, syllable in
                        Button {
                            guard !isAnswered else { return }
                            chosen = index
                            store.answerStress(index)
                        } label: {
                            EmptyView()
                        }
                        .buttonStyle(AnswerTileStyle(text: syllable, state: state(index)))
                        .overlay {
                            if isHolding, index == chosen, !motion.reduceMotion {
                                SweepBand(delay: MotionTokens.wagerStressSilence, duration: MotionTokens.wagerStressSweep)
                            }
                        }
                        .allowsHitTesting(!isAnswered && !isHolding)
                        .opacity(isHolding && index != chosen ? 0.5 : 1)
                        .scaleEffect(isHolding && index == chosen ? MotionTokens.stressSwellScale : 1)
                        .offset(y: isHolding && index == chosen && !motion.reduceMotion ? -Spacing.xxs : 0)
                        .animation(motion.animation(MotionTokens.snap), value: isHolding)
                        .scaleEffect(isSwelling && index == item.stressedIndex ? MotionTokens.stressSwellScale : 1)
                        .zIndex(index == item.stressedIndex ? 1 : 0)
                        .modifier(ShakeEffect(animatableData: isAnswered && index == chosen && index != item.stressedIndex ? 1 : 0))
                        .animation(motion.travel(MotionTokens.shake), value: isAnswered)
                        .accessibilityLabel(Text(verbatim: syllable))
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .padding(.vertical, Spacing.xs)
        }
        .scrollClipDisabled()
        .task(id: store.stressCueCount) { await swell() }
    }

    /// The word's sound, or the word itself: one prompt, as in every practice task.
    @ViewBuilder
    private var prompt: some View {
        if isHeardFirst {
            AudioPlayButton(isSpeaking: store.isSpeaking(item.word), isAvailable: store.canSpeak, isLarge: true) { store.hear(item.word) }
                .allowsHitTesting(!isAnswered)
        } else {
            Text(verbatim: item.word)
                .font(Typography.challengeTerm)
                .tracking(Typography.displayTracking)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private func state(_ index: Int) -> WordTileVisualState {
        if isHolding { return index == chosen ? .selected : .idle }
        guard isAnswered else { return .idle }
        if index == item.stressedIndex { return .correct }
        return index == chosen ? .incorrect : .idle
    }

    /// The synthesizer reports no syllable times, so the moment is estimated from the syllable's place in the word.
    private func swell() async {
        guard isAnswered, !motion.reduceMotion else { return }
        let isSilent = isHeardFirst && isCorrect
        let delay = isSilent ? 0 : MotionTokens.spokenWord * Double(item.stressedIndex) / Double(item.syllables.count)
        do {
            try await Task.sleep(for: .seconds(delay))
            motion.perform(MotionTokens.stressSwell) { isSwelling = true }
            try await Task.sleep(for: .seconds(MotionTokens.stressSwellHold))
        } catch {}
        motion.perform(MotionTokens.stressSwell) { isSwelling = false }
    }
}

/// The app's answer tile for syllables and spelling fixes.
/// "NOUN  tác động": the meaning a stress question asks about.
private struct StressMeaningCue: View {
    let partOfSpeech: String?
    let meaning: String

    var body: some View {
        VStack(spacing: Spacing.xxs) {
            if let partOfSpeech {
                Text(verbatim: VocabularyItem.localizedPartOfSpeech(partOfSpeech))
                    .font(Typography.eyebrow)
                    .tracking(Typography.eyebrowTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.mutedInk)
            }
            Text(verbatim: meaning)
                .font(Typography.secondary)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// The wager's example sentence, with the word marked. Only on the stress step: spelling doesn't depend on the meaning, and on
/// the spelling step the sentence would hint at the word.
private struct ChallengeContextText: View {
    let context: DailyChallengeSet.Context

    var body: some View {
        HighlightedSentence(sentence: context.text, locator: context.locator)
        .font(Typography.secondary)
        .foregroundStyle(Color.ink)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
    }
}

private struct AnswerTileStyle: ButtonStyle {
    let text: String
    let state: WordTileVisualState
    var minHeight: CGFloat = Spacing.matchTileMinHeight
    var font: Font = Typography.tileLarge
    var systemImage: String? = nil
    var isFunctionKey = false

    func makeBody(configuration: Configuration) -> some View {
        WordTile(
            text: text,
            visualState: configuration.isPressed && state == .idle ? .pressed : state,
            minHeight: minHeight,
            font: font,
            systemImage: systemImage,
            isFunctionKey: isFunctionKey
        )
    }
}

// MARK: - Spelling

/// The surgery task's letters and flight, with three answer tiles in place of its keyboard so a fix is one tap.
private struct SpellingStage: View {
    let run: DailyChallengeRun
    let item: DailyChallengeSet.SpellingItem
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var tapped: Int?
    @State private var pickedFix: String?
    @State private var frames: [LetterFrameID: CGRect] = [:]
    @State private var flyers: [LetterFlyer] = []
    /// The right letter has landed (or the extra one is gone): the word now reads correctly.
    @State private var isRepaired = false

    private var isAnswered: Bool { run.phase != .question }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                ExerciseHeading(title: run.foundLetter ? Text("Pick the fix") : Text("Tap the wrong letter"))
                MeaningCueText(text: item.meaning)

                HStack(spacing: LetterBox.gap) {
                    ForEach(Array(item.letters.enumerated()), id: \.offset) { index, letter in
                        letterButton(letter, index: index)
                    }
                }
                .frame(maxWidth: .infinity)
                .environment(\.layoutDirection, .leftToRight)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .accessibilityElement(children: isAnswered ? .ignore : .contain)
                .accessibilityLabel(Text(verbatim: isAnswered ? item.word : item.shown))

                if run.foundLetter {
                    fixes
                        .transition(motion.reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.vertical, Spacing.xs)
            .coordinateSpace(name: LetterFlyer.space)
            .onPreferenceChange(LetterFramePreference.self) { frames = $0 }
            .overlay(alignment: .topLeading) {
                ForEach(flyers) { FlyingLetter(flyer: $0) }
                    .allowsHitTesting(false)
            }
            .animation(motion.animation(MotionTokens.snap), value: run.foundLetter)
        }
        .scrollClipDisabled()
        .onChange(of: isAnswered) { _, answered in
            if answered { repair() }
        }
    }

    private var fixes: some View {
        FixChoices(fixes: item.fixes) { fixTile($0) }
    }

    /// An answer tile, not a keyboard key: one tap settles the question. "Remove" is set smaller, so it reads as an
    /// action beside the letters.
    private func fixTile(_ fix: String) -> some View {
        let isRight = isAnswered && fix == item.correctFix
        let isWrong = isAnswered && fix == pickedFix && !isRight
        return FixTile(fix: fix, state: isRight ? .correct : (isWrong ? .incorrect : .idle)) {
            pickedFix = fix
            store.pickFix(fix)
        }
        .allowsHitTesting(!isAnswered)
    }

    @ViewBuilder
    private func letterButton(_ letter: String, index: Int) -> some View {
        let isFault = index == item.wrongIndex
        let isWrongTap = isAnswered && !run.foundLetter && index == tapped
        let isSelected = run.foundLetter && !isAnswered && isFault
        // An extra letter leaves no gap: the word closes up.
        if !(isFault && isRepaired && item.correctFix.isEmpty) {
            Button {
                guard !run.foundLetter else { return }
                tapped = index
                store.tapLetter(index)
            } label: {
                LetterBox(
                    text: isFault && isRepaired ? item.correctFix : letter,
                    tone: isWrongTap ? .wrong : (isRepaired ? .correct : (isSelected ? .tinted : .plain)),
                    isSelected: isSelected,
                    isPlaceholder: isFault && isAnswered && !isRepaired
                )
            }
            .buttonStyle(.plain)
            .trackLetterFrame(.letter(index))
            .allowsHitTesting(!isAnswered)
            .modifier(ShakeEffect(animatableData: isWrongTap ? 1 : 0))
            .animation(motion.travel(MotionTokens.shake), value: isWrongTap)
            .accessibilityLabel(Text("Letter \(index + 1) of \(item.letters.count), \(letter)"))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }

    /// Throws the wrong letter away and flies the right one in from its key, as in the surgery task.
    private func repair() {
        guard !motion.reduceMotion, let box = frames[.letter(item.wrongIndex)] else {
            isRepaired = true
            return
        }
        flyers.append(.thrown(item.letters[item.wrongIndex], from: box))
        let key = item.correctFix.isEmpty ? nil : frames[.key(item.correctFix)]
        Task {
            try? await Task.sleep(for: .seconds(LetterFlyer.incomingDelay))
            if let key {
                let incoming = LetterFlyer.incoming(item.correctFix, from: key, to: box)
                flyers.append(incoming)
                try? await Task.sleep(for: .seconds(LetterFlyer.incomingFlight))
                flyers.removeAll { $0.id == incoming.id }
            }
            motion.perform(MotionTokens.snap) { isRepaired = true }
            try? await Task.sleep(for: .seconds(LetterFlyer.throwDuration))
            flyers.removeAll()
        }
    }
}

/// The ways to repair a letter, in one row: four letters under "Replace with", then "Or" over the ⌫ key (icon only, a grey
/// function key), so "Remove" never reads as a letter to put in. All are answer tiles of one width, one tap each.
private struct FixChoices<Tile: View>: View {
    let fixes: [String]
    @ViewBuilder let tile: (String) -> Tile

    var body: some View {
        let swaps = fixes.filter { !$0.isEmpty }
        let removes = fixes.filter(\.isEmpty)
        let groups = removes.isEmpty ? [swaps.count] : [swaps.count, removes.count]
        TileGroupRow(tilesPerGroup: groups, groupSpacing: Spacing.m, tileSpacing: Spacing.xs) {
            group("Replace with", swaps)
            if !removes.isEmpty { group("Or", removes) }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func group(_ title: LocalizedStringKey, _ group: [String]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Eyebrow(text: title)
            HStack(spacing: Spacing.xs) {
                ForEach(group, id: \.self) { tile($0) }
            }
        }
    }
}

/// Groups of tiles side by side, each as wide as its tiles, so every tile in the row has the same width.
private struct TileGroupRow: Layout {
    let tilesPerGroup: [Int]
    let groupSpacing: CGFloat
    let tileSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let heights = zip(subviews, widths(in: width, count: subviews.count)).map { view, groupWidth in
            view.sizeThatFits(ProposedViewSize(width: groupWidth, height: nil)).height
        }
        return CGSize(width: width, height: heights.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (view, groupWidth) in zip(subviews, widths(in: bounds.width, count: subviews.count)) {
            view.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading, proposal: ProposedViewSize(width: groupWidth, height: nil))
            x += groupWidth + groupSpacing
        }
    }

    private func widths(in total: CGFloat, count: Int) -> [CGFloat] {
        let groups = Array(tilesPerGroup.prefix(count))
        let tiles = groups.reduce(0, +)
        guard tiles > 0 else { return groups.map { _ in 0 } }
        let inner = groups.map { CGFloat(max($0 - 1, 0)) * tileSpacing }
        let tile = max(0, total - groupSpacing * CGFloat(max(groups.count - 1, 0)) - inner.reduce(0, +)) / CGFloat(tiles)
        return zip(groups, inner).map { CGFloat($0) * tile + $1 }
    }
}

/// One way to repair the letter: another letter, or "remove": the ⌫ alone on a grey function key, read as "Remove".
private struct FixTile: View {
    let fix: String
    let state: WordTileVisualState
    let action: () -> Void
    @Environment(\.motion) private var motion

    var body: some View {
        let label = fix.isEmpty ? String(localized: "Remove", bundle: .appLanguage) : fix
        Button(action: action) { EmptyView() }
            .buttonStyle(AnswerTileStyle(
                text: fix,
                state: state,
                minHeight: Spacing.tileMinHeight,
                font: Typography.tileLarge,
                systemImage: fix.isEmpty ? "delete.left" : nil,
                isFunctionKey: fix.isEmpty
            ))
            .trackLetterFrame(.key(fix))
            .modifier(ShakeEffect(animatableData: state == .incorrect ? 1 : 0))
            .animation(motion.travel(MotionTokens.shake), value: state == .incorrect)
            .accessibilityLabel(Text(verbatim: label))
    }
}

// MARK: - Wager

/// The piece just earned, and the two ways on. What the question asks is known before deciding; the word and how many letters are
/// wrong are not.
private struct WagerOfferView: View {
    let letterCount: Int
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var beats = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: Spacing.l) {
                    PuzzlePieceIcon(width: 112)
                        .scaleEffect(beats ? 1.06 : 1)
                        .frame(width: 176, height: 176)
                        .background(Color.sun100, in: Circle())
                    VStack(spacing: Spacing.xs) {
                        SheetTitle("You have 1 puzzle piece")
                        Text("Keep it, or try for two?")
                            .font(Typography.ipaCard)
                            .foregroundStyle(Color.bodyInk)
                    }
                    .multilineTextAlignment(.center)
                    terms
                }
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.vertical, Spacing.l)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Spacing.s) {
                PrimaryButton(title: "Play on", kind: .practice) { store.decideWager(plays: true) }
                SecondaryButton(title: "Stop and place 1 piece") { store.decideWager(plays: false) }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.m)
            .padding(.bottom, PinnedBarInset.bottom)
        }
        .background(Color.rewardSurface.ignoresSafeArea())
        .onAppear {
            guard !motion.reduceMotion else { return }
            withAnimation(.easeInOut(duration: MotionTokens.wagerPulse / 2).repeatForever(autoreverses: true)) { beats = true }
        }
    }

    private var terms: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                label("Last question")
                Text("One long word of \(letterCount) letters: fix the spelling, then find the stress.")
                    .font(Typography.body)
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            CardDivider()
            outcome("All correct", "You get 2 pieces", color: .successInk, pieces: 2)
            outcome("One mistake", "You lose this piece", color: .destructiveInk, pieces: 0)
        }
        .padding(Spacing.m)
        .cardSurface()
    }

    private func label(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(Typography.micro.weight(.semibold))
            .foregroundStyle(Color.mutedInk)
    }

    private func outcome(_ condition: LocalizedStringKey, _ result: LocalizedStringKey, color: Color, pieces: Int) -> some View {
        HStack(spacing: Spacing.xxs) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                label(condition)
                Text(result)
                    .font(Typography.emphasis)
                    .foregroundStyle(color)
            }
            Spacer(minLength: Spacing.s)
            ForEach(0..<max(pieces, 1), id: \.self) { _ in
                PuzzlePieceIcon(width: 30)
            }
            .grayscale(pieces == 0 ? 1 : 0)
            .opacity(pieces == 0 ? 0.3 : 1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The wagered word's two steps. No step counter: each has its own heading, and the wager screen said what comes.
private struct WagerStage: View {
    let run: DailyChallengeRun
    let wager: DailyChallengeSet.Wager
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    /// Stays on step 2 once it has begun, so its answer is shown where it was given.
    @State private var isStress = false

    var body: some View {
        ZStack {
            if isStress {
                StressStage(
                    item: wager.stress, isAnswered: run.phase != .wagerStress && !store.isHoldingWager, isHeardFirst: false,
                    isCorrect: run.phase == .wagerAnswered(correct: true), context: wager.context,
                    isHolding: run.phase != .wagerStress && store.isHoldingWager
                )
                .transition(motion.stepTransition)
            } else {
                WagerSpellingStage(run: run, wager: wager)
                    .transition(motion.stepTransition)
            }
        }
        .animation(motion.animation(MotionTokens.transition), value: isStress)
        .onChange(of: run.phase, initial: true) { _, phase in
            if phase == .wagerStress { isStress = true }
        }
    }
}

/// Like `SpellingStage`, but nothing is judged until the learner says the word is right: any letter can be replaced or removed,
/// a replaced letter stays neutral, and nothing tells how many letters are wrong. The keyboard stays on screen until the word
/// is judged (a wager usually needs several fixes); a removed letter leaves the word, which closes up, and "Undo" takes the
/// changes back one at a time.
///
/// Once locked in, nothing on screen moves (flow 10.12R): the keyboard fades out in place and keeps its space, the word turns
/// Ink 300 while one light sweeps across it, then the result lands on the whole word at once. A lost word is laid out on the
/// places of the word as shown (`wagerSlots`): what the learner fixed is Green, every place still wrong is Coral as they left it
/// (a right letter removed by mistake comes back as an empty dashed place), and after `wagerAnswerDelay` the right letters
/// fill the wrong places.
private struct WagerSpellingStage: View {
    let run: DailyChallengeRun
    let wager: DailyChallengeSet.Wager
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    /// The letter "Undo" just brought back, lit for a beat so the learner sees what returned.
    @State private var restored: Int?
    /// Bumped when the word is locked in: plays the sweep.
    @State private var sweeps = 0
    /// Bumped when the result lands: the right letters pop, the wrong ones shake.
    @State private var reveals = 0
    /// A lost word shows the right letters in its wrong places.
    @State private var showsAnswer = false

    private static let restoredHold: Duration = .milliseconds(600)

    private var isLocked: Bool { run.phase != .wagerSpelling }
    private var isHolding: Bool { isLocked && store.isHoldingWager }
    private var isLost: Bool { run.phase == .wagerAnswered(correct: false) && !isHolding }
    private var isSpelled: Bool { run.phase == .wagerSpelled && !isHolding }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                ExerciseHeading(
                    title: isLocked ? Text("Let’s see…") : Text("Fix the spelling"),
                    // Keeps its line once locked, so nothing below moves.
                    subtitle: isLocked ? Text("Tap a letter to replace it.").foregroundStyle(Color.clear) : Text("Tap a letter to replace it.")
                )

                HStack(spacing: LetterBox.gap) {
                    if isLost {
                        ForEach(run.wagerSlots, id: \.index) { resultBox($0) }
                    } else {
                        ForEach(wager.letters.indices, id: \.self) { letterButton($0) }
                    }
                }
                .frame(maxWidth: .infinity)
                .environment(\.layoutDirection, .leftToRight)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)

                // Fades out in place once the word is locked in, keeping its space: nothing is left to fix, and a keyboard
                // on screen would invite more, but the word must not move while the learner watches it.
                keyboard
                    .opacity(isLocked ? 0 : 1)
                    .allowsHitTesting(!isLocked)
                    .accessibilityHidden(isLocked)
            }
            .padding(.vertical, Spacing.xs)
            .animation(motion.animation(MotionTokens.snap), value: run.wagerPick)
            .animation(motion.animation(MotionTokens.snap), value: restored)
            .animation(motion.animation(MotionTokens.snap), value: run.wagerEdits)
            .animation(motion.animation(MotionTokens.snap), value: run.phase)
            .animation(motion.animation(MotionTokens.snap), value: isHolding)
        }
        .scrollClipDisabled()
        .onChange(of: isHolding, initial: true) { _, holding in
            if holding {
                if !motion.reduceMotion { sweeps += 1 }
                return
            }
            guard isLocked else { return }
            if !motion.reduceMotion { reveals += 1 }
            guard isLost else { return }
            Task {
                try? await Task.sleep(for: .seconds(MotionTokens.wagerAnswerDelay))
                motion.perform(MotionTokens.snap) { showsAnswer = true }
            }
        }
    }

    /// The lesson's spelling keyboard (the surgery task's), the same for every letter: any letter or "Remove", so nothing
    /// offered tells whether the letter is wrong. Dimmed until a letter is picked. Nothing is judged until "This word is right".
    private var keyboard: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.xs) {
                Eyebrow(text: "Replace with")
                Spacer(minLength: Spacing.xs)
                TextLink(title: "Undo", color: run.canUndoWagerEdit ? .link : .ink300, systemImage: "arrow.uturn.backward") { undo() }
                    .disabled(!run.canUndoWagerEdit)
                    // Full touch target without making the label row taller.
                    .frame(minHeight: Spacing.minTouchTarget)
                    .padding(.vertical, -(Spacing.minTouchTarget - Spacing.l) / 2)
            }
            .padding(.horizontal, Spacing.xxs)
            LetterKeyboard(isEnabled: run.wagerPick != nil, onLetter: { store.pickWagerFix($0) }, onDelete: { store.pickWagerFix("") })
        }
        .padding(.vertical, Spacing.s)
        .padding(.horizontal, Spacing.xs)
        .cardSurface()
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func undo() {
        guard let index = store.undoWagerEdit(), let letter = store.run?.wagerLetters[index] else { return }
        AccessibilityNotification.Announcement(String(localized: "Undone: letter \(letter), position \(index + 1)", bundle: .appLanguage)).post()
        restored = index
        Task {
            try? await Task.sleep(for: Self.restoredHold)
            if restored == index { restored = nil }
        }
    }

    /// While answering: the learner's letters, replaced ones tinted, removed ones gone. Locked in: Ink 300 under the sweep.
    /// Spelled right: all Green.
    @ViewBuilder
    private func letterButton(_ index: Int) -> some View {
        let text = run.wagerLetters[index]
        // A removed letter leaves the word, which closes up and reads as it will be judged; "Undo" brings it back.
        if !text.isEmpty {
            let isSelected = !isLocked && (run.wagerPick == index || restored == index)
            let isEdited = run.wagerEdits[index] != nil
            Button {
                store.tapWagerLetter(index)
            } label: {
                KeyframeAnimator(initialValue: 0.0, trigger: sweeps) { glow in
                    LetterBox(
                        text: text,
                        tone: isHolding ? .waiting : isSpelled ? .correct : isEdited || isSelected ? .tinted : .plain,
                        isSelected: isSelected,
                        glow: isHolding ? glow : 0
                    )
                } keyframes: { _ in
                    LinearKeyframe(0.0, duration: sweepDelay(index))
                    CubicKeyframe(1.0, duration: MotionTokens.wagerSweepLetter * 0.4)
                    CubicKeyframe(0.0, duration: MotionTokens.wagerSweepLetter * 0.6)
                }
                .modifier(Pop(trigger: reveals, isOn: isSpelled))
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!isLocked)
            .accessibilityLabel(Text("Letter \(index + 1) of \(wager.letters.count), \(text)"))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }

    /// When the light reaches this letter: after the silence, left to right, slowing down toward the end of the word.
    private func sweepDelay(_ index: Int) -> Double {
        let shown = run.wagerLetters.indices.filter { !run.wagerLetters[$0].isEmpty }
        let position = Double(shown.firstIndex(of: index) ?? 0), last = Double(max(shown.count - 1, 1))
        let travel = MotionTokens.wagerSpellingSweep - MotionTokens.wagerSweepLetter
        return MotionTokens.wagerSpellingSilence + pow(position / last, 1.35) * travel
    }

    /// One place of a lost word. Before `showsAnswer`: the learner's letters, marked. After: the right letters in the wrong places.
    @ViewBuilder
    private func resultBox(_ slot: DailyChallengeSet.Wager.Slot) -> some View {
        let isWrong = slot.mark != .plain && slot.mark != .fixed
        let text = switch slot.mark {
        case .plain, .fixed, .extra: slot.mine
        case .wrong: showsAnswer ? slot.right : slot.mine
        case .missing: showsAnswer ? slot.right : ""
        }
        LetterBox(
            text: text,
            tone: slot.mark == .plain ? .plain : slot.mark == .fixed ? .correct : .wrong,
            isDashed: slot.mark == .missing && !showsAnswer,
            isStruck: slot.mark == .extra && showsAnswer
        )
        .modifier(Pop(trigger: reveals, isOn: slot.mark == .fixed))
        .modifier(ShakeEffect(animatableData: isWrong && reveals > 0 ? 1 : 0))
        .animation(motion.travel(MotionTokens.shake), value: reveals)
        .accessibilityElement()
        .accessibilityLabel(Text("Letter \(slot.index + 1) of \(wager.letters.count), \(slot.right.isEmpty ? slot.mine : slot.right)"))
    }
}

/// A short bounce on each `trigger` change, for the places that just came out right.
private struct Pop: ViewModifier {
    let trigger: Int
    let isOn: Bool

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 1.0, trigger: trigger) { view, scale in
            view.scaleEffect(isOn ? scale : 1)
        } keyframes: { _ in
            CubicKeyframe(1.08, duration: 0.17)
            CubicKeyframe(1.0, duration: 0.21)
        }
    }
}

/// One light passing over a tile while the wager's result is held back: the same "being judged" look as a recording being
/// scored (`RecordingPromptStyle.scoring`).
private struct SweepBand: View {
    let delay: Double
    let duration: Double
    @Environment(\.motion) private var motion
    @State private var progress: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let band = geometry.size.width * 0.6
            LinearGradient(colors: [.white.opacity(0), .white.opacity(0.9), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: band)
                .offset(x: -band + progress * (geometry.size.width + band))
        }
        .clipShape(RoundedRectangle(cornerRadius: Radii.tile, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            motion.perform(.easeOut(duration: duration).delay(delay)) { progress = 1 }
        }
    }
}
