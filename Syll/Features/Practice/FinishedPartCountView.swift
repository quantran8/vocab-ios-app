import SwiftUI

/// Between two daily parts: the words just finished fly one by one into their count, which then shrinks into the
/// finished line `PartOpeningView` keeps at the top (design/DESIGN_SYSTEM.md 6.1). The tiles stay white: the count says
/// the words were done, not that they were right. Moves on by itself; a tap skips it.
struct FinishedPartCountView: View {
    let finished: FinishedPart
    let onCounted: () -> Void
    let onEnd: () -> Void
    /// Global y of the last word's end, for the fade above the pinned bar.
    let onWordsBottom: (CGFloat) -> Void

    @State private var count = 0
    @State private var isFlying = false
    @State private var isShrinking = false
    /// The count's centre, where the tiles land.
    @State private var target = CGPoint.zero
    @Environment(\.motion) private var motion
    @Environment(\.layoutDirection) private var layoutDirection

    private static let space = "finishedPartCount"
    /// The finished line in `PartOpeningView`: its centre below the top, and its 15 pt text against the count's 30.
    private static let lineCenter = Spacing.m + Spacing.l / 2
    private static let lineScale: CGFloat = 0.5
    /// Half of the line's check mark and gap, which push its text off centre.
    private static let lineTextShift: CGFloat = 10

    private var stagger: Double {
        min(MotionTokens.partCountStagger, MotionTokens.partCountStaggerLimit / Double(max(finished.words.count - 1, 1)))
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: Spacing.l) {
                    title
                    FlowLayout(spacing: Spacing.xs, lineSpacing: Spacing.xs, alignment: .center) {
                        ForEach(Array(finished.words.enumerated()), id: \.offset) { index, word in
                            tile(word, at: index)
                        }
                    }
                }
                .padding(.horizontal, Spacing.practiceGutter)
                .padding(.vertical, Spacing.m)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY - Spacing.m } action: { onWordsBottom($0) }
                // Few words sit in the middle; many start at the top and run under the bar.
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollDisabled(true)
        }
        .coordinateSpace(.named(Self.space))
        .contentShape(Rectangle())
        .onTapGesture(perform: onEnd)
        .task { await run() }
    }

    private var title: some View {
        finished.text(count: max(count, 1))
            .font(Typography.stat.monospacedDigit())
            .tracking(Typography.displayTracking)
            .foregroundStyle(isShrinking ? Color.successInk : Color.ink)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .keyframeAnimator(initialValue: CGFloat(1), trigger: count) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                LinearKeyframe(MotionTokens.partCountBumpScale, duration: 0.05)
                LinearKeyframe(1, duration: 0.12)
            }
            .onGeometryChange(for: CGPoint.self) {
                let frame = $0.frame(in: .named(Self.space))
                return CGPoint(x: frame.midX, y: frame.midY)
            } action: { target = $0 }
            .scaleEffect(isShrinking ? Self.lineScale : 1)
            .offset(
                x: isShrinking ? (layoutDirection == .rightToLeft ? -Self.lineTextShift : Self.lineTextShift) : 0,
                y: isShrinking ? Self.lineCenter - target.y : 0
            )
            .opacity(count > 0 ? 1 : 0)
    }

    private func tile(_ word: String, at index: Int) -> some View {
        let delay = Double(index) * stagger
        let duration = MotionTokens.partCountFlightDuration
        let target = target, isFlying = isFlying, space = Self.space
        return PartWordTile(word: .init(text: word))
            .opacity(isFlying ? 0 : 1)
            .animation(.linear(duration: duration * 0.25).delay(delay + duration * 0.75), value: isFlying)
            .visualEffect { effect, geometry in
                let frame = geometry.frame(in: .named(space))
                return effect
                    .scaleEffect(isFlying ? MotionTokens.partCountTileScale : 1)
                    .offset(x: isFlying ? target.x - frame.midX : 0, y: isFlying ? target.y - frame.midY : 0)
            }
            .animation(MotionTokens.partCountFlight.delay(delay), value: isFlying)
    }

    private func run() async {
        do {
            try await Task.sleep(for: .seconds(MotionTokens.transitionDuration + MotionTokens.partCountRest))
            let start = ContinuousClock.now
            isFlying = true
            // Fixed times, so a late frame doesn't push the later words back.
            for index in finished.words.indices {
                let landing = Double(index) * stagger + MotionTokens.partCountFlightDuration
                try await Task.sleep(until: start + .seconds(landing), clock: .continuous)
                count = index + 1
            }
            onCounted()
            let counted = Double(finished.words.count - 1) * stagger + MotionTokens.partCountFlightDuration
            let leaving = max(counted + MotionTokens.partCountSettle, MotionTokens.partCountLeast)
            try await Task.sleep(until: start + .seconds(leaving), clock: .continuous)
            motion.perform(MotionTokens.partCountShrink) { isShrinking = true }
            try await Task.sleep(for: .seconds(MotionTokens.partCountShrinkDuration))
            onEnd()
        } catch {
            // Skipped, or the session was closed.
        }
    }
}
