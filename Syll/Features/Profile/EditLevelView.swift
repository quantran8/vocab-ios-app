import SwiftUI

/// The level choice shared by the Level sheet and the Focus sheet's level page: the placement test card, the
/// levels (with each level's main topics when the collection describes them) and the test itself.
struct LevelChoiceSection: View {
    let selected: CEFRLevel?
    var collection: VocabCollection? = nil
    let onSelect: (CEFRLevel) -> Void
    /// The test saved a level on the server and the learner accepted it ("Done").
    let onPlaced: (CEFRLevel) -> Void
    /// The learner left the test result to choose by hand; the test's own level, if it had one, comes along.
    let onChooseByHand: (CEFRLevel?) -> Void
    @Environment(PlacementTestStore.self) private var placement
    @Environment(\.motion) private var motion
    @State private var isTakingTest = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Syll brings words at this level and above first, then easier ones.")
                .font(Typography.secondary)
                .foregroundStyle(Color.bodyInk)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, Spacing.l)

            PlacementTestCard {
                placement.start()
                isTakingTest = true
            }

            Eyebrow(text: "Or choose it yourself")
                .padding(.top, Spacing.l)
                .padding(.bottom, Spacing.xs)

            LevelList(selected: selected, collection: collection) { level in
                guard level != selected else { return }
                motion.perform(MotionTokens.snap) { onSelect(level) }
            }
        }
        .fullScreenCover(isPresented: $isTakingTest) {
            PlacementTestView(
                doneTitle: "Done",
                onDone: { result in
                    isTakingTest = false
                    onPlaced(result.proficiencyLevel)
                },
                onChooseLevel: { result in
                    isTakingTest = false
                    onChooseByHand(result?.proficiencyLevel)
                },
                onLeave: { isTakingTest = false }
            )
        }
    }
}

/// Sheet changing the vocabulary level. Dismissing discards the draft.
struct EditLevelView: View {
    /// Saves the level; throwing keeps the sheet open with the error.
    let onSave: @MainActor (CEFRLevel) async throws -> Void
    /// The placement test saved a new level and the learner accepted it.
    let onPlaced: () -> Void
    @Environment(AppSettingsStore.self) private var settings
    /// What the server holds. A finished test changes it while this sheet stays open.
    @State private var saved: CEFRLevel?
    @State private var draft: CEFRLevel?
    private let collection: VocabCollection?

    init(initial: CEFRLevel?, collection: VocabCollection? = nil, onSave: @escaping @MainActor (CEFRLevel) async throws -> Void, onPlaced: @escaping () -> Void) {
        self.onSave = onSave
        self.onPlaced = onPlaced
        self.collection = collection
        _saved = State(initialValue: initial)
        _draft = State(initialValue: initial)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    SheetCloseButton()
                }

                SheetTitle("Vocabulary level")
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, Spacing.s)

                LevelChoiceSection(
                    selected: draft,
                    collection: collection,
                    onSelect: { level in
                        draft = level
                        settings.feedback.selectionChanged()
                    },
                    onPlaced: { _ in onPlaced() },
                    onChooseByHand: { level in
                        if let level {
                            saved = level
                            draft = level
                        }
                    }
                )
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.l)
        }
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                PlanSaveButton(
                    requirement: "Choose your level",
                    isEnabled: draft != nil && draft != saved
                ) {
                    guard let draft else { return }
                    try await onSave(draft)
                }
            }
        }
    }
}
