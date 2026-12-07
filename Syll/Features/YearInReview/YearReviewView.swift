import SwiftUI

/// Year in Review (docs/year-in-review.md, design/ui-design-mockup/ui-mockup.html flow 11): full-screen pages that play on by themselves, each
/// for long enough to watch its entrance and read it. A tap on the right two thirds goes on, on the left third goes back;
/// holding a finger down pauses. Nothing plays on with VoiceOver, in the background, or on the last page (it has buttons).
struct YearReviewView: View {
    let review: YearReview
    let onClose: () -> Void
    @State private var index = 0
    @State private var isHolding = false
    @State private var touchStart: Date?
    @Environment(\.motion) private var motion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    private var pages: [YearReviewPage] { review.pages }

    /// Nil: this page waits for a tap.
    private var duration: Double? {
        guard !isVoiceOverOn, index < pages.count - 1 else { return nil }
        return pages[index].playDuration
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                YearReviewPageView(page: pages[index], review: review)
                    .id(index)
                    .transition(.opacity)
                    .contentShape(Rectangle())
                    .gesture(touch(width: geometry.size.width))
                chrome
            }
        }
        .accessibilityAction(named: Text("Next page")) { next() }
        .accessibilityAction(named: Text("Previous page")) { previous() }
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.yearPageDirection, AppLanguage.active.layoutDirection)
    }

    /// One bar per page beside the close button, like a session's header. The current one fills as the page plays.
    private var chrome: some View {
        let onAccent = pages[index].sitsOnAccent
        return HStack(spacing: Spacing.s) {
            YearReviewProgress(count: pages.count, index: index, duration: duration,
                               isPaused: isHolding || scenePhase != .active, onAccent: onAccent, onFinished: next)
                .accessibilityElement()
                .accessibilityLabel(Text("Page \(index + 1) of \(pages.count)"))
            CloseRunButton(label: "Close") { onClose() }
        }
        .padding(.leading, Spacing.m)
        .padding(.trailing, Spacing.xs)
    }

    /// Down pauses; a short touch is a tap (left third back, the rest on); a long one only paused.
    private func touch(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                if touchStart == nil { touchStart = .now }
                isHolding = true
            }
            .onEnded { value in
                let wasTap = (touchStart.map { Date.now.timeIntervalSince($0) } ?? 0) < Self.tapLimit
                touchStart = nil
                isHolding = false
                guard wasTap else { return }
                value.location.x < width / 3 ? previous() : next()
            }
    }

    /// Longer than this is a hold, not a tap.
    private static let tapLimit: Double = 0.3

    private func next() {
        guard index < pages.count - 1 else { return }
        motion.perform(MotionTokens.transition) { index += 1 }
    }

    private func previous() {
        guard index > 0 else { return }
        motion.perform(MotionTokens.transition) { index -= 1 }
    }
}

/// The page bars. Passed pages are full, the current one fills over `duration` (full at once when it waits for a tap).
private struct YearReviewProgress: View {
    let count: Int
    let index: Int
    let duration: Double?
    let isPaused: Bool
    let onAccent: Bool
    let onFinished: () -> Void
    /// Time played before the last pause; `resumedAt` is when it played on.
    @State private var banked: Double = 0
    @State private var resumedAt: Date?
    @State private var playingIndex: Int?

    var body: some View {
        TimelineView(.animation(paused: isPaused || resumedAt == nil)) { context in
            let elapsed = banked + (resumedAt.map { context.date.timeIntervalSince($0) } ?? 0)
            HStack(spacing: Spacing.xxs) {
                ForEach(0..<count, id: \.self) { page in
                    let fill: CGFloat = page < index ? 1 : page > index ? 0 : duration.map { CGFloat(min(1, elapsed / $0)) } ?? 1
                    Capsule()
                        .fill(onAccent ? Color.white.opacity(0.35) : .ink950.opacity(0.15))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(onAccent ? Color.white : .ink800)
                                .scaleEffect(x: fill, y: 1, anchor: .leading)
                        }
                        .frame(height: 3)
                }
            }
        }
        .task(id: TaskKey(index: index, duration: duration, isPaused: isPaused)) { await play() }
    }

    /// A pause restarts the task and banks the time played; only a new page resets it.
    private struct TaskKey: Equatable {
        let index: Int
        let duration: Double?
        let isPaused: Bool
    }

    private func play() async {
        if playingIndex != index {
            playingIndex = index
            banked = 0
            resumedAt = nil
        } else if let resumedAt {
            banked += Date.now.timeIntervalSince(resumedAt)
            self.resumedAt = nil
        }
        guard let duration, !isPaused else { return }
        resumedAt = .now
        do {
            try await Task.sleep(for: .seconds(max(0, duration - banked)))
        } catch {
            return
        }
        onFinished()
    }
}

extension EnvironmentValues {
    /// The app language's direction. The pager itself stays left to right (the right side always goes on, like the
    /// progress bar), so pages put this back on their content.
    @Entry var yearPageDirection: LayoutDirection = .leftToRight
}

extension YearReviewPage {
    /// The cover is printed on the issue's accent; every other page sits on a light ground.
    var sitsOnAccent: Bool { self == .cover }

    /// How long a page plays before the next one: its entrance plus time to read it. Nil waits for a tap (the share page).
    var playDuration: Double? {
        switch self {
        case .cover: 5
        case .words, .review, .time, .speaking, .effort, .puzzle: 7
        case .firstAndLatest: 6
        case .topics, .rhythm: 8
        case .comeback: 9
        case .share: nil
        }
    }
}

/// One page, on its own ground edge to edge, under the pager's bar and close button.
private struct YearReviewPageView: View {
    let page: YearReviewPage
    let review: YearReview
    @Environment(\.yearPageDirection) private var direction

    var body: some View {
        Group {
            switch page {
            case .cover: YearCoverPage(review: review)
            case .words: YearWordsPage(review: review)
            case .firstAndLatest: YearFirstLatestPage(review: review)
            case .topics: YearTopicsPage(review: review)
            case .comeback: YearComebackPage(review: review)
            case .review: YearReviewedPage(review: review)
            case .rhythm: YearRhythmPage(review: review)
            case .time: YearTimePage(review: review)
            case .speaking: YearSpeakingPage(review: review)
            case .effort: YearEffortPage(review: review)
            case .puzzle: YearPuzzlePage(review: review)
            case .share: YearSharePage(review: review)
            }
        }
        .environment(\.layoutDirection, direction)
    }
}

// MARK: - Shared pieces

/// The page frame: its ground fills the screen; content starts under the pager's chrome, on the screen gutter.
struct YearPage<Content: View>: View {
    let ground: Color
    var foreground: Color = .ink
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            ground.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .foregroundStyle(foreground)
            .padding(.top, Spacing.xl + Spacing.l)
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.m)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

enum YearRevealStyle { case rise, pop, fade, grow }

/// An entrance played once when a page opens. With reduced motion the content is simply there.
private struct YearReveal: ViewModifier {
    let isShown: Bool
    let delay: Double
    let style: YearRevealStyle
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        let shown = isShown || motion.reduceMotion
        content
            .opacity(shown ? 1 : 0)
            .offset(y: !shown && style == .rise ? 24 : 0)
            .scaleEffect(!shown && style == .pop ? 0.5 : 1)
            .scaleEffect(x: 1, y: !shown && style == .grow ? 0.01 : 1, anchor: .bottom)
            .animation(motion.travel(animation.delay(delay)), value: isShown)
    }

    private var animation: Animation {
        switch style {
        case .rise: MotionTokens.yearRise
        case .pop: MotionTokens.yearPop
        case .fade: MotionTokens.yearFade
        case .grow: MotionTokens.yearGrow
        }
    }
}

extension View {
    func yearReveal(_ isShown: Bool, after delay: Double = 0, _ style: YearRevealStyle = .rise) -> some View {
        modifier(YearReveal(isShown: isShown, delay: delay, style: style))
    }
}

/// A number counting up from zero, formatted for the app's language. Data, so verbatim.
/// Sized by `target` from the first frame, so the count never makes the page lay itself out again on every frame.
struct YearCountUp: View, Animatable {
    var value: Double
    let target: Double
    var alignment: Alignment = .leading
    @Environment(\.locale) private var locale

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        number(target)
            .hidden()
            .overlay(alignment: alignment) { number(value) }
    }

    private func number(_ value: Double) -> some View {
        Text(verbatim: Int(value.rounded()).formatted(.number.locale(locale)))
            .monospacedDigit()
    }
}

/// The big number of a page.
struct YearHero: View {
    let value: Int
    let isShown: Bool
    var delay: Double = 0.3
    var color: Color = .ink
    var size: CGFloat = 88
    var alignment: Alignment = .leading
    @State private var isCounting = false
    @Environment(\.motion) private var motion

    var body: some View {
        YearCountUp(value: isCounting || motion.reduceMotion ? Double(value) : 0, target: Double(value), alignment: alignment)
            .task(id: isShown) {
                guard isShown else { return }
                await yearCount(after: delay, motion: motion) { isCounting = true }
            }
            .font(.system(size: value > 99_999 ? size * 0.78 : value > 9_999 ? size * 0.9 : size, weight: .heavy))
            .tracking(-3)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundStyle(color)
            .environment(\.layoutDirection, .leftToRight)
    }
}

/// Starts a count (or a flight) inside something that is rising, in its own transaction: an `.animation` modifier inside
/// it would also take over the rise for its content, which then trailed behind.
@MainActor
func yearCount(after delay: Double, motion: MotionCoordinator, animation: Animation = MotionTokens.yearCount,
               start: () -> Void) async {
    guard !motion.reduceMotion else { return }
    try? await Task.sleep(for: .seconds(delay))
    guard !Task.isCancelled else { return }
    motion.perform(animation, start)
}

/// The small caps label at the top of a page.
struct YearEyebrow: View {
    let text: LocalizedStringKey
    var color: Color = .mutedInk
    let isShown: Bool

    var body: some View {
        Eyebrow(text: text, color: color)
            .accessibilityAddTraits(.isHeader)
            .yearReveal(isShown)
    }
}

#Preview("Full year") {
    YearReviewView(review: .full2027) {}
}

#Preview("2028 issue") {
    YearReviewView(review: .sample2028) {}
}
