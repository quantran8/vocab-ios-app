import SwiftUI

/// The Practice Lab trial of the Daily Challenge: today's set, the run and its results (docs/daily-challenge.md).
struct DailyChallengeView: View {
    let onClose: () -> Void
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Color.canvas.ignoresSafeArea()
            switch store.screen {
            case .home:
                DailyChallengeHome(onClose: onClose)
                    .transition(motion.routeTransition)
            case .playing:
                DailyChallengePlayView()
                    .transition(motion.routeTransition)
            case .results:
                if let run = store.finishedRun {
                    DailyChallengeResults(run: run)
                        .transition(motion.routeTransition)
                }
            }
        }
        .animation(motion.animation(MotionTokens.transition), value: store.screen)
        .actionContext(.practice)
        .onAppear { store.open() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.becameActive() }
        }
    }
}

// MARK: - Home

private struct DailyChallengeHome: View {
    let onClose: () -> Void
    @Environment(DailyChallengeStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                VStack(spacing: Spacing.xs) {
                    Text("Set \(store.setNumber) of \(store.setCount)")
                        .font(Typography.eyebrow)
                        .tracking(Typography.eyebrowTracking)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.mutedInk)
                    Text("Daily Challenge")
                        .font(Typography.display)
                        .tracking(Typography.displayTracking)
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                }

                ChallengePicture(pieces: store.pieces, isLanded: true)

                if store.closedAtMidnight {
                    Text("Your last set closed at midnight before you finished it. You keep all your pieces.")
                        .font(Typography.secondary)
                        .foregroundStyle(Color.bodyInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: Spacing.s) {
                    rule("heart.fill", "You have 3 hearts. Each mistake costs one. There’s no timer.")
                    rule("puzzlepiece.fill", "Finish to earn one picture piece, whatever your score.")
                    if let best = store.bestScore {
                        HStack(spacing: Spacing.s) {
                            ruleIcon("trophy.fill")
                            Text("Best score")
                            Spacer()
                            Text(verbatim: "\(best)").fontWeight(.bold).monospacedDigit()
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .font(Typography.secondary)
                .foregroundStyle(Color.ink)
                .padding(Spacing.m)
                .cardSurface()

                if !store.entries.isEmpty {
                    ShareLink(item: store.trialLog) {
                        Label("Share trial results", systemImage: "square.and.arrow.up")
                            .font(Typography.actionSmall)
                            .foregroundStyle(Color.link)
                            .frame(minHeight: Spacing.minTouchTarget)
                    }
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, Spacing.m)
        }
        .safeAreaInset(edge: .top) {
            HStack {
                CloseRunButton(label: "Back to Lab", action: onClose)
                Spacer()
            }
            .padding(.horizontal, Spacing.screenGutter)
            .background(Color.canvas)
        }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar { action }
        }
    }

    @ViewBuilder
    private var action: some View {
        switch store.status {
        case .ready:
            PrimaryButton(title: "Start", shimmers: true, kind: .practice) { store.play() }
        case .inProgress:
            PrimaryButton(title: "Keep playing", kind: .practice) { store.play() }
        case .doneToday:
            VStack(spacing: Spacing.s) {
                Text("Done for today. A new set opens tomorrow.")
                    .font(Typography.secondary)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
                PrimaryButton(title: "Done", action: onClose)
            }
        case .allPlayed:
            VStack(spacing: Spacing.s) {
                Text("You’ve played every set. Starting over clears your pieces and best score.")
                    .font(Typography.secondary)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Start over from set 1") { store.startOver() }
            }
        }
    }

    private func rule(_ systemImage: String, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            ruleIcon(systemImage)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func ruleIcon(_ systemImage: String) -> some View {
        Image(systemName: systemImage)
            .foregroundStyle(systemImage == "heart.fill" ? Color.error : Color.reward)
            .frame(width: 24)
            .accessibilityHidden(true)
    }
}

// MARK: - Picture

/// A picture in five pieces: two on top, three below. Missing pieces are outlines, so the count shows but not the picture.
struct ChallengePicture: View {
    /// Every piece ever earned, the newest included.
    let pieces: Int
    /// False while the newest piece is still on its way.
    let isLanded: Bool
    var side: CGFloat = 220
    @Environment(\.motion) private var motion

    private static let pictures: [Illustration] = [.cardStack, .planner]
    private static let cells: [CGRect] = [
        CGRect(x: 0, y: 0, width: 0.45, height: 0.5),
        CGRect(x: 0.45, y: 0, width: 0.55, height: 0.5),
        CGRect(x: 0, y: 0.5, width: 0.34, height: 0.5),
        CGRect(x: 0.34, y: 0.5, width: 0.33, height: 0.5),
        CGRect(x: 0.67, y: 0.5, width: 0.33, height: 0.5),
    ]

    var body: some View {
        let total = DailyChallengeStore.piecesPerPicture
        // A just finished picture stays up until the next piece is earned.
        let pictureIndex = max(pieces - 1, 0) / total
        let placed = pieces - pictureIndex * total
        let shown = isLanded ? placed : placed - 1
        let isComplete = shown == total
        let art = Self.pictures[pictureIndex % Self.pictures.count]

        VStack(spacing: Spacing.s) {
            ZStack(alignment: .topLeading) {
                ForEach(Self.cells.indices, id: \.self) { index in
                    if index >= shown {
                        outline(Self.cells[index])
                    }
                }
                ForEach(0..<placed, id: \.self) { index in
                    let isIncoming = index >= shown
                    picture(art)
                        .mask(alignment: .topLeading) { piece(Self.cells[index], gap: isComplete ? 0 : 2) }
                        .offset(y: isIncoming && !motion.reduceMotion ? side : 0)
                        .opacity(isIncoming ? 0 : 1)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
            .environment(\.layoutDirection, .leftToRight)
            .animation(motion.animation(MotionTokens.entrance), value: shown)

            Text("Pieces: \(shown) of \(total)")
                .font(Typography.secondary.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.rewardInk)
        }
        .accessibilityElement(children: .combine)
    }

    private func picture(_ art: Illustration) -> some View {
        IllustrationImage(art: art)
            .padding(Spacing.m)
            .frame(width: side, height: side)
            .background(art.tileColor)
    }

    private func piece(_ cell: CGRect, gap: CGFloat) -> some View {
        Rectangle()
            .frame(width: cell.width * side - gap * 2, height: cell.height * side - gap * 2)
            .offset(x: cell.minX * side + gap, y: cell.minY * side + gap)
    }

    private func outline(_ cell: CGRect) -> some View {
        RoundedRectangle(cornerRadius: Radii.badge, style: .continuous)
            .fill(Color.quietSurface)
            .strokeBorder(Color.stroke, style: StrokeStyle(lineWidth: Borders.card, dash: [6, 5]))
            .frame(width: cell.width * side - 4, height: cell.height * side - 4)
            .offset(x: cell.minX * side + 2, y: cell.minY * side + 2)
    }
}

// MARK: - Results

private struct DailyChallengeResults: View {
    let run: DailyChallengeRun
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                ChallengePicture(pieces: store.pieces, isLanded: store.pieceLanded)

                VStack(spacing: Spacing.xs) {
                    if store.isNewBest {
                        Chip(text: "New best!", fill: .reward)
                    }
                    Text(headline)
                        .font(Typography.display)
                        .tracking(Typography.displayTracking)
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text("Score \(run.score)")
                        .font(Typography.stat.monospacedDigit())
                        .foregroundStyle(Color.interactive)
                }

                if run.missedWords.isEmpty {
                    Text("No mistakes.")
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                } else {
                    missedWords
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, Spacing.l)
        }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                VStack(spacing: Spacing.s) {
                    switch store.status {
                    case .ready, .inProgress:
                        PrimaryButton(title: "Next set") { store.playNext() }
                        SecondaryButton(title: "Done") { store.closeResults() }
                    case .doneToday:
                        note("A new set opens tomorrow.")
                        PrimaryButton(title: "Done") { store.closeResults() }
                    case .allPlayed:
                        note("You’ve played every set.")
                        PrimaryButton(title: "Done") { store.closeResults() }
                    }
                }
            }
        }
        .overlay {
            if store.celebratesPicture, !motion.reduceMotion {
                ZStack {
                    SyllieCelebrationView().ignoresSafeArea()
                    ConfettiBurst()
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .transition(.opacity)
            }
        }
        .animation(motion.animation(MotionTokens.transition), value: store.celebratesPicture)
    }

    private var headline: LocalizedStringKey {
        if store.pieceLanded, store.pieces.isMultiple(of: DailyChallengeStore.piecesPerPicture) { return "Picture complete!" }
        return run.isOutOfHearts ? "Out of hearts" : "Challenge done"
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(Typography.secondary)
            .foregroundStyle(Color.bodyInk)
            .multilineTextAlignment(.center)
    }

    private var missedWords: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Words to look at again")
                .font(Typography.sectionTitle)
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(run.missedWords.enumerated()), id: \.element) { index, word in
                    if index > 0 { CardDivider() }
                    HStack(spacing: Spacing.s) {
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Text(verbatim: word)
                                .font(Typography.emphasis)
                                .foregroundStyle(Color.ink)
                            Text(verbatim: run.content.answer(for: word))
                                .font(Typography.secondary)
                                .foregroundStyle(Color.bodyInk)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        AudioPlayButton(isSpeaking: false, isAvailable: store.canSpeak) { store.hear(word) }
                    }
                    .padding(Spacing.m)
                }
            }
            .cardSurface()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
