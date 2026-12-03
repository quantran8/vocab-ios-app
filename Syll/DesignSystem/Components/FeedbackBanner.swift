import SwiftUI

enum FeedbackKind: Equatable {
    case success, error, info
}

struct FeedbackCopy: Equatable {
    let kind: FeedbackKind
    let title: String
    let message: String
}

/// Pinned bottom panel: explanation and primary action share one surface.
/// With feedback present, the whole panel takes the semantic status color.
struct FeedbackActionPanel<Action: View>: View {
    let feedback: FeedbackCopy?
    /// Shows Syllie beside the action, reacting with this mood. Nil hides him.
    var mascot: SyllieMood? = nil
    /// Off when the result is shown above the panel (a scored read-aloud): the panel keeps the feedback's colour
    /// and announcement, and shows `detail` (if any) instead of the icon and title.
    var showsHeading = true
    var detail: AnyView? = nil
    @ViewBuilder let action: Action
    @Environment(\.motion) private var motion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            if feedback != nil, !showsHeading, let detail {
                detail
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(motion.reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            } else if let feedback, showsHeading {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: icon(feedback.kind))
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(accent(feedback.kind), in: Circle())
                            .symbolBounceOnce(after: MotionTokens.feedbackSymbolBounce, when: feedback.kind == .success)
                            .accessibilityHidden(true)
                        Text(feedback.title)
                            .font(Typography.feedbackTitle)
                    }
                    if !feedback.message.isEmpty {
                        Text(feedback.message)
                            .font(Typography.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .foregroundStyle(ink(feedback.kind))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .transition(motion.reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
            if let mascot {
                MascotActionRow {
                    // The `Syllie` artboard (520×430) leaves room around his body for the bigger gestures: centred
                    // in a column, that transparent room overhangs into the margin and the gutter.
                    SyllieReactionView(reaction: mascot)
                        .frame(width: 100, height: 83)
                    VStack(spacing: 0) { action }
                        .frame(maxWidth: .infinity)
                }
            } else {
                action
            }
        }
        .padding(.horizontal, Spacing.practiceGutter)
        .padding(.top, Spacing.m)
        .padding(.bottom, PinnedBarInset.bottom)
        .background {
            UnevenRoundedRectangle(
                topLeadingRadius: Radii.hero,
                topTrailingRadius: Radii.hero,
                style: .continuous
            )
            .fill(feedback.map { surface($0.kind) } ?? Color.canvas)
            .ignoresSafeArea(edges: .bottom)
        }
        .animation(motion.animation(MotionTokens.feedback), value: feedback)
        .onChange(of: feedback) { _, newValue in
            guard let newValue else { return }
            AccessibilityNotification.Announcement("\(newValue.title). \(newValue.message)").post()
        }
    }

    private func icon(_ kind: FeedbackKind) -> String {
        switch kind {
        case .success: "checkmark"
        case .error: "xmark"
        case .info: "info"
        }
    }

    private func accent(_ kind: FeedbackKind) -> Color {
        switch kind {
        case .success: .success
        case .error: .error
        case .info: .interactive
        }
    }

    private func ink(_ kind: FeedbackKind) -> Color {
        switch kind {
        case .success: .successInk
        case .error: .errorInk
        case .info: .infoInk
        }
    }

    private func surface(_ kind: FeedbackKind) -> Color {
        switch kind {
        case .success: .successSurface
        case .error: .errorSurface
        case .info: .infoSurface
        }
    }
}
