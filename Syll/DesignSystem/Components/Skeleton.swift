import SwiftUI

// Placeholders for content that is loading: design/DESIGN_SYSTEM.md 5.7.

/// One line of text. It takes the font's real line height, so the content replaces it without a jump.
struct SkeletonLine: View {
    let font: Font
    /// The longest the line gets; nil fills the row.
    var width: CGFloat?

    var body: some View {
        Text(verbatim: " ")
            .font(font)
            .frame(maxWidth: width ?? .infinity)
            .overlay {
                RoundedRectangle(cornerRadius: Radii.highlight, style: .continuous)
                    .fill(Color.ink100)
                    .padding(.vertical, Spacing.xxs)
            }
    }
}

/// A picture, avatar, tile or control. A nil width fills the row.
struct SkeletonBlock: View {
    var width: CGFloat?
    let height: CGFloat
    var radius: CGFloat = Radii.chip

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(Color.ink100)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .frame(width: width, height: height)
    }
}

extension View {
    /// The light crossing the placeholders. Goes inside a card, before `cardSurface`, so the border stays still.
    func skeletonSweep() -> some View {
        modifier(SkeletonSweepModifier())
    }

    /// VoiceOver reads a whole skeleton as one "Loading".
    func skeletonAccessibility() -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Loading"))
    }
}

private struct SkeletonSweepModifier: ViewModifier {
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        content.overlay {
            if !motion.reduceMotion { SkeletonSweep() }
        }
    }
}

private struct SkeletonSweep: View {
    /// Share of the width the band covers.
    private static let band: Double = 0.5

    var body: some View {
        // The shared clock keeps every card on the screen in step.
        TimelineView(.animation) { context in
            let elapsed = context.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: MotionTokens.skeletonCycle)
            let progress = min(elapsed / MotionTokens.skeletonSweep, 1)
            let x = -Self.band + progress * (1 + Self.band)
            LinearGradient(
                colors: [Color.surface.opacity(0), Color.surface.opacity(0.7), Color.surface.opacity(0)],
                startPoint: UnitPoint(x: x, y: 0.5),
                endPoint: UnitPoint(x: x + Self.band, y: 0.5)
            )
        }
        .flipsForRightToLeftLayoutDirection(true)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Word rows of My Words and "Words you added": the word, a line under it, a small mark at the end.
struct WordRowsSkeleton: View {
    let count: Int
    var verticalPadding: CGFloat = Spacing.s

    private static let widths: [CGFloat] = [128, 96, 152, 112]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                HStack(spacing: Spacing.s) {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        SkeletonLine(font: Typography.wordClass.weight(.bold), width: Self.widths[index % Self.widths.count])
                        SkeletonLine(font: Typography.secondary, width: 88)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    SkeletonBlock(width: 24, height: Spacing.xs, radius: Spacing.xxs)
                }
                .padding(.vertical, verticalPadding)
                .overlay(alignment: .bottom) { CardDivider() }
            }
        }
        .skeletonSweep()
        .skeletonAccessibility()
    }
}

#Preview {
    WordRowsSkeleton(count: 6)
        .padding(.horizontal, Spacing.screenGutter)
}
