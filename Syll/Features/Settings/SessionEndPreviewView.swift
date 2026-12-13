import SwiftUI

/// Settings test tool: the real end-of-session screen with example results and any celebration: a session picks a short
/// one at random, a milestone has its own (docs/celebration-milestones.md). No session, no API.
/// Variant names are the Rive enum keys, so they're shown as data.
struct SessionEndPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var variant = CelebrationVariant.rise
    @State private var perfect = false
    @State private var words = 100
    @State private var tier = TierKey.steadyEffort
    @State private var playing: Demo?

    /// Everything the end screen needs, handed over with the cover: a cover that read `@State` the body doesn't use
    /// would get its first, empty value.
    private struct Demo: Identifiable {
        let id = UUID()
        let result: PracticeResult
        let variant: CelebrationVariant
        let celebration: SessionCelebration
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    SheetTitle("End of session")
                    Text("Plays the real end screen with example results. A session gets a short one at random; each milestone has its own.")
                        .font(Typography.secondary)
                        .foregroundStyle(Color.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                chips("Most sessions", CelebrationVariant.short, selection: $variant) { Text(verbatim: $0.rawValue) }
                chips("Milestones", [.count, .complete, .unlock], selection: $variant) { Text(verbatim: $0.rawValue) }
                options
            }
            .padding(Spacing.screenGutter)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            PinnedActionBar {
                VStack(spacing: Spacing.s) {
                    PrimaryButton(title: "Play animation") { play() }
                    SecondaryButton(title: "Done", kind: .outline) { dismiss() }
                }
            }
        }
        .background(Color.canvas)
        .fullScreenCover(item: $playing) { demo in
            PracticeResultsView(
                result: demo.result,
                fixedVariant: demo.variant,
                sampleCelebration: demo.celebration,
                onDone: { playing = nil }
            )
            .background(Color.canvas)
        }
    }

    /// What the chosen celebration depends on.
    @ViewBuilder private var options: some View {
        switch variant {
        case .count:
            chips("Words learned", [50, 100, 1000, 10000], selection: $words) { Text($0, format: .number) }
        case .unlock:
            chips("Tier", TierKey.allCases.filter { $0 != .unknown }, selection: $tier) { Text($0.name) }
        case .complete:
            EmptyView()
        default:
            Toggle("Perfect session", isOn: $perfect)
                .padding(Spacing.m)
                .tint(Color.interactive)
                .font(Typography.body.weight(.semibold))
                .foregroundStyle(Color.ink)
                .cardSurface()
        }
    }

    private func chips<Item: Hashable>(_ title: LocalizedStringKey, _ items: [Item], selection: Binding<Item>,
                                       label: @escaping (Item) -> Text) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(title)
                .font(Typography.emphasis)
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: Spacing.xs, alignment: .leading)],
                      alignment: .leading, spacing: Spacing.xs) {
                ForEach(items, id: \.self) { item in
                    SelectChip(title: label(item), isSelected: item == selection.wrappedValue) { selection.wrappedValue = item }
                }
            }
        }
    }

    /// Example results that agree with the title: nothing missed for a perfect session.
    private func play() {
        let fixtures = ResultLabFixtures.load()
        let id = celebration.perfect ? "daily-review-only" : "daily-chain"
        guard let fixture = fixtures.first(where: { $0.id == id }) ?? fixtures.first else { return }
        playing = Demo(result: fixture.result, variant: variant, celebration: celebration)
    }

    private var celebration: SessionCelebration {
        switch variant {
        case .count:
            SessionCelebration(milestone: .words(words), earnedLP: 45)
        case .complete:
            SessionCelebration(milestone: .collection, collectionName: "Everyday", earnedLP: 45)
        case .unlock:
            SessionCelebration(milestone: .tier(level: (TierKey.allCases.firstIndex(of: tier) ?? 0) + 1, key: tier), earnedLP: 45)
        default:
            SessionCelebration(perfect: perfect, title: perfect ? "Perfect session" : "Nice work", earnedLP: 45)
        }
    }
}

#Preview {
    SessionEndPreviewView()
}
