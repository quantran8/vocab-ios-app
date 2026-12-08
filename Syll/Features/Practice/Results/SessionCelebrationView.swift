import RiveRuntime
import SwiftUI

/// The end of a session, one screen (design/ui-design-mockup/ui-mockup.html, 1.12 / 1.12a / 1.12b): Syllie celebrates finishing
/// the session on the `CelebrateV2` artboard of `syllie.riv`; as he lands the title, the LP pill, the caller's `details`
/// (the result tiles) and its `actions` pop in. The celebration never depends on the words or the answers, except for the
/// extra beat of a perfect session (crown) or a finished collection (trophy and rays).
struct SessionCelebrationView<Details: View, Actions: View>: View {
    let celebration: SessionCelebration
    /// Settings' Syllie preview plays one variant; a session picks at random.
    var fixedVariant: CelebrationVariant? = nil
    /// Gets whether Syllie has landed, so its parts can pop in after the title.
    @ViewBuilder var details: (_ revealed: Bool) -> Details
    @ViewBuilder var actions: Actions

    @Environment(\.motion) private var motion
    @Environment(\.soundEffects) private var sounds
    @State private var variant: CelebrationVariant?
    @State private var showsCopy = false
    /// Set once the artboard is playing; the soundtrack starts then.
    @State private var animationStarted = false

    var body: some View {
        GeometryReader { proxy in
            // The artboard is a 390×844 screen drawn from the top of the display, status bar included, like the design
            // frame: Syllie's stage is centred 230 pt down, about 220 pt tall. Below it the content scrolls on short screens.
            let width = proxy.size.width
            let scale = width / Self.artboardSize.width
            let safeTop = proxy.safeAreaInsets.top
            ScrollView {
                VStack(spacing: 0) {
                    copy
                    details(showsCopy)
                }
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.top, max(Self.copyTop * scale - safeTop, 0))
                .padding(.bottom, Spacing.l)
                .frame(width: width)
                .background(alignment: .top) {
                    stage(width: width, scale: scale)
                        .offset(y: -safeTop)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            // Syllie's effects may fall behind the action bar.
            .scrollClipDisabled()
        }
        // The reader reaches the top of the display so it can place the artboard there; the scroll view inside still
        // insets its content by the status bar.
        .ignoresSafeArea(edges: .top)
        .contentShape(Rectangle())
        // Tapping before he lands skips to the end.
        .onTapGesture { reveal() }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                VStack(spacing: Spacing.s) { actions }
            }
            .opacity(showsCopy ? 1 : 0)
            .allowsHitTesting(showsCopy)
            .animation(motion.travel(MotionTokens.entrance.delay(Self.stagger * 4)), value: showsCopy)
        }
        .task {
            let variant = fixedVariant ?? CelebrationVariant.next()
            sounds.prepareCues([variant.soundtrack])
            self.variant = variant
            if !motion.reduceMotion {
                try? await Task.sleep(for: variant.landing)
            }
            reveal()
        }
        .onChange(of: animationStarted) {
            guard let variant else { return }
            sounds.playCue(variant.soundtrack)
        }
        .onDisappear {
            guard let variant else { return }
            sounds.stopCue(variant.soundtrack)
        }
    }

    @ViewBuilder private func stage(width: CGFloat, scale: CGFloat) -> some View {
        if motion.reduceMotion {
            CelebrationBadge()
                .frame(maxWidth: .infinity)
                .padding(.top, Self.copyTop * scale - Self.badgeLift)
        } else if let variant {
            CelebrateV2View(variant: variant, kind: celebration.kind, perfect: celebration.perfect) {
                animationStarted = true
            }
            .frame(width: width, height: Self.artboardSize.height * scale)
        }
    }

    private var copy: some View {
        VStack(spacing: 0) {
            Text(celebration.title)
                .font(Typography.display)
                .tracking(Typography.displayTracking)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .popIn(showsCopy, delay: 0)
            if let lp = celebration.earnedLP {
                VStack(spacing: Spacing.xs) {
                    LPPill(lp: lp)
                    if lp == 0 {
                        Text("Each word earns LP a limited number of times a day, so this session added none.")
                            .font(Typography.micro)
                            .foregroundStyle(Color.mutedInk)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, Spacing.l)
                .popIn(showsCopy, delay: Self.stagger)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func reveal() {
        guard !showsCopy else { return }
        motion.perform(MotionTokens.entrance) { showsCopy = true }
    }

    private static var artboardSize: CGSize { CGSize(width: 390, height: 844) }
    /// Where the title starts, in artboard points: just under Syllie's stage.
    private static var copyTop: CGFloat { 364 }
    static var stagger: Double { 0.15 }
    /// With reduced motion the badge stands where Syllie would be, just above the title.
    private static var badgeLift: CGFloat { 140 }
}

/// What the celebration says, decided from the commit so it can be tested and previewed without a session.
struct SessionCelebration {
    var kind: CelebrationKind
    var perfect: Bool
    var title: LocalizedStringKey
    var earnedLP: Int?

    init(kind: CelebrationKind, perfect: Bool, title: LocalizedStringKey, earnedLP: Int? = nil) {
        self.kind = kind
        self.perfect = perfect
        self.title = title
        self.earnedLP = earnedLP
    }

    /// - Parameter finishedScopeName: the collection this session finished; nil otherwise.
    init(result: PracticeResult, effort: SessionEffort?, scopeEvents: ScopeEvents?, finishedScopeName: String?) {
        let counts = CelebrationCounts(summary: result.summary)
        let finishedCollection = scopeEvents?.collectionCompleted == true
        kind = finishedCollection ? .collection : .session
        perfect = counts.perfect
        earnedLP = effort?.earned

        if let finishedScopeName, finishedCollection {
            title = "You’ve learned every word in \(finishedScopeName)"
        } else if counts.perfect {
            title = "Perfect session"
        } else if counts.newWords + counts.newMeanings == 0, counts.reviewed > 0 {
            title = "Review complete"
        } else {
            title = "Nice work"
        }
    }
}

/// The counts behind the title and whether the session had no wrong answer, read from the server's groups.
struct CelebrationCounts: Equatable {
    var newWords = 0
    /// Further meanings of known words, counted apart from `newWords`.
    var newMeanings = 0
    var reviewed = 0
    var perfect = false

    init(summary: CommitSummary) {
        if let review = summary.review {
            reviewed += ReviewGroup.allCases.reduce(0) { $0 + review.groups.count($1) }
        }
        if let new = summary.newWords {
            let items = NewWordGroup.allCases.flatMap { new.groups[$0] }
            newMeanings = items.filter(\.isExpansion).count
            newWords += items.count - newMeanings
        }
        if let practice = summary.practice {
            let meanings = PracticeGroup.allCases.flatMap { practice.groups[$0] }.map(\.meaningId)
            reviewed += Set(meanings).count
        }
        let hasGroups = summary.review != nil || summary.newWords != nil || summary.practice != nil
        if !hasGroups {
            // A checkpoint, or a session an older backend saved.
            reviewed = summary.checkpoint?.reviewedCount ?? summary.reviewedMeanings ?? 0
            newWords = max(0, (summary.newWordGoalSlots ?? 0) - (summary.knownMeanings ?? 0))
            return
        }
        let weaker = (summary.review.map { $0.groups.count(.shaky) + $0.groups.count(.relearn) } ?? 0)
            + (summary.newWords.map { $0.groups.count(.retried) + $0.groups.count(.revealed) } ?? 0)
            + (summary.practice.map { $0.groups.count(.helped) + $0.groups.count(.missed) } ?? 0)
        perfect = weaker == 0 && newWords + newMeanings + reviewed > 0
    }
}

/// `kind` of the `CelebrateV2` view model: a collection adds the trophy and the turning rays.
enum CelebrationKind: String {
    case session, collection
}

/// `variant` of the `CelebrateV2` view model, with when Syllie lands (the copy appears then).
enum CelebrationVariant: String, CaseIterable {
    case puff, fireworks, flip, loop, bounce

    var landing: Duration {
        switch self {
        case .puff: .seconds(2.8)
        case .fireworks: .seconds(3.0)
        case .flip: .seconds(2.3)
        case .loop: .seconds(2.6)
        case .bounce: .seconds(2.8)
        }
    }

    /// One sound for the whole animation, scored to its frames: when the timing changes in `syllie.riv`,
    /// update `design/sounds/celebration.py` too (design/sounds/README.md).
    var soundtrack: String { "celebrate_\(rawValue)" }

    private static let lastKey = "celebration.lastVariant"

    /// A random variant, never the one shown last time.
    static func next(defaults: UserDefaults? = .standard) -> CelebrationVariant {
        let last = defaults?.string(forKey: lastKey).flatMap(CelebrationVariant.init(rawValue:))
        let pick = pick(after: last)
        defaults?.set(pick.rawValue, forKey: lastKey)
        return pick
    }

    static func pick<G: RandomNumberGenerator>(after last: CelebrationVariant?, using generator: inout G) -> CelebrationVariant {
        allCases.filter { $0 != last }.randomElement(using: &generator) ?? .puff
    }

    static func pick(after last: CelebrationVariant?) -> CelebrationVariant {
        var generator = SystemRandomNumberGenerator()
        return pick(after: last, using: &generator)
    }
}

/// "+45 LP" on Sun 50 (h-11 pill).
private struct LPPill: View {
    let lp: Int

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "bolt.fill")
                .foregroundStyle(Color.reward)
                .accessibilityHidden(true)
            Text("+\(lp) LP")
                .monospacedDigit()
        }
        .font(Typography.screenTitle.weight(.heavy))
        .tracking(Typography.tightTracking)
        .foregroundStyle(Color.sun800)
        .padding(.horizontal, Spacing.m)
        .frame(height: Spacing.minTouchTarget)
        .background(Color.sun50, in: Capsule())
    }
}

extension View {
    /// The copy pops in from slightly below, one line after the other.
    func popIn(_ shown: Bool, delay: Double) -> some View {
        modifier(PopIn(shown: shown, delay: delay))
    }
}

struct PopIn: ViewModifier {
    let shown: Bool
    let delay: Double
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .scaleEffect(shown || motion.reduceMotion ? 1 : 0.85)
            .offset(y: shown || motion.reduceMotion ? 0 : MotionTokens.enterOffset)
            .animation(motion.travel(MotionTokens.entrance.delay(delay)), value: shown)
    }
}

/// The `CelebrateV2` artboard with its view model set before the state machine starts, since the entry transitions read it.
/// Decorative only.
private struct CelebrateV2View: View {
    let variant: CelebrationVariant
    let kind: CelebrationKind
    let perfect: Bool
    /// Called once the state machine is running.
    var onStart: () -> Void = {}

    @StateObject private var player = CelebrateV2Player()

    var body: some View {
        Group {
            if let rive = player.rive {
                RiveUIViewRepresentable(rive: rive)
            } else {
                SwiftUI.Color.clear
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            await player.load(variant: variant, kind: kind, perfect: perfect)
            if player.rive != nil { onStart() }
        }
    }
}

@MainActor
private final class CelebrateV2Player: ObservableObject {
    @Published private(set) var rive: Rive?

    func load(variant: CelebrationVariant, kind: CelebrationKind, perfect: Bool) async {
        guard rive == nil else { return }
        do {
            let file = try await SyllieFile.shared()
            let artboard = try await file.createArtboard("CelebrateV2")
            let instance = try await file.createViewModelInstance(.viewModelDefault(from: .artboardDefault(artboard)))
            instance.setValue(of: EnumProperty(path: "variant"), to: variant.rawValue)
            instance.setValue(of: EnumProperty(path: "kind"), to: kind.rawValue)
            instance.setValue(of: BoolProperty(path: "perfect"), to: perfect)
            let stateMachine = try await artboard.createStateMachine("CelebrateV2", binding: instance)
            rive = try await Rive(file: file, artboard: artboard, stateMachine: stateMachine, fit: .contain(alignment: .topCenter))
        } catch {
            // Decorative: without the file the copy still shows.
        }
    }
}
