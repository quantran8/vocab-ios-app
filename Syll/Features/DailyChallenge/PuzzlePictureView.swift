import SwiftUI
import UIKit

/// The outline of one piece. `frame` is the part of the picture, in picture units, that fills the view.
struct PuzzlePieceShape: Shape {
    let piece: PuzzleCut.Piece
    var frame = CGRect(x: 0, y: 0, width: PuzzleCut.side, height: PuzzleCut.side)

    func path(in rect: CGRect) -> Path {
        let scale = rect.width / frame.width
        return Path(piece.path).applying(
            CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: -frame.minX, y: -frame.minY)
        )
    }
}

private struct PuzzlePiecesShape: Shape {
    let pieces: [PuzzleCut.Piece]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for piece in pieces { path.addPath(PuzzlePieceShape(piece: piece).path(in: rect)) }
        return path
    }
}

/// The server's paintings, loaded once and kept in memory: one picture is drawn many times, once per placed piece.
@Observable
@MainActor
final class PuzzleImages {
    static let shared = PuzzleImages()

    private(set) var images: [URL: UIImage] = [:]
    @ObservationIgnored private var loading: Set<URL> = []

    func image(_ url: URL) -> UIImage? {
        if let image = images[url] { return image }
        if !loading.contains(url) {
            loading.insert(url)
            Task {
                // URLSession's cache keeps them across launches.
                if let (data, _) = try? await URLSession.shared.data(from: url), let image = UIImage(data: data) {
                    images[url] = image
                }
                loading.remove(url)
            }
        }
        return nil
    }
}

/// The whole painting of one picture.
struct PuzzlePainting: View {
    let art: PuzzleArt?
    let side: CGFloat

    var body: some View {
        switch art {
        case .demo(let crop):
            let full = side / crop.side
            Image("PuzzleDemo")
                .resizable()
                .interpolation(.high)
                .frame(width: full, height: full)
                .offset(x: -crop.x * full, y: -crop.y * full)
                .frame(width: side, height: side, alignment: .topLeading)
                .clipped()
                .accessibilityHidden(true)
        case .remote(let url):
            if let image = PuzzleImages.shared.image(url) {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: side, height: side)
                    .accessibilityHidden(true)
            } else {
                Color.neutralSurface
                    .frame(width: side, height: side)
                    .skeletonSweep()
                    .accessibilityHidden(true)
            }
        case nil:
            Color.neutralSurface.frame(width: side, height: side)
        }
    }
}

/// A picture with the pieces placed so far. Empty places keep their outline, so the count shows but not the picture.
struct PuzzlePictureView: View {
    let picture: PuzzleBoard.Picture
    let placed: [Int]
    let side: CGFloat
    var radius: CGFloat = Radii.card
    /// The place lit up for a learner who is stuck.
    var shownPlace: Int?

    /// Too small for outlines: places are only separated.
    private var isSmall: Bool { side < 150 }

    var body: some View {
        let cut = PuzzleCut.cut(into: picture.pieces)
        ZStack(alignment: .topLeading) {
            if placed.count == picture.pieces {
                PuzzlePainting(art: picture.art, side: side)
            } else {
                ForEach(cut.pieces.filter { !placed.contains($0.id) && $0.id != shownPlace }) { emptyPlace($0) }
                if let shownPlace {
                    PuzzlePieceShape(piece: cut.pieces[shownPlace])
                        .fill(Color.sun100)
                        .stroke(Color.sun600, lineWidth: 3)
                }
                let pieces = placed.map { cut.pieces[$0] }
                PuzzlePainting(art: picture.art, side: side)
                    .mask { PuzzlePiecesShape(pieces: pieces) }
                PuzzlePiecesShape(pieces: pieces)
                    .stroke(Color.white.opacity(0.7), lineWidth: isSmall ? 0.75 : 1.4)
                // The picture's own edge, rounded corners included, wherever a place is still empty: the clip would cut those
                // outlines in half.
                if !isSmall {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(Color.ink300, lineWidth: 1.8)
                        .mask { PuzzlePiecesShape(pieces: cut.pieces.filter { !placed.contains($0.id) }) }
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        // A picture reads the same way in every language.
        .environment(\.layoutDirection, .leftToRight)
    }

    private func emptyPlace(_ piece: PuzzleCut.Piece) -> some View {
        PuzzlePieceShape(piece: piece)
            .fill(isSmall ? Color.ink100 : .ink50)
            .stroke(isSmall ? Color.white : .ink300, lineWidth: isSmall ? 1.2 : 1.8)
    }
}

/// A piece lying face down: its shape, never its part of the picture. `scale` is points per picture unit.
struct FaceDownPiece: View {
    let piece: PuzzleCut.Piece
    let scale: CGFloat

    private static let depth: CGFloat = 2.5

    var body: some View {
        let shape = PuzzlePieceShape(piece: piece, frame: piece.box)
        ZStack {
            shape
                .fill(Color.sun600)
                .offset(y: Self.depth * scale)
            shape
                .fill(Color.sun300)
                .stroke(Color.sun600, lineWidth: max(1, 1.2 * scale))
        }
        .frame(width: piece.box.width * scale, height: piece.box.height * scale)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// A single piece standing for "a piece of the picture".
struct PuzzlePieceIcon: View {
    let width: CGFloat

    var body: some View {
        let piece = PuzzleCut.cut(into: 15).pieces[8]
        FaceDownPiece(piece: piece, scale: width / piece.box.width)
    }
}

/// Pieces at stake or still to place, in a Sun pill.
struct PuzzlePiecesPill: View {
    let text: Text

    var body: some View {
        HStack(spacing: Spacing.xs) {
            PuzzlePieceIcon(width: 18)
            text
                .font(Typography.actionSmall)
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(Color.sun900)
        .padding(.horizontal, Spacing.s)
        .frame(minHeight: 32)
        .background(Color.sun100, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// "Pieces: 3 of 5", or the name of a finished picture, which nobody sees before.
struct PuzzleCaption: View {
    let picture: PuzzleBoard.Picture
    let placed: Int

    var body: some View {
        if placed == picture.pieces {
            Text(verbatim: "“\(picture.name(in: .active))”")
                .font(Typography.wordClass.weight(.bold))
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        } else {
            Text("Pieces: \(placed) of \(picture.pieces)")
                .font(Typography.secondary.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.rewardInk)
        }
    }
}

/// The collection in four tiles around the current picture. On the game's main screen and on the Profile.
struct PuzzleShelf: View {
    let board: PuzzleBoard
    let onSeeAll: () -> Void

    private static let count = 4

    var body: some View {
        let done = board.completedCount
        let shown = min(Self.count, board.pictures.count)
        let first = max(0, min(done - 2, board.pictures.count - shown))
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Picture collection") {
                TextLink(title: "See all", action: onSeeAll)
                    .padding(.vertical, -Spacing.s)
            }
            HStack(spacing: Spacing.gridGutter) {
                ForEach(first..<(first + shown), id: \.self) { index in
                    Color.ink100
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            if board.pictures[index].art != nil {
                                GeometryReader { geometry in
                                    PuzzlePictureView(
                                        picture: board.pictures[index], placed: board.pictures[index].placed,
                                        side: geometry.size.width, radius: Radii.tile
                                    )
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: Radii.tile, style: .continuous))
                }
                ForEach(shown..<Self.count, id: \.self) { _ in Color.clear.aspectRatio(1, contentMode: .fit) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(done) of \(board.pictures.count) pictures finished"))
        }
    }
}

/// The way in, on Home under today's lesson (and in the Practice Lab): the picture so far, what is next, and the piece count.
struct PuzzleEntryCard: View {
    @Environment(DailyChallengeStore.self) private var store
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.m) {
                thumbnail
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text("Puzzle Challenge")
                        .font(Typography.emphasis)
                        .foregroundStyle(Color.ink)
                    if let board = store.board, board.isComplete {
                        Text("You’ve collected the whole \(board.id) set")
                            .font(Typography.secondary.weight(.semibold))
                            .foregroundStyle(Color.rewardInk)
                    } else {
                        next
                            .font(Typography.secondary)
                        if let board = store.board, let picture = board.current, !isLocked {
                            Text("Pieces: \(board.pictures[picture].placed.count) of \(board.pictures[picture].pieces)")
                                .font(Typography.micro.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(Color.rewardInk)
                        }
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if !isLocked {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Color.ink400)
                        .flipsForRightToLeftLayoutDirection(true)
                        .accessibilityHidden(true)
                }
            }
            .padding(Spacing.m)
            .cardSurface()
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(isLocked)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isLocked ? [] : .isButton)
    }

    private var isLocked: Bool {
        if case .locked = store.status { return true }
        return false
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let board = store.board, board.isComplete {
            PuzzlePoster(board: board, columns: 2, count: 4, width: 64, gap: 2, radius: 0)
                .clipShape(RoundedRectangle(cornerRadius: Radii.tile, style: .continuous))
        } else if let board = store.board, board.pictures.indices.contains(store.currentPicture) {
            let picture = board.pictures[store.currentPicture]
            PuzzlePictureView(picture: picture, placed: picture.placed, side: 64, radius: Radii.tile)
        } else {
            RoundedRectangle(cornerRadius: Radii.tile, style: .continuous)
                .fill(Color.neutralSurface)
                .frame(width: 64, height: 64)
        }
    }

    private var next: some View {
        Group {
            switch store.status {
            case .placePiece: Text("A piece is waiting for its place").foregroundStyle(Color.ink).fontWeight(.semibold)
            case .inProgress: Text("Turn in progress").foregroundStyle(Color.ink).fontWeight(.semibold)
            case .ready, .hidden: Text("New turn ready").foregroundStyle(Color.ink).fontWeight(.semibold)
            case .replay: Text("One more try left").foregroundStyle(Color.ink).fontWeight(.semibold)
            case .locked(let words): Text("Learn \(words) more words to unlock").foregroundStyle(Color.bodyInk)
            case .waiting(let days, let today): StudyDaysText(days: days, studyTodayCounts: today).foregroundStyle(Color.bodyInk)
            }
        }
    }
}

/// How the next turn opens.
struct StudyDaysText: View {
    let days: Int?
    var studyTodayCounts = false

    var body: some View {
        if let days, days > 1 {
            Text("Study \(days) more days to play again")
        } else if days == 1, studyTodayCounts {
            Text("Study today to play again")
        } else if days == 1 {
            Text("Study \(1) more days to play again")
        } else {
            Text("No new turn for now")
        }
    }
}

/// Finished pictures side by side, like one poster.
struct PuzzlePoster: View {
    let board: PuzzleBoard
    var columns = 3
    var count = Int.max
    let width: CGFloat
    var gap: CGFloat = Spacing.xxs
    var radius: CGFloat = Radii.badge

    var body: some View {
        let side = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(side), spacing: gap), count: columns), spacing: gap) {
            ForEach(Array(board.pictures.prefix(count).enumerated()), id: \.offset) { _, picture in
                PuzzlePainting(art: picture.art, side: side)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
        }
        .frame(width: width)
        .accessibilityHidden(true)
    }
}
