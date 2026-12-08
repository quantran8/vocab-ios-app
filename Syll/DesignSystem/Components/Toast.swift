import SwiftUI

/// A short confirmation that something the learner did took effect (`design/DESIGN_SYSTEM.md` 5.8).
/// A system glass capsule at the top of the screen, hugging its text, led by a filled icon that says its kind.
/// One at a time: a new toast replaces the one showing. It has no ✕; it goes by itself or with a swipe up.
struct ToastMessage: Equatable {
    enum Kind: Equatable {
        /// Something saved or sent.
        case success
        /// A neutral fact about what just happened.
        case info
        /// Only where there is no place to show the error next to what failed.
        case error
    }

    let kind: Kind
    let text: String
    /// Two identical messages in a row still count as two toasts.
    let id = UUID()

    static func success(_ text: String) -> ToastMessage { ToastMessage(kind: .success, text: text) }
    static func info(_ text: String) -> ToastMessage { ToastMessage(kind: .info, text: text) }
    static func error(_ text: String) -> ToastMessage { ToastMessage(kind: .error, text: text) }

    /// Long enough to read: a base, more for longer text, more again with VoiceOver, which reads it aloud.
    var holdDuration: Double {
        let reading = MotionTokens.toastHold + Double(text.count) * MotionTokens.toastHoldPerCharacter
        let hold = min(reading, MotionTokens.toastMaxHold)
        return UIAccessibility.isVoiceOverRunning ? hold + MotionTokens.toastVoiceOverExtraHold : hold
    }
}

/// Shows a toast through the nearest `toastHost()`. Without a host (previews) it does nothing.
struct ShowToastAction {
    fileprivate let handler: @MainActor (ToastMessage) -> Void

    @MainActor func callAsFunction(_ message: ToastMessage) {
        handler(message)
    }
}

extension EnvironmentValues {
    @Entry var showToast = ShowToastAction { _ in }
    /// The app's settings-aware haptics, for views without the stores (a toast's own haptic).
    @Entry var haptics: FeedbackProviding = NoOpFeedback()
}

extension View {
    /// Shows toasts sent through `showToast` from anywhere below, over this view.
    /// The app has one at its root; a sheet that can show a toast while staying open needs its own,
    /// since a sheet covers the root.
    func toastHost() -> some View {
        modifier(ToastHost())
    }
}

private struct ToastHost: ViewModifier {
    @Environment(\.motion) private var motion
    @Environment(\.haptics) private var haptics
    @State private var message: ToastMessage?
    /// How far the learner has pulled it up.
    @State private var drag: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .environment(\.showToast, ShowToastAction { show($0) })
            .overlay(alignment: .top) {
                if let message {
                    ToastView(message: message)
                        .padding(.horizontal, Spacing.screenGutter)
                        .padding(.top, Spacing.xxs)
                        .offset(y: drag)
                        .gesture(dismissGesture)
                        .transition(motion.toastTransition)
                        .id(message.id)
                }
            }
            .task(id: message?.id) {
                guard let message else { return }
                try? await Task.sleep(for: .seconds(message.holdDuration))
                guard !Task.isCancelled else { return }
                hide()
            }
    }

    private func show(_ new: ToastMessage) {
        drag = 0
        motion.perform(MotionTokens.feedback) { message = new }
        switch new.kind {
        case .success: haptics.success()
        case .error: haptics.error()
        case .info: break
        }
        UIAccessibility.post(notification: .announcement, argument: new.text)
    }

    private func hide() {
        motion.perform(MotionTokens.transition) { message = nil }
    }

    /// Follows the finger upwards only; past the threshold it goes, otherwise it springs back.
    private var dismissGesture: some Gesture {
        DragGesture(minimumDistance: Spacing.xs)
            .onChanged { drag = min(0, $0.translation.height) }
            .onEnded { value in
                if value.translation.height < -Spacing.l || value.predictedEndTranslation.height < -Spacing.xl * 2 {
                    hide()
                } else {
                    motion.perform(MotionTokens.snap) { drag = 0 }
                }
            }
    }
}

struct ToastView: View {
    let message: ToastMessage

    var body: some View {
        HStack(spacing: Spacing.s) {
            ToastIcon(kind: message.kind)
            Text(verbatim: message.text)
                .font(Typography.body.weight(.semibold))
                .foregroundStyle(Color.ink900)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, Spacing.s)
        .padding(.trailing, Spacing.m)
        .padding(.vertical, Spacing.s)
        .frame(minHeight: Spacing.toastMinHeight)
        .toastSurface()
        .accessibilityElement(children: .combine)
    }
}

private extension View {
    /// The system's own floating surface, no card border (`design/DESIGN_SYSTEM.md` 5.8).
    @ViewBuilder
    func toastSurface() -> some View {
        // One line is a capsule; two lines keep the same corner, half a one-line toast's height.
        let shape = RoundedRectangle(cornerRadius: Spacing.toastMinHeight / 2, style: .continuous)
        if #available(iOS 26.0, *) {
            glassEffect(.regular, in: shape)
        } else {
            background {
                shape
                    .fill(.regularMaterial)
                    .shadow(color: Color.ink950.opacity(0.12), radius: 12, y: 8)
            }
        }
    }
}

private struct ToastIcon: View {
    let kind: ToastMessage.Kind

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 12, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: Spacing.toastIcon, height: Spacing.toastIcon)
            .background(fill, in: Circle())
            .accessibilityHidden(true)
    }

    private var symbol: String {
        switch kind {
        case .success: "checkmark"
        case .info: "info"
        case .error: "exclamationmark"
        }
    }

    private var fill: Color {
        switch kind {
        case .success: .green500
        case .info: .blue500
        case .error: .coral500
        }
    }
}

#Preview {
    VStack(spacing: Spacing.m) {
        ToastView(message: .success("Routine updated"))
        ToastView(message: .info("Added to your next session"))
        ToastView(message: .error("Couldn’t reach Syll. Check your connection and try again."))
        ToastView(message: .success("Report sent. Thank you for helping make Syll better for every learner!"))
    }
    .padding(Spacing.screenGutter)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.ink100)
}
