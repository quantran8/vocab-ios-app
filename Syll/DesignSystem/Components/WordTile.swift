import SwiftUI

enum WordTileVisualState: Equatable {
    case idle, pressed, dragging, selected, correct, incorrect, disabled
}

struct WordTile: View {
    let text: String
    let visualState: WordTileVisualState
    /// Face height floor; callers raise it to equalize a group of tiles.
    var minHeight: CGFloat = Spacing.tileMinHeight
    /// Each change sinks the face into its depth and springs it back up.
    var bounceTrigger = 0
    var font: Font = Typography.tile
    /// Leading icon, e.g. the ⌫ of a "Remove" tile.
    var systemImage: String? = nil
    /// An action among answer tiles (the puzzle's "Remove"): Ink 100 face on an Ink 300 edge until it is picked, like a
    /// keyboard's function key next to its letter keys. Feedback states look like any tile.
    var isFunctionKey = false
    @Environment(\.motion) private var motion

    var body: some View {
        // Read on the main actor; the keyframe content closure is Sendable.
        let faceDrop = faceDrop
        label
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .font(font)
        .foregroundStyle(foreground)
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.m)
        .frame(maxWidth: .infinity, minHeight: minHeight)
        .background(face, in: shape)
        .overlay(shape.strokeBorder(border, lineWidth: borderWidth))
        .keyframeAnimator(initialValue: CGFloat.zero, trigger: bounceTrigger) { face, sink in
            face.offset(y: min(faceDrop + sink, Spacing.tileDepth - 1))
        } keyframes: { _ in
            CubicKeyframe(Spacing.tileDepth - 1, duration: 0.07)
            SpringKeyframe(0, duration: 0.15, spring: .bouncy(duration: 0.1, extraBounce: 0.05))
        }
        .background(shape.fill(depth).offset(y: Spacing.tileDepth))
        .padding(.bottom, Spacing.tileDepth)
        .shadow(
            color: visualState == .dragging ? Color.ink.opacity(0.14) : .clear,
            radius: visualState == .dragging ? 10 : 0,
            y: visualState == .dragging ? 6 : 0
        )
        .scaleEffect(scale)

        .contentShape(shape)
        .animation(motion.animation(visualState == .pressed ? MotionTokens.press : MotionTokens.lift), value: visualState)
    }

    private var label: Text {
        guard let systemImage else { return Text(verbatim: text) }
        // Icon only when there is no text (the puzzle's ⌫ key); the caller gives it an accessibility label.
        return text.isEmpty ? Text(Image(systemName: systemImage)) : Text(Image(systemName: systemImage)) + Text(verbatim: " " + text)
    }

    /// The function-key colours apply while the tile is still a choice.
    private var isKeyFace: Bool { isFunctionKey && [.idle, .pressed, .disabled].contains(visualState) }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Radii.tile, style: .continuous) }

    private var faceDrop: CGFloat {
        switch visualState {
        case .pressed: Spacing.tileDepth - 1
        default: 0
        }
    }

    private var scale: CGFloat {
        switch visualState {
        case .dragging: motion.liftedScale
        default: 1
        }
    }

    private var foreground: Color {
        switch visualState {
        case .correct: .successInk
        case .incorrect: .errorInk
        case .selected, .dragging: .selectedInk
        case .disabled: .ink400
        default: isKeyFace ? .ink800 : .ink
        }
    }

    private var face: Color {
        switch visualState {
        case .selected, .dragging: .selectedSurface
        case .correct: .successSurface
        case .incorrect: .errorSurface
        default: isKeyFace ? .ink100 : .surface
        }
    }

    private var depth: Color {
        switch visualState {
        case .selected: .selectedDepth
        case .dragging: .clear
        case .correct: .successDepth
        case .incorrect: .errorDepth
        default: isKeyFace ? .ink300 : .tileDepth
        }
    }

    private var border: Color {
        switch visualState {
        case .pressed, .selected, .dragging: .interactive
        case .correct: .success
        case .incorrect: .error
        default: .stroke
        }
    }

    private var borderWidth: CGFloat { Borders.card }
}

#Preview {
    VStack(spacing: Spacing.s) {
        WordTile(text: "appreciate", visualState: .idle)
        WordTile(text: "appreciate", visualState: .pressed)
        WordTile(text: "appreciate", visualState: .selected)
        WordTile(text: "appreciate", visualState: .dragging)
        WordTile(text: "appreciate", visualState: .correct)
        WordTile(text: "arrive", visualState: .incorrect)
        WordTile(text: "belong", visualState: .disabled)
    }
    .padding()
    .background(Color.canvas)
}
