import SwiftUI

/// "Save changes" of the plan sheets (level, focus, routine). The sheet stays open while it saves, and when the
/// save fails the error shows above the button with the draft kept, so the learner can try again.
/// On success the caller closes the sheet and confirms with a toast.
struct PlanSaveButton: View {
    let requirement: LocalizedStringKey
    let isEnabled: Bool
    let save: @MainActor () async throws -> Void
    @Environment(AppSettingsStore.self) private var settings
    @Environment(\.motion) private var motion
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: Spacing.s) {
            if let errorMessage {
                Text(verbatim: errorMessage)
                    .font(Typography.micro.weight(.semibold))
                    .foregroundStyle(Color.errorInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
            PrimaryButton(
                title: isSaving ? "Saving…" : "Save changes",
                // The requirement only explains a button the draft keeps off, not one busy saving.
                requirement: isSaving ? nil : requirement,
                isEnabled: isEnabled && !isSaving,
                action: run
            )
        }
        // A save in flight is bounded by the API timeout; closing then would lose its answer.
        .interactiveDismissDisabled(isSaving)
    }

    private func run() {
        isSaving = true
        Task { @MainActor in
            do {
                try await save()
            } catch {
                let message = error.asAPIError.userMessage
                motion.perform(MotionTokens.feedback) { errorMessage = message }
                settings.feedback.error()
                UIAccessibility.post(notification: .announcement, argument: message)
            }
            isSaving = false
        }
    }
}
