import SwiftUI

/// Fix one or more graphemes: select a slot, then tap its replacement on the letter keyboard; the key's
/// letter flies up into the slot and the old one is thrown away. The delete key removes the grapheme.
/// Fixes stay put while other slots are selected; picking the original letter again undoes a fix.
struct SurgeryTaskView: View {
    let attempt: TaskAttempt
    @Environment(PracticeSessionStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var selectedIndex: Int?
    /// Grapheme index → its fix; "" when the letter is deleted. Slots without an entry keep their letter.
    @State private var fixes: [Int: String] = [:]
    /// The keyboard closes once a key is picked and reopens when the selected slot is tapped again.
    /// The app's direction, for the interface text inside the left-to-right board.
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var isKeyboardOpen = true
    /// The slot a letter is flying into; it is a grey stand-in until the letter lands.
    @State private var landingIndex: Int?
    @State private var isSwapping = false
    @State private var frames: [LetterFrameID: CGRect] = [:]
    @State private var flyers: [LetterFlyer] = []

    var body: some View {
        TaskScaffold(attempt: attempt) {
            if case .surgery(let word, _, _) = attempt.task.body {
                let letters = PracticeAnswer.graphemes(word)
                VStack(spacing: Spacing.l) {
                    HStack(spacing: LetterBox.gap) {
                        ForEach(Array(letters.enumerated()), id: \.offset) { index, letter in
                            letterBox(letter, index: index, total: letters.count)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    // mt-10 below the question (the scaffold already gives 24).
                    .padding(.top, Spacing.m)

                    if selectedIndex != nil, isKeyboardOpen, !attempt.isFinished {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Eyebrow(text: "Replace with")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, Spacing.xxs)
                                .environment(\.layoutDirection, layoutDirection)
                            LetterKeyboard(
                                isEnabled: attempt.status == .answering && !isSwapping,
                                onLetter: { pick($0) },
                                onDelete: { pick("") }
                            )
                        }
                        .padding(.vertical, Spacing.s)
                        .padding(.horizontal, Spacing.xs)
                        .cardSurface()
                        .transition(motion.reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .coordinateSpace(name: LetterFlyer.space)
                .onPreferenceChange(LetterFramePreference.self) { frames = $0 }
                .overlay(alignment: .topLeading) {
                    ForEach(flyers) { FlyingLetter(flyer: $0) }
                        .allowsHitTesting(false)
                }
                .englishReadingOrder()
            }
        } action: {
            TaskActionBar(
                attempt: attempt,
                checkTitle: "Check fix",
                canCheck: !fixes.isEmpty && !isSwapping,
                onCheck: commitRepair
            )
        }
        .onChange(of: attempt.status) { _, status in
            // On "Try again" the fixes stay, so the learner only changes what was wrong.
            guard status == .answering else { return }
            motion.perform(MotionTokens.snap) {
                selectedIndex = nil
                isKeyboardOpen = true
            }
        }
    }

    private func select(_ index: Int) {
        guard !isSwapping else { return }
        store.answerPicked()
        motion.perform(MotionTokens.snap) {
            if selectedIndex == index {
                // The selected slot toggles the keyboard: closing it deselects, reopening keeps the fix.
                if isKeyboardOpen { selectedIndex = nil } else { isKeyboardOpen = true }
            } else {
                selectedIndex = index
                isKeyboardOpen = true
            }
        }
    }

    /// Throws the slot's current letter away, then flies the tapped key's letter into the slot.
    /// `letter` is "" for the delete key: the slot is left empty.
    private func pick(_ letter: String) {
        guard let index = selectedIndex, !isSwapping, let original = originalLetter(at: index) else { return }
        store.answerPicked()
        let outgoing = fixes[index] ?? original
        // Picking the original letter back undoes the fix.
        let fix: String? = PracticeAnswer.normalize(letter) == PracticeAnswer.normalize(original) && !letter.isEmpty ? nil : letter
        let apply = {
            motion.perform(MotionTokens.snap) {
                fixes[index] = fix
                isKeyboardOpen = false
            }
        }
        guard letter != outgoing else {
            apply()
            return
        }
        guard !motion.reduceMotion, let box = frames[.letter(index)] else {
            apply()
            return
        }
        isSwapping = true

        if !outgoing.isEmpty {
            launch(.thrown(outgoing, from: box), for: LetterFlyer.throwDuration)
        }

        guard !letter.isEmpty, let key = frames[.key(letter)] else {
            apply()
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.deleteSettle) { isSwapping = false }
            return
        }
        landingIndex = index
        // The key's frame is already captured, so the keyboard can leave while the letter flies.
        apply()
        let incoming = LetterFlyer.incoming(letter, from: key, to: box)
        DispatchQueue.main.asyncAfter(deadline: .now() + LetterFlyer.incomingDelay) {
            flyers.append(incoming)
            DispatchQueue.main.asyncAfter(deadline: .now() + LetterFlyer.incomingFlight) {
                landingIndex = nil
                flyers.removeAll { $0.id == incoming.id }
                isSwapping = false
            }
        }
    }

    private func launch(_ flyer: LetterFlyer, for duration: Double) {
        flyers.append(flyer)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            flyers.removeAll { $0.id == flyer.id }
        }
    }

    private func commitRepair() {
        guard !fixes.isEmpty, !isSwapping else { return }
        motion.perform(MotionTokens.snap) { selectedIndex = nil }
        store.submitRepair(edits: fixes)
    }

    private func originalLetter(at index: Int) -> String? {
        guard case .surgery(let word, _, _) = attempt.task.body else { return nil }
        let letters = PracticeAnswer.graphemes(word)
        return letters.indices.contains(index) ? letters[index] : nil
    }

    private static let deleteSettle: Double = 0.3

    private func letterBox(_ letter: String, index: Int, total: Int) -> some View {
        let isSelected = selectedIndex == index
        let fix = fixes[index]
        let isFixed = fix != nil
        let shown = fix ?? letter
        // A deleted slot, or one a letter is landing in, is a grey stand-in like the reorder drop preview.
        let isPlaceholder = landingIndex == index || fix == ""
        return Button {
            select(index)
        } label: {
            LetterBox(
                text: shown,
                tone: isSelected || isFixed ? .tinted : .plain,
                isSelected: isSelected,
                isPlaceholder: isPlaceholder
            )
        }
        .buttonStyle(.plain)
        .trackLetterFrame(.letter(index))
        .disabled(attempt.isFinished || attempt.status != .answering || isSwapping)
        .accessibilityLabel(Text("Letter \(index + 1) of \(total), \(shown)"))
        .accessibilityValue(fix == "" ? Text("Deleted") : Text(verbatim: ""))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

/// A QWERTY letter pad for the fix; the last row ends with a delete key that removes the letter. Also the puzzle's wagered word.
struct LetterKeyboard: View {
    let isEnabled: Bool
    let onLetter: (String) -> Void
    let onDelete: () -> Void

    private static let rows: [[String]] = [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["z", "x", "c", "v", "b", "n", "m"],
    ]
    private static let gap = Spacing.xxs
    private static let rowGap = Spacing.xxs
    private static let keyHeight: CGFloat = 46
    private static let keyRadius: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            let columns = CGFloat(Self.rows[0].count)
            let keyWidth = max(0, (proxy.size.width - Self.gap * (columns - 1)) / columns)
            VStack(spacing: Self.rowGap) {
                ForEach(Array(Self.rows.enumerated()), id: \.offset) { rowIndex, row in
                    HStack(spacing: Self.gap) {
                        ForEach(row, id: \.self) { letter in
                            key(width: keyWidth) {
                                Text(verbatim: letter)
                                    .font(Typography.tileLarge)
                                    .foregroundStyle(Color.ink)
                            } action: {
                                onLetter(letter)
                            }
                            .trackLetterFrame(.key(letter))
                            .accessibilityLabel(Text(verbatim: letter))
                        }
                        if rowIndex == Self.rows.count - 1 {
                            // Two keys wide, the row centered under the others.
                            key(width: keyWidth * 2 + Self.gap, fill: .stroke) {
                                Text("Remove")
                                    .font(Typography.secondary.weight(.semibold))
                                    .foregroundStyle(Color.ink)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            } action: {
                                onDelete()
                            }
                            .accessibilityLabel(Text("Delete letter"))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(height: Self.keyHeight * CGFloat(Self.rows.count) + Self.rowGap * CGFloat(Self.rows.count - 1))
        .englishReadingOrder()
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.6)
    }

    /// A flat key: Ink 100 face (the delete key Ink 200), no border or depth.
    private func key<Label: View>(width: CGFloat, fill: Color = .neutralSurface, @ViewBuilder label: () -> Label, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.keyRadius, style: .continuous)
        return Button(action: action) {
            label()
                .frame(width: width, height: Self.keyHeight)
                .background(fill, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}
