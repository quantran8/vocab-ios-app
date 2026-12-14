import SwiftUI

/// Spelling groups (a live word's syllables) arrive one by one, then join into one word.
struct ChunkMergeView: View {
    let chunks: [String]
    let wordWidth: CGFloat
    let maxWidth: CGFloat
    @State private var isRevealed = false
    @State private var isMerged = false

    var body: some View {
        HStack(spacing: isMerged ? 0 : Spacing.s) {
            ForEach(Array(chunks.enumerated()), id: \.offset) { index, chunk in
                Text(verbatim: chunk)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, isMerged ? 0 : Spacing.xs)
                    .opacity(isRevealed ? 1 : 0)
                    .offset(y: isRevealed ? 0 : 18)
                    .animation(MotionTokens.introAccent.delay(Double(index) * MotionTokens.introChunkStagger), value: isRevealed)
            }
        }
        .fixedSize()
        .scaleEffect(isMerged ? 1 : spreadScale)
        .onAppear { isRevealed = true }
        // Join is a separate transaction after the groups have arrived. Decorative only:
        // the task is cancelled on replay, skip or navigation, so a stale join can never run.
        .task {
            let delay = Double(chunks.count) * MotionTokens.introChunkStagger + MotionTokens.introChunkHold
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            withAnimation(MotionTokens.introLetter) { isMerged = true }
        }
    }

    /// Apart, the groups are wider than the word the stage was fitted to: shrink them until they join.
    private var spreadScale: CGFloat {
        let count = CGFloat(chunks.count)
        let spread = wordWidth + count * 2 * Spacing.xs + (count - 1) * Spacing.s
        guard wordWidth > 0, maxWidth > 0 else { return 1 }
        return min(1, maxWidth / spread)
    }
}
