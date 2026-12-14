import RiveRuntime
import SwiftUI

/// The end of a session, one screen (design/ui-design-mockup/ui-mockup.html, 1.12 / 1.12a / 1.12b): Syllie celebrates finishing
/// the session on an artboard of `syllie.riv`, a random short variant for most sessions and a milestone's own scene
/// (`CelebrationMilestone`, docs/celebration-milestones.md); as he lands the title, the LP pill, the caller's `details`
/// (the result tiles) and its `actions` pop in. The celebration never depends on the words or the answers, except for the
/// extra beat of a perfect session (crown, short variants only).
///
/// A short variant (`CelebrationVariant.isShort`, artboard `CelebrateShort`) shows the title while Syllie is still large,
/// lower down, then slides it up as he shrinks into his place. In a milestone's scene the app draws what depends on data,
/// in step with the artboard: the counting number (behind Syllie) and the Tier's badge (in front).
struct SessionCelebrationView<Details: View, Actions: View>: View {
    let celebration: SessionCelebration
    /// Settings' Syllie preview plays one variant; a session picks at random.
    var fixedVariant: CelebrationVariant? = nil
    /// False while the session is still being saved: the actions wait for it.
    var isReady = true
    /// Gets whether Syllie has landed, so its parts can pop in after the title.
    @ViewBuilder var details: (_ revealed: Bool) -> Details
    @ViewBuilder var actions: Actions

    @Environment(\.motion) private var motion
    @Environment(\.soundEffects) private var sounds
    @State private var variant: CelebrationVariant?
    /// The title comes before the rest only in a short variant.
    @State private var showsTitle = false
    /// Under Syllie's large pose, until he shrinks.
    @State private var titleIsLowered = false
    @State private var showsCopy = false
    /// Set once the artboard is playing; the soundtrack starts then.
    @State private var animationStarted = false
    /// The cues count from here: the artboard's first frame, or soon after if the file never loads.
    @State private var clockStarted = false

    var body: some View {
        GeometryReader { proxy in
            // The artboard is a 390×844 screen drawn from the top of the display, status bar included, like the design
            // frame: Syllie's stage is centred 230 pt down, about 220 pt tall. Below it the content scrolls on short screens.
            let width = proxy.size.width
            let scale = width / Self.artboardSize.width
            let safeTop = proxy.safeAreaInsets.top
            ScrollView {
                VStack(spacing: 0) {
                    copy(loweredBy: titleIsLowered ? Self.titleDrop * scale : 0)
                    details(showsCopy)
                }
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.top, max(copyTop * scale - safeTop, 0))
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
            .opacity(showsActions ? 1 : 0)
            .allowsHitTesting(showsActions)
            .accessibilityHidden(!showsActions)
            .animation(motion.travel(MotionTokens.entrance.delay(Self.stagger * 4)), value: showsActions)
        }
        .task {
            let variant = celebration.milestone?.variant ?? fixedVariant ?? CelebrationVariant.next()
            sounds.prepareCues([variant.soundtrack])
            titleIsLowered = variant.isShort && !motion.reduceMotion
            self.variant = variant
            if !motion.reduceMotion { await playCopy(variant) }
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

    private var showsActions: Bool { showsCopy && isReady }

    private func stage(width: CGFloat, scale: CGFloat) -> some View {
        ZStack(alignment: .top) {
            // Behind Syllie, who flies past it.
            if case .words(let count) = celebration.milestone {
                MilestoneNumber(count: count, size: Self.numberSize * scale, clockStarted: clockStarted)
                    .padding(.top, Self.numberTop * scale)
            }
            if motion.reduceMotion {
                if !showsTierBadge {
                    CelebrationBadge()
                        .padding(.top, Self.copyTop * scale - Self.badgeLift)
                }
            } else if let variant {
                CelebrationArtboardView(variant: variant, perfect: celebration.perfect, accent: celebration.milestone?.accent) {
                    animationStarted = true
                }
                .frame(width: width, height: Self.artboardSize.height * scale)
            }
            if case .tier(let level, let key) = celebration.milestone {
                MilestoneTierBadge(art: .tierBadge(level: level, key: key), clockStarted: clockStarted)
                    .frame(width: Self.tierBadgeSize.width * scale, height: Self.tierBadgeSize.height * scale)
                    .padding(.top, Self.tierBadgeTop * scale)
            }
        }
        .frame(width: width)
    }

    private var showsTierBadge: Bool {
        if case .tier = celebration.milestone { true } else { false }
    }

    private func copy(loweredBy drop: CGFloat) -> some View {
        VStack(spacing: 0) {
            Text(celebration.title)
                .font(Typography.display)
                .tracking(Typography.displayTracking)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityLabel(titleLabel)
                .popIn(showsTitle, delay: 0)
                .offset(y: drop)
            if let subtitle = celebration.subtitle {
                Text(subtitle)
                    .font(Typography.secondary)
                    .foregroundStyle(Color.mutedInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xs)
                    .popIn(showsCopy, delay: 0)
            }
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

    /// The counted words stand above their title, so VoiceOver reads both as one line.
    private var titleLabel: Text {
        if case .words(let count) = celebration.milestone { Text("\(count) words learned") } else { Text(celebration.title) }
    }

    private func reveal() {
        guard !showsCopy else { return }
        motion.perform(MotionTokens.entrance) {
            showsTitle = true
            titleIsLowered = false
            showsCopy = true
        }
    }

    /// The title, then the rest, counted from the first frame: loading the file would otherwise eat into them.
    private func playCopy(_ variant: CelebrationVariant) async {
        let clock = ContinuousClock()
        let giveUp = clock.now + .seconds(1)
        while !animationStarted, clock.now < giveUp {
            guard (try? await Task.sleep(for: .milliseconds(8))) != nil else { return }
        }
        let start = clock.now
        clockStarted = true
        guard (try? await Task.sleep(until: start + variant.titleCue, clock: clock)) != nil else { return }
        showsTitle = true
        if variant.isShort {
            guard (try? await Task.sleep(until: start + Self.shortSettleCue, clock: clock)) != nil else { return }
            motion.perform(MotionTokens.celebrationTitleSettle) { titleIsLowered = false }
        }
        try? await Task.sleep(until: start + variant.landing, clock: clock)
    }

    private static var artboardSize: CGSize { CGSize(width: 390, height: 844) }
    /// Where the title starts, in artboard points: just under Syllie's stage.
    private static var copyTop: CGFloat { 364 }
    /// Under the counted number, its title starts lower.
    private var copyTop: CGFloat {
        if case .words = celebration.milestone { 484 } else { Self.copyTop }
    }
    private static var numberTop: CGFloat { 384 }
    private static var numberSize: CGFloat { 88 }
    /// Where the light in `CelebrateUnlock` gathers and bursts: centred 110 pt down.
    private static var tierBadgeTop: CGFloat { 54 }
    private static var tierBadgeSize: CGSize { CGSize(width: 104, height: 112) }
    /// How much lower the title stands under a short variant's large pose.
    private static var titleDrop: CGFloat { 86 }
    /// At timeline f54 (played at 0.7 speed) a short variant starts to shrink.
    private static var shortSettleCue: Duration { .seconds(1.28) }
    static var stagger: Double { 0.15 }
    /// With reduced motion the badge stands where Syllie would be, just above the title.
    private static var badgeLift: CGFloat { 140 }
}

/// What a milestone celebrates. Each has its own scene, the same every time (docs/celebration-milestones.md).
enum CelebrationMilestone: Equatable {
    /// So many words learned in all: the number counts up with the fireworks.
    case words(Int)
    /// A collection learned to the last word: its words gather into a trophy.
    case collection
    /// A Tier unlocked: light gathers and bursts into its badge.
    case tier(level: Int, key: TierKey)

    /// A session that reaches several celebrates the rarest; the others get a card under the result tiles.
    init?(finishedCollection: Bool, tierUp: TierUp?, wordMilestone: WordMilestone?) {
        if finishedCollection {
            self = .collection
        } else if let tierUp, let key = tierUp.key {
            self = .tier(level: tierUp.level, key: key)
        } else if let wordMilestone {
            self = .words(wordMilestone.words)
        } else {
            return nil
        }
    }

    var variant: CelebrationVariant {
        switch self {
        case .words: .count
        case .collection: .complete
        case .tier: .unlock
        }
    }

    /// Tints the light of `CelebrateUnlock` (ARGB): the rim of the Tier's badge, `TIER` in the illustrations' `gen.py`.
    var accent: UInt32? {
        guard case .tier(_, let key) = self else { return nil }
        return switch key {
        case .firstSteps: 0xFFC27A52
        case .inMotion: 0xFFEE7A1C
        case .buildingUp: 0xFF1FA396
        case .steadyEffort, .unknown: 0xFF3894D4
        case .committed: 0xFFDB4F92
        case .dedicated: 0xFF4F5ED3
        case .lastingMark: 0xFFFFB800
        }
    }
}

/// What the celebration says, decided from the commit so it can be tested and previewed without a session.
struct SessionCelebration {
    /// Plays the milestone's scene; nil gets a short variant.
    var milestone: CelebrationMilestone?
    var perfect: Bool
    var title: LocalizedStringKey
    var subtitle: LocalizedStringKey?
    var earnedLP: Int?

    init(perfect: Bool, title: LocalizedStringKey, earnedLP: Int? = nil) {
        self.perfect = perfect
        self.title = title
        self.earnedLP = earnedLP
    }

    /// Starts before the commit answers, so it claims nothing about how the session went.
    static func early(earnedLP: Int?) -> SessionCelebration {
        SessionCelebration(perfect: false, title: "Nice work", earnedLP: earnedLP)
    }

    /// - Parameter collectionName: for a finished collection's title.
    init(milestone: CelebrationMilestone, collectionName: String? = nil, earnedLP: Int? = nil) {
        self.milestone = milestone
        perfect = false
        self.earnedLP = earnedLP
        switch milestone {
        case .words:
            title = "words learned"
        case .collection:
            if let collectionName {
                title = "You’ve learned every word in \(collectionName)"
            } else {
                title = "Nice work"
            }
        case .tier(_, let key):
            title = "You unlocked \(key.localizedName)"
            subtitle = key.story
        }
    }

    /// - Parameter finishedScopeName: the collection this session finished; nil otherwise.
    init(result: PracticeResult, effort: SessionEffort?, scopeEvents: ScopeEvents?, wordMilestone: WordMilestone? = nil,
         finishedScopeName: String?) {
        if let milestone = CelebrationMilestone(finishedCollection: scopeEvents?.collectionCompleted == true,
                                                tierUp: effort?.celebratedTierUp, wordMilestone: wordMilestone) {
            self.init(milestone: milestone, collectionName: finishedScopeName, earnedLP: effort?.earned)
            return
        }
        let counts = CelebrationCounts(summary: result.summary)
        let title: LocalizedStringKey = if counts.perfect {
            "Perfect session"
        } else if counts.newWords + counts.newMeanings == 0, counts.reviewed > 0 {
            "Review complete"
        } else {
            "Nice work"
        }
        self.init(perfect: counts.perfect, title: title, earnedLP: effort?.earned)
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

/// What Syllie plays, with when the title and the rest come in. The short ones are `variant` of the `CelebrateShort` view
/// model; each milestone has its own artboard.
enum CelebrationVariant: String, CaseIterable {
    /// Short (docs/syllie-short-celebration.md): what most sessions end with, picked at random.
    case rise, closeup, swoop, dropSoft, swoopWind
    /// Milestones (docs/celebration-milestones.md), never random.
    case count, complete, unlock

    static let short: [CelebrationVariant] = [.rise, .closeup, .swoop, .dropSoft, .swoopWind]

    var isShort: Bool { Self.short.contains(self) }

    /// Also the name of the artboard's state machine.
    var artboard: String {
        switch self {
        case .count: "CelebrateCount"
        case .complete: "CelebrateComplete"
        case .unlock: "CelebrateUnlock"
        default: "CelebrateShort"
        }
    }

    /// When the title pops in. A short variant's comes at once, as Syllie clears its place.
    var titleCue: Duration {
        switch self {
        case .count: .seconds(2.5)
        case .complete: .seconds(2.43)
        case .unlock: .seconds(2.27)
        default: .seconds(0.21)
        }
    }

    /// When Syllie is back in his place; the LP, the tiles and the actions come in then.
    var landing: Duration {
        switch self {
        case .count: .seconds(2.8)
        case .complete: .seconds(2.9)
        case .unlock: .seconds(2.7)
        default: .seconds(1.57)
        }
    }

    /// One sound for the whole animation, scored to its frames: when the timing changes in `syllie.riv`,
    /// update `design/sounds/celebration.py` too (design/sounds/README.md).
    var soundtrack: String { "celebrate_\(rawValue)" }

    private static let lastKey = "celebration.lastShortVariant"

    /// A random short variant, never the one it gave last time.
    static func next(defaults: UserDefaults? = .standard) -> CelebrationVariant {
        let pick = pick(after: defaults?.string(forKey: lastKey).flatMap(CelebrationVariant.init(rawValue:)))
        defaults?.set(pick.rawValue, forKey: lastKey)
        return pick
    }

    static func pick(after last: CelebrationVariant?) -> CelebrationVariant {
        short.filter { $0 != last }.randomElement() ?? .rise
    }
}

/// The words learned, counting up behind Syllie: one step per small firework of `CelebrateCount`, the milestone itself with
/// the big one. Read with its title.
private struct MilestoneNumber: View {
    let count: Int
    let size: CGFloat
    let clockStarted: Bool

    @Environment(\.motion) private var motion
    @State private var step = 0
    @State private var scale: CGFloat = 1

    /// Timeline frames (60 fps) of the 14 small fireworks and the big one.
    private static let fireworks = [4, 12, 20, 28, 36, 44, 52, 60, 68, 76, 84, 92, 100, 108, 126]

    var body: some View {
        Text(shown, format: .number)
            .font(.system(size: size, weight: .heavy).monospacedDigit())
            .tracking(Typography.displayTracking)
            .foregroundStyle(Color.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            // Keeps five digits clear of the fireworks on either side.
            .frame(width: size * 3, height: size)
            .scaleEffect(scale)
            .accessibilityHidden(true)
            .task(id: clockStarted) {
                guard clockStarted else { return }
                await countUp()
            }
    }

    private var shown: Int {
        if motion.reduceMotion || step == Self.fireworks.count { return count }
        return WordMilestone(words: count).counted(step: step, of: Self.fireworks.count - 1)
    }

    private func countUp() async {
        let clock = ContinuousClock()
        let start = clock.now
        for (index, frame) in Self.fireworks.enumerated() {
            guard (try? await Task.sleep(until: start + .seconds(Double(frame) / 60), clock: clock)) != nil else { return }
            step = index + 1
        }
        motion.perform(MotionTokens.milestoneNumberSwell) { scale = MotionTokens.milestoneNumberScale }
        try? await Task.sleep(for: .seconds(MotionTokens.milestoneNumberSwellDuration))
        motion.perform(MotionTokens.entrance) { scale = 1 }
    }
}

/// The Tier's badge spinning out of the burst of `CelebrateUnlock`, then floating above Syllie. Named by the title.
private struct MilestoneTierBadge: View {
    let art: Illustration
    let clockStarted: Bool

    @Environment(\.motion) private var motion
    @State private var isOut = false
    @State private var floats = false

    /// Timeline frame 103, the burst.
    private static let burst: Duration = .seconds(103.0 / 60)

    var body: some View {
        let shown = isOut || motion.reduceMotion
        IllustrationImage(art: art)
            .rotation3DEffect(.degrees(shown ? 0 : -360), axis: (x: 0, y: 1, z: 0))
            .scaleEffect(shown ? 1 : 0.01)
            .opacity(shown ? 1 : 0)
            .offset(y: floats ? -MotionTokens.milestoneBadgeRise : 0)
            .animation(motion.travel(MotionTokens.milestoneBadgeFloat), value: floats)
            .task(id: clockStarted) {
                guard clockStarted, !motion.reduceMotion else { return }
                guard (try? await Task.sleep(for: Self.burst)) != nil else { return }
                motion.perform(MotionTokens.milestoneBadge) { isOut = true }
                guard (try? await Task.sleep(for: .seconds(MotionTokens.milestoneBadgeSettle))) != nil else { return }
                floats = true
            }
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

/// The variant's artboard with its view model set before the state machine starts, since the entry transitions read it.
/// Decorative only.
private struct CelebrationArtboardView: View {
    let variant: CelebrationVariant
    let perfect: Bool
    /// The Tier's colour (ARGB), for `CelebrateUnlock` only.
    let accent: UInt32?
    /// Called once the state machine is running.
    var onStart: () -> Void = {}

    @StateObject private var player = CelebrationPlayer()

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
            await player.load(variant: variant, perfect: perfect, accent: accent)
            if player.rive != nil { onStart() }
        }
    }
}

@MainActor
private final class CelebrationPlayer: ObservableObject {
    @Published private(set) var rive: Rive?

    func load(variant: CelebrationVariant, perfect: Bool, accent: UInt32?) async {
        guard rive == nil else { return }
        do {
            let file = try await SyllieFile.shared()
            let artboard = try await file.createArtboard(variant.artboard)
            let instance = try await file.createViewModelInstance(.viewModelDefault(from: .artboardDefault(artboard)))
            if variant.isShort {
                instance.setValue(of: EnumProperty(path: "variant"), to: variant.rawValue)
                instance.setValue(of: BoolProperty(path: "perfect"), to: perfect)
            }
            if variant == .unlock, let accent {
                instance.setValue(of: ColorProperty(path: "accent"), to: RiveRuntime.Color(accent))
            }
            let stateMachine = try await artboard.createStateMachine(variant.artboard, binding: instance)
            rive = try await Rive(file: file, artboard: artboard, stateMachine: stateMachine, fit: .contain(alignment: .topCenter))
        } catch {
            // Decorative: without the file the copy still shows.
        }
    }
}
