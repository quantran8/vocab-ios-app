import SwiftUI
import UIKit

/// One run: the header stays, the questions change below it. The wager takes over the whole screen.
struct DailyChallengePlayView: View {
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var confirmsLeave = false

    var body: some View {
        if let run = store.run {
            ZStack {
                if run.phase == .wagerOffer {
                    WagerOfferView(run: run)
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
                    message: store.isOneSetADay
                        ? "You can pick up where you left off until midnight." : "You can pick up where you left off.",
                    cancelTitle: "Keep playing",
                    confirmTitle: "Exit"
                ) {
                    confirmsLeave = false
                    store.leave()
                }
            }
        }
    }

    private func play(_ run: DailyChallengeRun) -> some View {
        VStack(spacing: Spacing.m) {
            HStack(spacing: Spacing.s) {
                CloseRunButton(label: "Exit challenge") { confirmsLeave = true }
                ProgressTrack(fraction: run.progress)
                    .accessibilityHidden(true)
                HeartRow(hearts: run.hearts)
            }
            ScoreLabel(score: run.score, gain: store.gain)

            ZStack {
                stage(run)
                    .id(stageID(run))
                    .transition(motion.stepTransition)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(motion.animation(MotionTokens.transition), value: stageID(run))
        }
        .padding(.horizontal, Spacing.practiceGutter)
        .safeAreaInset(edge: .bottom) { AnswerLabel(run: run) }
        .overlay {
            if run.phase == .wagerAnswered(correct: true) { ConfettiBurst() }
        }
    }

    @ViewBuilder
    private func stage(_ run: DailyChallengeRun) -> some View {
        if run.phase == .intro {
            SegmentIntro(segment: run.segment) { store.skipIntro() }
        } else if let question = run.question {
            switch question {
            case .stress(let item): StressStage(run: run, item: item)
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
        case .intro, .question, .wagerOffer, .wagerQuestion, .finished: nil
        }
        if let text { UIAccessibility.post(notification: .announcement, argument: text) }
    }
}

extension DailyChallengeSet.Segment {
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

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            ForEach(0..<DailyChallengeRun.maxHearts, id: \.self) { index in
                HeartIcon(isLost: index >= hearts)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Hearts"))
        .accessibilityValue(Text("\(hearts) of \(DailyChallengeRun.maxHearts)"))
    }
}

/// A lost heart splits down the middle and both halves drop away from its outline.
private struct HeartIcon: View {
    let isLost: Bool
    @Environment(\.motion) private var motion

    var body: some View {
        ZStack {
            Image(systemName: "heart")
                .foregroundStyle(Color.ink300)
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
                Rectangle().scaleEffect(x: 0.5, anchor: leading ? .leading : .trailing)
            }
            .rotationEffect(.degrees(falls ? (leading ? -35 : 35) : 0))
            .offset(x: falls ? (leading ? -8 : 8) : 0, y: falls ? 24 : 0)
            .opacity(isLost ? 0 : 1)
    }
}

private struct ScoreLabel: View {
    let score: Int
    let gain: (points: Int, count: Int)
    @Environment(\.motion) private var motion
    @State private var rising: Int?
    @State private var hasRisen = false
    /// The gain already counted when this label appeared isn't news.
    @State private var seenCount: Int?

    var body: some View {
        Text("Score \(score)")
            .font(Typography.emphasis.monospacedDigit())
            .foregroundStyle(Color.ink)
            .contentTransition(.numericText(value: Double(score)))
            .animation(motion.animation(MotionTokens.snap), value: score)
            .overlay(alignment: .trailing) {
                if let rising, !motion.reduceMotion {
                    Text(verbatim: "+\(rising)")
                        .font(Typography.emphasis)
                        .foregroundStyle(Color.green700)
                        .fixedSize()
                        .offset(x: 44, y: hasRisen ? -16 : 8)
                        .opacity(hasRisen ? 0 : 1)
                        .accessibilityHidden(true)
                }
            }
            .task(id: gain.count) {
                guard let seen = seenCount, gain.count > seen else {
                    seenCount = gain.count
                    return
                }
                seenCount = gain.count
                rising = gain.points
                hasRisen = false
                try? await Task.sleep(for: .seconds(0.05))
                guard !Task.isCancelled else { return }
                withAnimation(motion.travel(MotionTokens.gainRise)) { hasRisen = true }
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
    @Environment(\.motion) private var motion

    var body: some View {
        ZStack {
            if run.question != nil, let correct {
                Label {
                    Text(correct ? "Correct!" : "Not quite")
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

    private var correct: Bool? {
        switch run.phase {
        case .answered(let correct), .wagerAnswered(let correct): correct
        case .intro, .question, .wagerOffer, .wagerQuestion, .finished: nil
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
    let run: DailyChallengeRun
    let item: DailyChallengeSet.StressItem
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var chosen: Int?
    @State private var isSwelling = false

    private var isAnswered: Bool { run.phase != .question && run.phase != .wagerQuestion }

    /// Both prompts are this tall, so the syllables sit in the same place in every question.
    private static let promptHeight: CGFloat = 136

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                ExerciseHeading(
                    "Tap the stressed syllable",
                    subtitle: run.isHeardFirst ? "Listen to the word first." : "You’ll hear the word after you answer."
                )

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
                        .buttonStyle(SyllableTileStyle(text: syllable, state: state(index)))
                        .allowsHitTesting(!isAnswered)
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
        if run.isHeardFirst {
            AudioPlayButton(isSpeaking: false, isAvailable: store.canSpeak, isLarge: true) { store.hear(item.word) }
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
        guard isAnswered else { return .idle }
        if index == item.stressedIndex { return .correct }
        return index == chosen ? .incorrect : .idle
    }

    /// The synthesizer reports no syllable times, so the moment is estimated from the syllable's place in the word.
    private func swell() async {
        guard isAnswered, !motion.reduceMotion else { return }
        let isSilent = run.isHeardFirst && run.phase == .answered(correct: true)
        let delay = isSilent ? 0 : MotionTokens.spokenWord * Double(item.stressedIndex) / Double(item.syllables.count)
        do {
            try await Task.sleep(for: .seconds(delay))
            motion.perform(MotionTokens.stressSwell) { isSwelling = true }
            try await Task.sleep(for: .seconds(MotionTokens.stressSwellHold))
        } catch {}
        motion.perform(MotionTokens.stressSwell) { isSwelling = false }
    }
}

private struct SyllableTileStyle: ButtonStyle {
    let text: String
    let state: WordTileVisualState

    func makeBody(configuration: Configuration) -> some View {
        WordTile(
            text: text,
            visualState: configuration.isPressed && state == .idle ? .pressed : state,
            minHeight: Spacing.matchTileMinHeight,
            font: Typography.tileLarge
        )
    }
}

// MARK: - Spelling

/// The surgery task's letters and flight, with three fixes in place of its keyboard so a fix is one tap.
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

    private var isAnswered: Bool { run.phase != .question && run.phase != .wagerQuestion }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                ExerciseHeading(title: run.foundLetter ? Text("Pick the fix") : Text("Tap the wrong letter"))
                if !run.isWager {
                    MeaningCueText(text: item.meaning)
                }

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
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Eyebrow(text: "Replace with")
                .padding(.horizontal, Spacing.xxs)
            HStack(spacing: Spacing.xs) {
                ForEach(item.fixes, id: \.self) { fix in
                    fixKey(fix)
                }
            }
        }
        .padding(.vertical, Spacing.s)
        .padding(.horizontal, Spacing.xs)
        .cardSurface()
    }

    /// A key of the surgery keyboard, wide enough for three in a row.
    private func fixKey(_ fix: String) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radii.badge, style: .continuous)
        let isRight = isAnswered && fix == item.correctFix
        let isWrong = isAnswered && fix == pickedFix && !isRight
        return Button {
            pickedFix = fix
            store.pickFix(fix)
        } label: {
            (fix.isEmpty ? Text("Remove") : Text(verbatim: fix))
                .font(Typography.tileLarge)
                .foregroundStyle(isRight ? Color.successInk : (isWrong ? Color.errorInk : Color.ink))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: Spacing.buttonHeight)
                .background(isRight ? Color.green100 : (isWrong ? Color.coral100 : Color.neutralSurface), in: shape)
                .contentShape(shape)
        }
        .buttonStyle(PressScaleButtonStyle())
        .trackLetterFrame(.key(fix))
        .allowsHitTesting(!isAnswered)
        .modifier(ShakeEffect(animatableData: isWrong ? 1 : 0))
        .animation(motion.travel(MotionTokens.shake), value: isWrong)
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

// MARK: - Wager

/// Dark and bare: only the score and the two ways on. The kind of question is known before deciding, the word is not.
private struct WagerOfferView: View {
    let run: DailyChallengeRun
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var beats = false

    var body: some View {
        ZStack {
            Color.ink900.ignoresSafeArea()
            VStack(spacing: Spacing.l) {
                Spacer()
                Text("One last question?")
                    .font(Typography.screenTitle)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: "\(run.score)")
                    .font(Typography.scoreHero.monospacedDigit())
                    .foregroundStyle(Color.reward)
                    .scaleEffect(beats ? 1.06 : 1)
                    .accessibilityLabel(Text("Score \(run.score)"))
                kind
                    .font(Typography.body)
                    .foregroundStyle(Color.ink300)
                VStack(spacing: Spacing.s) {
                    outcome("If you’re right", run.score + run.stake, color: .green400)
                    outcome("If you’re wrong", run.score - run.stake, color: .coral400)
                }
                .padding(Spacing.m)
                .background(Color.ink800, in: RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
                Spacer()
                VStack(spacing: Spacing.s) {
                    PrimaryButton(title: "Play on", kind: .practice) { store.decideWager(plays: true) }
                    SecondaryButton(title: "Stop with \(run.score)", kind: .outline) { store.decideWager(plays: false) }
                }
            }
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.m)
        }
        .onAppear {
            guard !motion.reduceMotion else { return }
            withAnimation(.easeInOut(duration: MotionTokens.wagerPulse / 2).repeatForever(autoreverses: true)) { beats = true }
        }
    }

    private var kind: Text {
        if let item = run.content.wager.stress {
            return Text("Word stress · syllables: \(item.syllables.count)")
        }
        return Text("Spelling · no meaning shown")
    }

    private func outcome(_ label: LocalizedStringKey, _ points: Int, color: Color) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(verbatim: "\(points)")
                .fontWeight(.heavy)
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .font(Typography.body)
        .accessibilityElement(children: .combine)
    }
}
