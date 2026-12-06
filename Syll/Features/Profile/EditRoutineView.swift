import SwiftUI

/// Sheet editing only the routine (session size, learning days, reminder); topics are untouched.
/// Speaking practice and "Learn more meanings" are switches on the Profile card instead.
/// Dismissing discards the draft.
struct EditRoutineView: View {
    /// Saves the routine; throwing keeps the sheet open with the error.
    let onSave: @MainActor (LearningPreferences) async throws -> Void
    @Environment(AppSettingsStore.self) private var settings
    @State private var draft: LearningPreferences

    init(initial: LearningPreferences, onSave: @escaping @MainActor (LearningPreferences) async throws -> Void) {
        self.onSave = onSave
        _draft = State(initialValue: initial)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    SheetCloseButton()
                }

                SheetTitle("Your routine")
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, Spacing.l)

                VStack(alignment: .leading, spacing: Spacing.l) {
                    SessionSizeEditor(preferences: $draft)
                    LearningDaysPicker(
                        selected: draft.learningDays,
                        onToggleDay: { day in
                            draft.toggleDay(day)
                            settings.feedback.selectionChanged()
                        },
                        onToggleEveryDay: {
                            draft.toggleEveryDay()
                            settings.feedback.selectionChanged()
                        }
                    )
                    ReminderPicker(preferences: $draft)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.l)
        }
        .safeAreaInset(edge: .bottom) {
            saveBar
        }
    }

    private var saveBar: some View {
        PinnedActionBar {
            PlanSaveButton(
                requirement: "Choose at least one learning day",
                isEnabled: draft.isComplete
            ) {
                try await onSave(draft)
            }
        }
    }
}
