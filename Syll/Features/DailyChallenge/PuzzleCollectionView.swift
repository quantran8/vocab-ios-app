import SwiftUI

/// Every set begun, finished or not, newest first. A full-screen sheet over the game's main screen ("See all", closed by ✕),
/// or the screen the game opens on from the Profile (left by back, as before).
struct PuzzleCollectionView: View {
    /// A full-screen sheet: ✕ instead of back.
    var isSheet = false
    let onBack: () -> Void
    @Environment(DailyChallengeStore.self) private var store
    @Namespace private var gallery
    /// The wall presented over the collection: zooming out of this picture's tile on iOS 18+, sliding up before.
    @State private var opened: GalleryTarget?
    /// The picture the wall shows now, so closing zooms back into its tile even after a swipe.
    @State private var shown: GalleryTarget?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                ScreenTitle("Picture collection")
                if let sets = store.collection ?? store.board.map({ [$0] }), !sets.isEmpty {
                    // One set at a time, so the page stays 12 pictures long however many years pass. Newest first.
                    let index = sets.firstIndex { $0.id == store.collectionYear } ?? 0
                    if sets.count > 1 {
                        yearChips(sets, selected: index)
                    }
                    summary(sets[index])
                    grid(sets[index], set: index)
                } else if store.collectionFailed {
                    Text("Couldn’t load the challenge. Check your connection and try again.")
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, Spacing.m)
        }
        .safeAreaInset(edge: .top) {
            HStack {
                if isSheet {
                    CloseRunButton(label: "Close", action: onBack)
                } else {
                    BackButton(label: "Back", action: onBack)
                }
                Spacer()
            }
            .padding(.horizontal, Spacing.screenGutter)
            .background(Color.canvas)
        }
        .fullScreenCover(item: $opened) { target in
            PuzzleGalleryView(
                set: target.set, start: target.index, onClose: { opened = nil }, hangs: !Self.zooms,
                onPage: { shown = GalleryTarget(set: target.set, index: $0) }
            )
            .galleryZoom(shown ?? target, in: gallery)
            .environment(store)
        }
    }

    private func open(set: Int, index: Int) {
        let target = GalleryTarget(set: set, index: index)
        shown = target
        opened = target
    }

    /// The zoom brings the picture in, so it needn't swing into place as well.
    private static var zooms: Bool {
        if #available(iOS 18.0, *) { true } else { false }
    }

    /// A chip per year; a finished set carries the trophy.
    private func yearChips(_ sets: [PuzzleBoard], selected: Int) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                ForEach(Array(sets.enumerated()), id: \.element.id) { index, board in
                    SelectChip(
                        title: Text(verbatim: board.id),
                        systemImage: board.isComplete ? "trophy.fill" : nil,
                        isSelected: index == selected
                    ) { store.collectionYear = board.id }
                }
            }
        }
        .scrollClipDisabled()
    }

    private func summary(_ board: PuzzleBoard) -> some View {
        Group {
            if board.isComplete {
                Text("You’ve collected the whole \(board.id) set")
            } else {
                Text("\(board.completedCount) of \(board.pictures.count) pictures finished")
            }
        }
        .font(Typography.body)
        .foregroundStyle(Color.bodyInk)
    }

    private func grid(_ board: PuzzleBoard, set: Int) -> some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.gridGutter, alignment: .top), count: 2),
            spacing: Spacing.l
        ) {
            ForEach(board.pictures.indices, id: \.self) { index in
                tile(board, set: set, index: index)
            }
        }
    }

    @ViewBuilder
    private func tile(_ board: PuzzleBoard, set: Int, index: Int) -> some View {
        if board.pictures[index].isComplete {
            Button { open(set: set, index: index) } label: { content(board, set: set, index: index) }
                .buttonStyle(PressScaleButtonStyle())
        } else {
            content(board, set: set, index: index)
                .accessibilityElement(children: .combine)
        }
    }

    private func content(_ board: PuzzleBoard, set: Int, index: Int) -> some View {
        let picture = board.pictures[index]
        return VStack(spacing: Spacing.xs) {
            Color.ink100
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if picture.art != nil {
                        GeometryReader { geometry in
                            PuzzlePictureView(picture: picture, placed: picture.placed, side: geometry.size.width)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
                // Every picture is a zoom source, not only finished ones: after a swipe, the wall closes into whichever it shows.
                .galleryZoomSource(GalleryTarget(set: set, index: index), in: gallery)
            Group {
                if picture.isComplete {
                    Text(verbatim: picture.name(in: .active))
                        .fontWeight(.bold)
                        .foregroundStyle(Color.ink)
                } else if index == board.current {
                    Text("Pieces: \(picture.placed.count) of \(picture.pieces)")
                        .foregroundStyle(Color.rewardInk)
                } else {
                    Text("\(picture.pieces) pieces")
                        .foregroundStyle(Color.mutedInk)
                }
            }
            .font(Typography.secondary.weight(.semibold))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .lineLimit(2)
        }
    }
}
