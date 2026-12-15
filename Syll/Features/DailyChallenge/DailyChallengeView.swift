import SwiftUI

extension EnvironmentValues {
    /// The Practice Lab's trial, beside the live game (`DailyChallengeStore` in the environment).
    @Entry var labPuzzle: DailyChallengeStore?
}

/// The Puzzle Challenge, full screen (docs/daily-challenge.md; flow 10 in design/ui-design-mockup/ui-mockup.html). The same screens serve the
/// live game and the Practice Lab's trial; the store in the environment decides which.
struct DailyChallengeView: View {
    var startsAt: DailyChallengeStore.Screen = .home
    /// Pushed onto Home's stack: the main screen leaves by the system back button; every other screen hides the bar and
    /// the back swipe, so a turn can't be left by accident, and keeps its own ✕ or back.
    var isPushed = false
    /// Today's lesson, for "Study now". Nil in the Lab.
    var onStudy: (() -> Void)?
    let onClose: () -> Void
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion

    var body: some View {
        ZStack {
            Color.canvas.ignoresSafeArea()
            screen
                .transition(motion.routeTransition)
        }
        .animation(motion.animation(MotionTokens.transition), value: store.screen)
        .toolbar(isPushed && store.screen == .home ? .visible : .hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(isPushed && store.screen != .home)
        .environment(\.puzzleIsPushed, isPushed)
        .actionContext(.practice)
        .task { await store.open(at: startsAt) }
        .fullScreenCover(isPresented: Binding(get: { store.isCollectionPresented }, set: { store.isCollectionPresented = $0 })) {
            PuzzleCollectionView(isSheet: true) { store.isCollectionPresented = false }
                .environment(store)
        }
        // While the replay sheet is up, the sample ad opens from the sheet instead.
        .fullScreenCover(isPresented: Binding(get: { store.isShowingAd && !store.offersReplay }, set: { if !$0 { Task { await store.closeAd() } } })) {
            SampleAdView { Task { await store.closeAd() } }
        }
    }

    @ViewBuilder
    private var screen: some View {
        switch store.screen {
        case .home:
            if store.snapshot == nil {
                LoadingHome(onClose: onClose, failed: store.loadFailed) { Task { await store.refresh() } }
            } else if store.isSetComplete {
                CompletedSetHome(onClose: onClose)
            } else {
                PuzzleHome(onClose: onClose, onStudy: onStudy)
            }
        case .playing:
            DailyChallengePlayView()
        case .saving:
            SavingView()
        case .placing:
            PuzzlePlacingView()
        case .setComplete:
            SetCompleteView()
        case .results:
            if let run = store.finishedRun { PuzzleResults(run: run) }
        case .collection:
            // Only when the game opens on it (from the Profile): back closes the game, as before.
            PuzzleCollectionView(onBack: onClose)
        }
    }
}

// MARK: - Main screen

/// Before the first answer: the shape of the main screen in grey.
private struct LoadingHome: View {
    let onClose: () -> Void
    let failed: Bool
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            SheetTitle("Puzzle Challenge")
            if failed {
                VStack(spacing: Spacing.m) {
                    Text("Couldn’t load the challenge. Check your connection and try again.")
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                        .multilineTextAlignment(.center)
                    SecondaryButton(title: "Try again", action: onRetry)
                }
                .padding(.top, Spacing.xl)
            } else {
                VStack(spacing: Spacing.m) {
                    SkeletonBlock(width: 190, height: 190, radius: Radii.card)
                    SkeletonLine(font: Typography.secondary, width: 120)
                    SkeletonLine(font: Typography.secondary, width: 240)
                    SkeletonLine(font: Typography.secondary, width: 200)
                }
                .frame(maxWidth: .infinity)
                .padding(Spacing.m)
                .skeletonSweep()
                .cardSurface()
                .skeletonAccessibility()
            }
            Spacer()
        }
        .padding(.horizontal, Spacing.screenGutter)
        .padding(.top, Spacing.xs)
        .safeAreaInset(edge: .top) { PuzzleTopBar(onClose: onClose) }
    }
}

/// Two parts: the turn, and a look at the collection.
private struct PuzzleHome: View {
    let onClose: () -> Void
    let onStudy: (() -> Void)?
    @Environment(DailyChallengeStore.self) private var store

    private static let pictureSide: CGFloat = 190

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                SheetTitle("Puzzle Challenge")
                turn
                if let board = store.board {
                    PuzzleShelf(board: board) { store.presentCollection() }
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, Spacing.xs)
        }
        .safeAreaInset(edge: .top) { PuzzleTopBar(onClose: onClose) }
        .safeAreaInset(edge: .bottom) { PinnedActionBar { action } }
    }

    private var turn: some View {
        VStack(spacing: Spacing.s) {
            if let board = store.board, board.pictures.indices.contains(store.currentPicture) {
                let picture = board.pictures[store.currentPicture]
                VStack(spacing: Spacing.xs) {
                    PuzzlePictureView(picture: picture, placed: picture.placed, side: Self.pictureSide)
                    PuzzleCaption(picture: picture, placed: picture.placed.count)
                }
                .accessibilityElement(children: .combine)
                CardDivider()
            }
            VStack(alignment: .leading, spacing: Spacing.s) {
                status
                row("heart.fill", Color.error) { Text("3 hearts. Each mistake costs one.") }
                row("puzzlepiece.fill", Color.reward) { Text("Clear all three rounds to place a piece.") }
            }
            .font(Typography.secondary)
            .foregroundStyle(Color.ink)
        }
        .padding(Spacing.m)
        .cardSurface()
    }

    @ViewBuilder
    private var status: some View {
        switch store.status {
        case .ready, .inProgress:
            if let content = store.upcoming {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    row("square.stack.3d.up", Color.interactive) { Text("This turn: \(contents(content))") }
                    InfoPopoverButton(text: why, accessibilityLabel: "How the words are picked")
                        .padding(.trailing, -Spacing.s)
                }
            }
        case .placePiece:
            row("puzzlepiece", Color.interactive) { Text("A piece is waiting for its place").fontWeight(.bold) }
        case .replay:
            row("arrow.counterclockwise", Color.interactive) {
                if let segment = store.replaySegment {
                    Text("One more try at the “\(segment.name)” round, with 3 new hearts").fontWeight(.bold)
                } else {
                    Text("One more try left, with 3 new hearts").fontWeight(.bold)
                }
            }
        case .waiting(let days, let today):
            row("calendar", Color.interactive) { StudyDaysText(days: days, studyTodayCounts: today).fontWeight(.bold) }
        case .locked(let words):
            row("lock", Color.mutedInk) { Text("Learn \(words) more words to unlock").fontWeight(.bold) }
        case .hidden:
            EmptyView()
        }
    }

    /// The ⓘ: why words repeat or the turn is short, only when it is so.
    private var why: LocalizedStringKey {
        switch (store.notice?.repeatsWords ?? false, store.notice?.isShort ?? false) {
        case (true, true):
            "Questions come from words you’ve learned. Some words come back because few of your words fit yet: learning new ones brings others. This turn is shorter because not enough of your words fit every round yet."
        case (true, false):
            "Questions come from words you’ve learned. Some words come back because few of your words fit yet: learning new ones brings others."
        case (false, true):
            "Questions come from words you’ve learned. This turn is shorter because not enough of your words fit every round yet."
        case (false, false):
            "Questions come from words you’ve learned."
        }
    }

    private func contents(_ content: DailyChallengeSet) -> String {
        var parts = [String(localized: "\(content.pairs.count) word pairs", bundle: .appLanguage)]
        if !content.stress.isEmpty { parts.append(String(localized: "\(content.stress.count) stress questions", bundle: .appLanguage)) }
        if !content.spelling.isEmpty { parts.append(String(localized: "\(content.spelling.count) spelling questions", bundle: .appLanguage)) }
        if store.upcomingHasWager { parts.append(String(localized: "1 wager", bundle: .appLanguage)) }
        return parts.formatted(.list(type: .and, width: .narrow).locale(AppLanguage.active.locale))
    }

    private func row(_ systemImage: String, _ color: Color, @ViewBuilder text: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            Image(systemName: systemImage)
                .fontWeight(.semibold)
                .foregroundStyle(color)
                .frame(width: 24)
                .accessibilityHidden(true)
            text()
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var action: some View {
        switch store.status {
        case .placePiece:
            PrimaryButton(title: "Place it") { store.startPlacing() }
        case .ready:
            PrimaryButton(title: "Start", shimmers: true, kind: .practice) { Task { await store.play() } }
                .disabled(store.isOpening)
        case .inProgress:
            PrimaryButton(title: "Keep playing", kind: .practice) { Task { await store.play() } }
                .disabled(store.isOpening)
        case .replay:
            VStack(spacing: Spacing.s) {
                ReplayButton()
                if store.isLab {
                    SecondaryButton(title: "Next turn") { Task { await store.skipReplay() } }
                }
            }
        case .waiting(let days, let today):
            if days == 1, today, let onStudy {
                PrimaryButton(title: "Study now", kind: .practice, action: onStudy)
            } else {
                PrimaryButton(title: "Done", action: onClose)
            }
        case .locked, .hidden:
            PrimaryButton(title: "Done", action: onClose)
        }
    }
}

/// Once the set is complete there is no picture in progress and no rules: the finished set is the screen.
private struct CompletedSetHome: View {
    let onClose: () -> Void
    @Environment(DailyChallengeStore.self) private var store

    private static let posterWidth: CGFloat = 256

    var body: some View {
        ScrollView {
            if let board = store.board {
                VStack(spacing: Spacing.l) {
                    VStack(spacing: Spacing.s) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color.sun600)
                            .frame(width: 48, height: 48)
                            .background(Color.sun100, in: Circle())
                            .accessibilityHidden(true)
                        SheetTitle("You’ve collected the whole \(board.id) set")
                        Text("\(board.pictures.count) pictures, \(board.pieceCount) pieces, all placed by you")
                            .font(Typography.secondary)
                            .monospacedDigit()
                            .foregroundStyle(Color.bodyInk)
                    }
                    .multilineTextAlignment(.center)
                    PuzzlePoster(board: board, width: Self.posterWidth)
                        .padding(Spacing.s)
                        .background(Color.rewardSurface, in: RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: Radii.card, style: .continuous)
                                .strokeBorder(Color.sun400, lineWidth: Borders.card)
                        }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.vertical, Spacing.xs)
            }
        }
        .safeAreaInset(edge: .top) { PuzzleTopBar(onClose: onClose) }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                VStack(spacing: Spacing.s) {
                    PrimaryButton(title: "See the collection") { store.presentCollection() }
                    switch store.status {
                    case .ready: SecondaryButton(title: "Play a turn") { Task { await store.play() } }
                    case .inProgress: SecondaryButton(title: "Keep playing") { Task { await store.play() } }
                    case .hidden, .locked, .placePiece, .replay, .waiting: EmptyView()
                    }
                }
            }
        }
    }
}

/// Close; in the Lab, also the shortcuts to states that take weeks to reach. Pushed, the navigation bar's back replaces ✕.
private struct PuzzleTopBar: View {
    let onClose: () -> Void
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.puzzleIsPushed) private var isPushed

    var body: some View {
        HStack {
            if !isPushed {
                CloseRunButton(label: store.isLab ? "Back to Lab" : "Close", action: onClose)
            }
            Spacer()
            if store.isLab { labTools }
        }
        .padding(.horizontal, Spacing.screenGutter)
        .background(Color.canvas)
    }

    private var labTools: some View {
        Menu {
            Button("Skip to this picture’s last piece", systemImage: "puzzlepiece") { Task { await store.skipAhead(wholeSet: false) } }
            Button("Skip to the set’s last piece", systemImage: "square.grid.3x3") { Task { await store.skipAhead(wholeSet: true) } }
            Toggle("Play as Premium", systemImage: "crown", isOn: Binding(get: { store.isPremium }, set: { store.isPremium = $0 }))
            if !store.entries.isEmpty {
                ShareLink(item: store.trialLog) { Label("Share trial results", systemImage: "square.and.arrow.up") }
            }
            Button("Start over", systemImage: "trash", role: .destructive) { Task { await store.startOver() } }
        } label: {
            IconButtonLabel(systemImage: "flask")
        }
        .accessibilityLabel(Text("Lab tools"))
    }
}

// MARK: - A second try

struct ReplayButton: View {
    @Environment(DailyChallengeStore.self) private var store

    var body: some View {
        if case .replay(needsAd: true) = store.status {
            Button { Task { await store.askForReplay() } } label: {
                ActionButtonLabel(title: "Watch an ad to play again", systemImage: "play.rectangle", iconLeading: true)
            }
            .buttonStyle(ActionButtonStyle(kind: .practice))
            .disabled(store.isOpening)
        } else {
            PrimaryButton(title: "Play again", kind: .practice) { Task { await store.askForReplay() } }
                .disabled(store.isOpening)
        }
    }
}

/// Stands in for the rewarded ad; the Lab loads no ads.
struct SampleAdView: View {
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: Spacing.l) {
            Spacer()
            Image(systemName: "play.rectangle")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(Color.ink400)
                .accessibilityHidden(true)
            Text("Sample ad")
                .font(Typography.screenTitle)
                .foregroundStyle(Color.ink)
            Spacer()
            PrimaryButton(title: "Continue", action: onClose)
        }
        .padding(.horizontal, Spacing.screenGutter)
        .padding(.bottom, Spacing.m)
        .frame(maxWidth: .infinity)
        .background(Color.quietSurface)
        .interactiveDismissDisabled()
    }
}

// MARK: - After the last answer

/// The result on its way to the server. Pieces are placed only once it has arrived.
private struct SavingView: View {
    @Environment(DailyChallengeStore.self) private var store

    var body: some View {
        VStack(spacing: Spacing.m) {
            Spacer()
            if store.saving == .failed {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Color.mutedInk)
                    .accessibilityHidden(true)
                Text("Your turn is saved on this phone. It will be sent once you’re back online.")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
            } else {
                ProgressView()
                Text("Saving your turn…")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.screenGutter)
        .safeAreaInset(edge: .bottom) {
            if store.saving == .failed {
                PinnedActionBar {
                    VStack(spacing: Spacing.s) {
                        PrimaryButton(title: "Try again") { Task { await store.sendPending() } }
                        SecondaryButton(title: "Later") { store.goHome() }
                    }
                }
            }
        }
    }
}

/// Right after the last piece of the last picture. Happens once per set.
private struct SetCompleteView: View {
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var isShown = false

    private static let stagger = 0.09

    var body: some View {
        ScrollView {
            if let board = store.board {
                VStack(spacing: Spacing.l) {
                    VStack(spacing: Spacing.xs) {
                        ScreenTitle("Congratulations!")
                        Text("You’ve collected the whole \(board.id) set")
                            .font(Typography.ipaCard)
                            .foregroundStyle(Color.bodyInk)
                    }
                    .multilineTextAlignment(.center)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.gridGutter), count: 3), spacing: Spacing.gridGutter) {
                        ForEach(Array(board.pictures.enumerated()), id: \.offset) { index, picture in
                            Color.ink100
                                .aspectRatio(1, contentMode: .fit)
                                .overlay {
                                    GeometryReader { PuzzlePainting(art: picture.art, side: $0.size.width) }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: Radii.tile, style: .continuous))
                                .scaleEffect(isShown || motion.reduceMotion ? 1 : 0.8)
                                .opacity(isShown ? 1 : 0)
                                .animation(motion.animation(MotionTokens.entrance.delay(Double(index) * Self.stagger)), value: isShown)
                                .accessibilityElement()
                                .accessibilityLabel(Text(verbatim: picture.name(in: .active)))
                        }
                    }
                }
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.vertical, Spacing.l)
            }
        }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar { PrimaryButton(title: "Continue") { store.showResults() } }
        }
        .overlay { ConfettiBurst(style: .rain) }
        .onAppear { isShown = true }
    }
}

/// What to look at again, then how to go on.
private struct PuzzleResults: View {
    let run: DailyChallengeRun
    @Environment(DailyChallengeStore.self) private var store

    private static let pictureSide: CGFloat = 220

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.l) {
                if store.placedCount > 0, run.pieces > 0, let board = store.board, board.pictures.indices.contains(store.shownPicture) {
                    let picture = board.pictures[store.shownPicture]
                    VStack(spacing: Spacing.s) {
                        PuzzlePictureView(picture: picture, placed: picture.placed, side: Self.pictureSide)
                        PuzzleCaption(picture: picture, placed: picture.placed.count)
                    }
                    .accessibilityElement(children: .combine)
                }
                VStack(spacing: Spacing.xs) {
                    if let reaction {
                        SyllieReactionView(reaction: reaction)
                            .frame(width: 120, height: 120)
                            .accessibilityHidden(true)
                    }
                    title
                        .font(Typography.display)
                        .tracking(Typography.displayTracking)
                        .foregroundStyle(Color.ink)
                        .accessibilityAddTraits(.isHeader)
                    if let message {
                        Text(message)
                            .font(Typography.body)
                            .foregroundStyle(Color.bodyInk)
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                if !run.missed.isEmpty { missedWords }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, Spacing.l)
        }
        .safeAreaInset(edge: .bottom) { PinnedActionBar { actions } }
    }

    private var isReplayOffered: Bool {
        if case .replay = store.status { return true }
        return false
    }

    /// Syllie reacts to a turn without a piece, the way he does to a wrong answer (flow 10.14a–c).
    private var reaction: SyllieMood? {
        switch run.outcome {
        case .outOfHearts: .oopsSquish
        case .wagerLost: .oopsSlip
        case .cleared, .wagerWon, nil: nil
        }
    }

    private var title: Text {
        switch run.outcome {
        case .outOfHearts: Text("Too bad, you’re out of hearts")
        case .wagerLost: Text("So close, nearly two pieces")
        case .cleared, .wagerWon, nil:
            run.pieces > 0 ? Text("You placed \(run.pieces) pieces") : Text("All three rounds cleared!")
        }
    }

    private var message: LocalizedStringKey? {
        switch run.outcome {
        case .outOfHearts where isReplayOffered: "No piece yet. Look at these words again, then have another go."
        case .outOfHearts, .wagerLost: run.earnsPieces ? "No piece this turn." : nil
        case .cleared, .wagerWon, nil: run.missed.isEmpty ? "No mistakes. Brilliant!" : nil
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: Spacing.s) {
            if isReplayOffered {
                note { ReplayRoundText(segment: store.replaySegment) }
                ReplayButton()
                SecondaryButton(title: "Later") { store.goHome() }
            } else if store.isLab {
                // The Lab plays on: the next turn is open at once.
                PrimaryButton(title: "Next turn", kind: .practice) { Task { await store.playNext() } }
                SecondaryButton(title: "Done") { store.goHome() }
            } else {
                if case .waiting(let days, let today) = store.status { note { StudyDaysText(days: days, studyTodayCounts: today) } }
                PrimaryButton(title: "Done") { store.goHome() }
            }
        }
    }

    private func note(@ViewBuilder _ text: () -> some View) -> some View {
        text()
            .font(Typography.secondary)
            .foregroundStyle(Color.bodyInk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var missedWords: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Words to look at again")
            VStack(spacing: 0) {
                ForEach(Array(run.missed.enumerated()), id: \.element) { index, missed in
                    if index > 0 { CardDivider() }
                    HStack(spacing: Spacing.s) {
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Text(verbatim: missed.word)
                                .font(Typography.emphasis)
                                .foregroundStyle(Color.ink)
                            Text(verbatim: run.content.answer(for: missed))
                                .font(Typography.secondary)
                                .foregroundStyle(Color.bodyInk)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        AudioPlayButton(isSpeaking: store.isSpeaking(missed.word), isAvailable: store.canSpeak) { store.hear(missed.word) }
                    }
                    .padding(Spacing.m)
                }
            }
            .cardSurface()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PuzzleIsPushedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The game is pushed onto Home's stack rather than presented over it.
    var puzzleIsPushed: Bool {
        get { self[PuzzleIsPushedKey.self] }
        set { self[PuzzleIsPushedKey.self] = newValue }
    }
}
