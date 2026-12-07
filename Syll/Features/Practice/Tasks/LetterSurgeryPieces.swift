import SwiftUI

/// One letter of a misspelled word: 38 × 50 at most. Shared by the surgery task and the Daily Challenge.
struct LetterBox: View {
    /// `waiting`: locked in and being judged (the Daily Challenge's wager), Ink 300 like a recording being scored.
    enum Tone { case plain, tinted, correct, wrong, waiting }

    static let gap = Spacing.xxs
    private static let width: CGFloat = 38
    private static let height: CGFloat = 50

    let text: String
    var tone: Tone = .plain
    var isSelected = false
    /// A grey stand-in, like the reorder drop preview: the letter is deleted, or one is about to land.
    var isPlaceholder = false
    /// A place left empty by mistake: dashed border, no letter.
    var isDashed = false
    /// An extra letter that will go.
    var isStruck = false
    /// 0…1: the judging sweep passing over a `waiting` letter, which brightens to Ink on a Blue 50 face.
    var glow: Double = 0

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radii.chip, style: .continuous)
        letter(ink)
            .overlay { if glow > 0 { letter(.ink).opacity(glow) } }
            .padding(.horizontal, 2)
            .frame(minWidth: 0, maxWidth: Self.width, minHeight: Self.height)
            .background(isPlaceholder ? Color.neutralSurface : face, in: shape)
            .background { if glow > 0 { shape.fill(Color.selectedSurface).opacity(glow) } }
            .overlay {
                if isSelected {
                    shape.strokeBorder(Color.interactive, lineWidth: Borders.card)
                } else if isDashed {
                    shape.strokeBorder(border, style: StrokeStyle(lineWidth: Borders.card, dash: [4, 3]))
                } else if !isPlaceholder {
                    shape.strokeBorder(border, lineWidth: Borders.card)
                }
            }
            // The selected box gets a 4 pt Blue 100 halo, like a focused field.
            .background {
                if isSelected {
                    shape.inset(by: -Borders.focusHalo).fill(Color.focusHalo)
                }
            }
    }

    private func letter(_ color: Color) -> some View {
        Text(verbatim: isPlaceholder || isDashed ? " " : text)
            .font(.system(.title2, design: .monospaced, weight: .bold))
            .strikethrough(isStruck)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
    }

    private var ink: Color {
        switch tone {
        case .plain: .ink
        case .tinted: .selectedInk
        case .correct: .successInk
        case .wrong: .errorInk
        case .waiting: .ink300
        }
    }

    private var face: Color {
        switch tone {
        case .plain, .waiting: .surface
        case .tinted: .selectedSurface
        case .correct: .successSurface
        case .wrong: .errorSurface
        }
    }

    private var border: Color {
        switch tone {
        case .plain, .waiting: .stroke
        case .tinted: .selectedDepth
        case .correct: .success
        case .wrong: .error
        }
    }
}

enum LetterFrameID: Hashable {
    case letter(Int)
    case key(String)
}

struct LetterFlyer: Identifiable {
    /// The coordinate space the frames are measured in; set on the view that overlays the flyers.
    static let space = "surgery"
    static let throwDuration: Double = 0.7
    /// The new letter leaves just after the old one is thrown, so the two don't overlap in the slot.
    static let incomingDelay: Double = 0.12
    /// `MotionTokens.snap` mostly settles in this time; the slot then shows the letter for real.
    static let incomingFlight: Double = 0.42

    let id = UUID()
    let letter: String
    let from: CGPoint
    let control: CGPoint
    let to: CGPoint
    let size: CGSize
    let spin: Double
    /// True for the discarded letter (flies off screen); false for the key's letter flying into the slot.
    let isThrown: Bool

    /// Lobbed up in a parabola: the apex sits well above the box, then it drops away off one side.
    static func thrown(_ letter: String, from box: CGRect) -> LetterFlyer {
        let center = CGPoint(x: box.midX, y: box.midY)
        let side: CGFloat = Bool.random() ? 1 : -1
        let lift = CGFloat.random(in: 420...560)
        return LetterFlyer(
            letter: letter,
            from: center,
            control: CGPoint(x: center.x + side * 260, y: center.y - lift * 2),
            to: CGPoint(x: center.x + side * 640, y: center.y + 80),
            size: box.size,
            spin: Double(side) * Double.random(in: 120...240),
            isThrown: true
        )
    }

    /// Rises from the key and arcs over into the slot.
    static func incoming(_ letter: String, from key: CGRect, to box: CGRect) -> LetterFlyer {
        let start = CGPoint(x: key.midX, y: key.midY)
        let center = CGPoint(x: box.midX, y: box.midY)
        return LetterFlyer(
            letter: letter,
            from: start,
            control: CGPoint(x: (start.x + center.x) / 2, y: min(start.y, center.y) - 60),
            to: center,
            size: box.size,
            spin: 0,
            isThrown: false
        )
    }
}

struct FlyingLetter: View {
    let flyer: LetterFlyer
    @State private var arrived = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radii.chip, style: .continuous)
        // Both pieces wear the selected look: the slot they leave or land in is the selected one.
        Text(verbatim: flyer.letter)
            .font(.system(.title2, design: .monospaced, weight: .bold))
            .foregroundStyle(Color.selectedInk)
            .frame(width: flyer.size.width, height: flyer.size.height)
            .background(Color.selectedSurface, in: shape)
            .overlay(shape.strokeBorder(Color.interactive, lineWidth: Borders.card))
            .scaleEffect(arrived ? (flyer.isThrown ? 1.4 : 1) : (flyer.isThrown ? 1.3 : 0.8))
            .rotationEffect(.degrees(arrived ? flyer.spin : 0))
            .opacity(arrived && flyer.isThrown ? 0 : 1)
            .position(flyer.from)
            .modifier(ArcEffect(progress: arrived ? 1 : 0, from: flyer.from, control: flyer.control, to: flyer.to))
            .onAppear {
                withAnimation(flyer.isThrown ? .easeIn(duration: 0.65) : MotionTokens.snap) { arrived = true }
            }
    }
}

/// Moves a view along a quadratic Bézier from `from` to `to`; `progress` is animatable.
private struct ArcEffect: GeometryEffect {
    var progress: CGFloat
    let from: CGPoint
    let control: CGPoint
    let to: CGPoint

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let t = progress, u = 1 - t
        let x = u * u * from.x + 2 * u * t * control.x + t * t * to.x
        let y = u * u * from.y + 2 * u * t * control.y + t * t * to.y
        return ProjectionTransform(CGAffineTransform(translationX: x - from.x, y: y - from.y))
    }
}

struct LetterFramePreference: PreferenceKey {
    static var defaultValue: [LetterFrameID: CGRect] = [:]
    static func reduce(value: inout [LetterFrameID: CGRect], nextValue: () -> [LetterFrameID: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

extension View {
    func trackLetterFrame(_ id: LetterFrameID) -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(key: LetterFramePreference.self, value: [id: proxy.frame(in: .named(LetterFlyer.space))])
            }
        )
    }
}
