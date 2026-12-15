import SwiftUI
import UIKit

/// Placing the pieces just earned: three lie face down, every empty place shows its outline, and the learner finds which fits
/// where by its shape. Drag a piece, or tap it and then a place. VoiceOver places the chosen piece by itself.
struct PuzzlePlacingView: View {
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var boardFrame: CGRect = .zero
    @State private var lifted: Lifted?
    @State private var selected: Int?
    /// The piece has finished turning over and belongs to the picture.
    @State private var settledPiece: Int?
    /// Counts the pictures celebrated here: each one starts the confetti afresh, which then falls out by itself.
    @State private var confettiRuns = 0

    private struct Lifted: Equatable {
        let piece: Int
        let start: CGPoint
        var location: CGPoint
        /// Past the distance of a tap.
        var isDragging = false
    }

    private static let space = "puzzle"
    private static let trayHeight: CGFloat = 136
    private static let pieceSize = CGSize(width: 96, height: 108)
    private static let dragThreshold: CGFloat = 6

    var body: some View {
        GeometryReader { geometry in
            let side = max(200, min(geometry.size.width - Spacing.screenGutter * 2, geometry.size.height - 380, 480))
            ZStack(alignment: .topLeading) {
                VStack(spacing: Spacing.s) {
                    header
                    title
                    board(side: side)
                    PuzzleCaption(picture: picture, placed: picture.placed.count)
                    if isPlacing { tray(side: side).padding(.top, Spacing.xxs) }
                    Spacer(minLength: 0)
                    if !isPlacing {
                        PrimaryButton(title: "Continue") { store.continueAfterPlacing() }
                            .padding(.horizontal, Spacing.screenGutter)
                            .padding(.bottom, PinnedBarInset.bottom)
                    }
                }
                .frame(maxWidth: .infinity)
                if let lifted, lifted.isDragging {
                    FaceDownPiece(piece: cut.pieces[lifted.piece], scale: side / PuzzleCut.side)
                        .shadow(color: .ink950.opacity(0.3), radius: 10, y: 8)
                        .position(lifted.location)
                        .environment(\.layoutDirection, .leftToRight)
                        .allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: Self.space)
        }
        .overlay {
            // Confetti only: Syllie would fly over the picture just finished (flow 10.13f). It outlasts the
            // celebration and falls out by itself rather than vanishing halfway.
            if confettiRuns > 0 {
                ConfettiBurst()
                    .id(confettiRuns)
            }
        }
        .onChange(of: store.celebratesPicture) { _, celebrates in if celebrates { confettiRuns += 1 } }
        .animation(motion.animation(MotionTokens.transition), value: store.celebratesPicture)
        .animation(motion.animation(MotionTokens.transition), value: isPlacing)
        .task(id: store.freshPiece) { await settle() }
        .onChange(of: store.hint) { _, hint in announce(hint) }
    }

    private var picture: PuzzleBoard.Picture {
        guard let board = store.board, board.pictures.indices.contains(store.shownPicture) else {
            return PuzzleBoard.Picture(pieces: 5, placed: [], art: nil, names: nil)
        }
        return board.pictures[store.shownPicture]
    }
    private var cut: PuzzleCut { PuzzleCut.cut(into: picture.pieces) }
    private var waiting: Int { store.snapshot?.waitingPieces ?? 0 }
    private var isPlacing: Bool { store.completedPicture == nil && waiting > 0 }

    // MARK: Header

    private var header: some View {
        HStack {
            CloseRunButton(label: "Close") { store.goHome() }
            Spacer()
            if isPlacing { PuzzlePiecesPill(text: Text("\(waiting) pieces to place")) }
        }
        .padding(.horizontal, Spacing.screenGutter)
    }

    private var title: some View {
        VStack(spacing: Spacing.xs) {
            SheetTitle(store.completedPicture == nil ? "Build the picture" : "Picture complete!")
            Text(instruction)
                .font(Typography.secondary)
                .foregroundStyle(Color.bodyInk)
                .frame(minHeight: 40, alignment: .top)
                .opacity(store.completedPicture == nil ? 1 : 0)
                .accessibilityHidden(store.completedPicture != nil)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Spacing.screenGutter)
    }

    private var instruction: LocalizedStringKey {
        guard isPlacing else { return "The other pieces stay here for next time." }
        return switch store.hint {
        case .wrongPlace: "It doesn’t fit there. Try another place."
        case .shownPlace: "The right place is lit up."
        case .notSaved: "That piece couldn’t be saved, so it’s back in the tray. Place it again."
        case nil: "Pick a piece, then drag it to the place it fits."
        }
    }

    // MARK: Board

    private func board(side: CGFloat) -> some View {
        let placed = picture.placed
        let fresh = store.freshPiece.flatMap { placed.contains($0) && settledPiece != $0 ? $0 : nil }
        return ZStack {
            PuzzlePictureView(
                picture: picture, placed: placed.filter { $0 != fresh }, side: side,
                shownPlace: isPlacing ? store.shownPlace : nil
            )
            if let fresh {
                TurningPiece(piece: cut.pieces[fresh], art: picture.art, side: side)
                    .id(fresh)
            }
        }
        .frame(width: side, height: side)
        .environment(\.layoutDirection, .leftToRight)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { boardFrame = $0 }
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .named(Self.space)) { tapBoard(at: $0) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Pieces: \(placed.count) of \(picture.pieces)"))
    }

    private func tapBoard(at point: CGPoint) {
        guard isPlacing, let selected else { return }
        let placed = picture.placed
        let target = cut.pieces.first { !placed.contains($0.id) && $0.path.contains(onPicture(point)) }
        guard let target else { return }
        self.selected = nil
        store.place(selected, at: target.id)
    }

    private func onPicture(_ point: CGPoint) -> CGPoint {
        guard boardFrame.width > 0 else { return .zero }
        let scale = PuzzleCut.side / boardFrame.width
        return CGPoint(x: (point.x - boardFrame.minX) * scale, y: (point.y - boardFrame.minY) * scale)
    }

    // MARK: Tray

    private func tray(side: CGFloat) -> some View {
        let slots = store.tray
        // One scale for every piece of the cut, so sizes compare and nothing jumps when a new piece comes; never larger than on the board.
        let scale = cut.pieces.reduce(side / PuzzleCut.side) {
            min($0, Self.pieceSize.width / $1.box.width, Self.pieceSize.height / $1.box.height)
        }
        return HStack(spacing: 0) {
            ForEach(slots.indices, id: \.self) { slot in
                ZStack {
                    if let id = slots[slot], cut.pieces.indices.contains(id) {
                        trayPiece(cut.pieces[id], scale: scale)
                            .id(id)
                            .transition(motion.popTransition)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.horizontal, Spacing.xs)
        .frame(height: Self.trayHeight)
        .background(Color.quietSurface, in: RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
        .environment(\.layoutDirection, .leftToRight)
        .padding(.horizontal, Spacing.screenGutter)
        .animation(motion.animation(MotionTokens.snap), value: slots)
    }

    private func trayPiece(_ piece: PuzzleCut.Piece, scale: CGFloat) -> some View {
        let isLifted = lifted?.piece == piece.id && lifted?.isDragging == true
        let isSelected = selected == piece.id
        return FaceDownPiece(piece: piece, scale: scale)
            .opacity(isLifted ? 0.25 : 1)
            .scaleEffect(isSelected ? 1.08 : 1)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: Radii.tile, style: .continuous)
                        .fill(Color.focusHalo)
                        .padding(-Spacing.xs)
                }
            }
            .animation(motion.animation(MotionTokens.press), value: isSelected)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(drag(piece))
            .accessibilityElement()
            .accessibilityLabel(Text("Face-down piece"))
            .accessibilityHint(Text("Puts it in its place."))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { store.place(piece.id, at: piece.id) }
    }

    private func drag(_ piece: PuzzleCut.Piece) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .onChanged { value in
                // One piece at a time, whatever a second finger does.
                guard lifted == nil || lifted?.piece == piece.id else { return }
                var next = lifted ?? Lifted(piece: piece.id, start: value.startLocation, location: value.location)
                next.location = value.location
                if !next.isDragging, hypot(value.translation.width, value.translation.height) > Self.dragThreshold {
                    next.isDragging = true
                    selected = nil
                    store.picked()
                }
                lifted = next
            }
            .onEnded { value in
                guard let lifted, lifted.piece == piece.id else { return }
                guard lifted.isDragging else {
                    self.lifted = nil
                    selected = selected == piece.id ? nil : piece.id
                    store.picked()
                    return
                }
                drop(piece, at: value.location)
            }
    }

    /// The piece is held by the middle of its outline; its place is judged by the middle of its cell.
    private func drop(_ piece: PuzzleCut.Piece, at location: CGPoint) {
        var point = onPicture(location)
        point.x += piece.center.x - piece.box.midX
        point.y += piece.center.y - piece.box.midY
        let place = cut.place(nearest: point, placed: picture.placed)
        if let place, store.place(piece.id, at: place) {
            lifted = nil
            return
        }
        guard let start = lifted?.start, !motion.reduceMotion else {
            lifted = nil
            return
        }
        withAnimation(MotionTokens.returnToOrigin) {
            lifted?.location = start
        } completion: {
            lifted = nil
        }
    }

    // MARK: After a piece fits

    private func settle() async {
        guard let piece = store.freshPiece else {
            settledPiece = nil
            return
        }
        settledPiece = nil
        do {
            try await Task.sleep(for: .seconds(motion.reduceMotion ? 0.2 : MotionTokens.pieceFlip + 0.2))
        } catch {
            return
        }
        settledPiece = piece
    }

    private func announce(_ hint: DailyChallengeStore.PlacingHint?) {
        guard UIAccessibility.isVoiceOverRunning, let hint, hint != .shownPlace else { return }
        let message = hint == .notSaved
            ? String(localized: "That piece couldn’t be saved, so it’s back in the tray. Place it again.", bundle: .appLanguage)
            : String(localized: "It doesn’t fit there. Try another place.", bundle: .appLanguage)
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}

/// A piece in its place, turning from its back to its part of the picture.
private struct TurningPiece: View {
    let piece: PuzzleCut.Piece
    let art: PuzzleArt?
    let side: CGFloat
    @Environment(\.motion) private var motion
    @State private var angle: Double = 0

    var body: some View {
        TurningFaces(piece: piece, art: art, side: side, angle: motion.reduceMotion ? 180 : angle)
            .onAppear {
                withAnimation(.easeInOut(duration: MotionTokens.pieceFlip)) { angle = 180 }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct TurningFaces: View, Animatable {
    let piece: PuzzleCut.Piece
    let art: PuzzleArt?
    let side: CGFloat
    var angle: Double

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let shape = PuzzlePieceShape(piece: piece)
        let isFaceUp = angle >= 90
        ZStack {
            if isFaceUp {
                PuzzlePainting(art: art, side: side)
                    .mask { shape }
                shape.stroke(Color.reward, lineWidth: 3)
            } else {
                shape
                    .fill(Color.sun300)
                    .stroke(Color.sun600, lineWidth: 1.8)
            }
        }
        .frame(width: side, height: side)
        .rotation3DEffect(
            .degrees(isFaceUp ? angle - 180 : angle),
            axis: (x: 0, y: 1, z: 0),
            anchor: UnitPoint(x: piece.box.midX / PuzzleCut.side, y: piece.box.midY / PuzzleCut.side),
            perspective: 0.3
        )
    }
}
