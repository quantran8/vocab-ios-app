import Photos
import SwiftUI

/// One set's pictures as a gallery wall (design/ui-design-mockup/ui-mockup.html 10.17–10.17c): an ivory wall, one framed picture at a time with a
/// museum label, swiped along the wall. Opened from a finished picture of the collection; the pictures before and after it,
/// finished or not, hang on the same wall. The collection presents it full screen: zooming out of the picture's tile on iOS 18
/// and later (`galleryZoom`), sliding up and hanging the picture with a swing before that.
struct PuzzleGalleryView: View {
    let set: Int
    let start: Int
    let onClose: () -> Void
    /// The picture swings into place on opening; off when the zoom already brings it in.
    var hangs = true
    /// Tells the presenter which picture is shown, so the zoom ends on that one's tile.
    var onPage: ((Int) -> Void)?
    @Environment(DailyChallengeStore.self) private var store
    @Environment(\.motion) private var motion
    @State private var current: Int
    @State private var isHung = false
    @State private var isFullScreen = false
    @State private var saved: Set<Int> = []
    @State private var couldNotSave = false
    /// The current picture's share image, made once per picture rather than on every redraw.
    @State private var card: UIImage?

    init(set: Int, start: Int, onClose: @escaping () -> Void, hangs: Bool = true, onPage: ((Int) -> Void)? = nil) {
        self.set = set
        self.start = start
        self.onClose = onClose
        self.hangs = hangs
        self.onPage = onPage
        _current = State(initialValue: start)
        _isHung = State(initialValue: !hangs)
    }

    private var board: PuzzleBoard? { (store.collection ?? store.board.map { [$0] })?[safe: set] }

    var body: some View {
        ZStack {
            Color.galleryWall.ignoresSafeArea()
            if let board {
                GeometryReader { geometry in
                    let side = frameSide(in: geometry.size)
                    VStack(spacing: Spacing.m) {
                        TabView(selection: $current) {
                            ForEach(board.pictures.indices, id: \.self) { index in
                                page(board, index: index, side: side)
                                    .tag(index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: side + GalleryLabel.height + Spacing.xl + Spacing.l)
                        dots(board)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .safeAreaInset(edge: .top) {
            HStack {
                BackButton(label: "Back", action: onClose)
                Spacer()
            }
            .padding(.horizontal, Spacing.screenGutter)
        }
        .safeAreaInset(edge: .bottom) { actions }
        .overlay {
            if isFullScreen, let picture = board?.pictures[safe: current] {
                GalleryFullScreen(picture: picture) {
                    motion.perform(MotionTokens.galleryFullScreen) { isFullScreen = false }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            guard !isHung else { return }
            motion.perform(MotionTokens.galleryHang) { isHung = true }
        }
        .onChange(of: current) {
            couldNotSave = false
            onPage?(current)
        }
        .task(id: current) { card = shareCard() }
        .onChange(of: PuzzleImages.shared.images.count) { card = shareCard() }
    }

    /// The frame as wide as the screen's margins allow, smaller on a short screen so the label and dots still fit.
    private func frameSide(in size: CGSize) -> CGFloat {
        let room = size.height - GalleryLabel.height - Spacing.xl * 3
        return max(0, min(size.width - Spacing.screenGutter * 2, room))
    }

    private func page(_ board: PuzzleBoard, index: Int, side: CGFloat) -> some View {
        let picture = board.pictures[index]
        let isEntering = index == start && !isHung
        return VStack(spacing: Spacing.l) {
            Button {
                motion.perform(MotionTokens.galleryFullScreen) { isFullScreen = true }
            } label: {
                GalleryFrame(picture: picture, side: side)
            }
            .buttonStyle(.plain)
            .disabled(!picture.isComplete)
            .accessibilityLabel(GalleryLabel.title(of: picture, at: index))
            .accessibilityHint(picture.isComplete ? Text("Shows the picture full screen") : Text(verbatim: ""))
            .rotationEffect(.degrees(isEntering && !motion.reduceMotion ? MotionTokens.galleryHangTilt : 0), anchor: .top)
            .opacity(isEntering ? 0 : 1)

            GalleryLabel(board: board, index: index)
                .frame(width: side, alignment: .trailing)
                .opacity(isEntering ? 0 : 1)
                .animation(motion.animation(MotionTokens.galleryLabel), value: isHung)
        }
        .padding(.top, Spacing.xl)
        .frame(maxWidth: .infinity)
    }

    /// Where on the wall this picture hangs: the current one dark, pictures with art grey, the rest light.
    private func dots(_ board: PuzzleBoard) -> some View {
        HStack(spacing: Spacing.xs) {
            ForEach(board.pictures.indices, id: \.self) { index in
                Circle()
                    .fill(index == current ? Color.ink800 : board.pictures[index].art != nil ? .ink400 : .ink200)
                    .frame(width: 7, height: 7)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel(Text("Picture \(current + 1) of \(board.pictures.count)"))
    }

    // MARK: Save and share

    @ViewBuilder
    private var actions: some View {
        let picture = board?.pictures[safe: current]
        PinnedActionBar(background: .galleryWall) {
            VStack(spacing: Spacing.s) {
                if couldNotSave {
                    Text("The image couldn’t be saved. Check photo access for Syll in the Settings app.")
                        .font(Typography.secondary)
                        .foregroundStyle(Color.errorInk)
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: Spacing.gridGutter) {
                    let isSaved = saved.contains(current)
                    SecondaryButton(
                        title: isSaved ? "Image saved" : "Save image",
                        systemImage: isSaved ? "checkmark" : "square.and.arrow.down", kind: .outline
                    ) {
                        Task { await save(picture) }
                    }
                    if let picture, let card {
                        ShareLink(
                            item: Image(uiImage: card),
                            preview: SharePreview(Text(verbatim: picture.name(in: .active)), image: Image(uiImage: card))
                        ) {
                            ActionButtonLabel(title: "Share", systemImage: "square.and.arrow.up", iconLeading: true)
                        }
                        .buttonStyle(ActionButtonStyle(kind: .outline))
                    }
                }
            }
            // Only a finished picture is kept or shared; the bar keeps its height so the wall doesn't move.
            .opacity(picture?.isComplete == true ? 1 : 0)
            .disabled(picture?.isComplete != true)
            .accessibilityHidden(picture?.isComplete != true)
        }
    }

    /// Saved: the painting alone, as it came (a Lab crop at the demo painting's size), to use as it is.
    private func painting(_ art: PuzzleArt?) -> UIImage? {
        switch art {
        case .remote(let url):
            return PuzzleImages.shared.image(url)
        case .demo:
            let renderer = ImageRenderer(content: PuzzlePainting(art: art, side: GalleryFrame.demoSide))
            renderer.scale = 1
            return renderer.uiImage
        case nil:
            return nil
        }
    }

    /// Shared: the picture hanging in its frame with its label, so it reads as a collected piece.
    private func shareCard() -> UIImage? {
        guard let board, board.pictures[safe: current]?.isComplete == true else { return nil }
        let renderer = ImageRenderer(content: GalleryShareCard(board: board, index: current)
            .environment(\.locale, AppLanguage.active.locale)
            .environment(\.layoutDirection, AppLanguage.active.layoutDirection))
        renderer.scale = 3
        return renderer.uiImage
    }

    private func save(_ picture: PuzzleBoard.Picture?) async {
        guard !saved.contains(current), let image = painting(picture?.art) else { return }
        do {
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAsset(from: image) }
            saved.insert(current)
            couldNotSave = false
        } catch {
            couldNotSave = true
        }
    }
}

// MARK: - Frame and label

/// A gallery frame: a matte black moulding with depth (lit on top, darker below), a wide warm-white mat whose bevelled window
/// shows a thin light core, the picture set back under the mat's edge, and a soft two-layer shadow on the wall.
struct GalleryFrame: View {
    let picture: PuzzleBoard.Picture
    /// The frame's outer side.
    let side: CGFloat

    /// The Lab's crops have no more detail than the demo painting.
    static let demoSide: CGFloat = 1254
    private static let moulding: CGFloat = 10
    private static let mat: CGFloat = 26
    private static let bevel: CGFloat = 2

    private var pictureSide: CGFloat { max(0, side - 2 * (Self.moulding + Self.mat + Self.bevel)) }

    var body: some View {
        window
            .overlay(alignment: .top) { recess(4, opacity: 0.25) }
            .padding(Self.bevel)
            .background(LinearGradient(colors: [.white, .galleryBevel], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay { Rectangle().strokeBorder(Color.galleryShadow.opacity(0.18), lineWidth: 0.5) }
            .frame(width: side - 2 * Self.moulding, height: side - 2 * Self.moulding)
            .background(Color.galleryMat)
            .overlay(alignment: .top) { recess(5, opacity: 0.3) }
            .overlay { Rectangle().strokeBorder(Color.galleryShadow.opacity(0.12), lineWidth: 1) }
            .padding(Self.moulding)
            .background(
                LinearGradient(
                    stops: [.init(color: .galleryMouldingTop, location: 0), .init(color: .galleryMoulding, location: 0.38),
                            .init(color: .galleryMouldingBottom, location: 1)],
                    startPoint: UnitPoint(x: 0.35, y: 0), endPoint: UnitPoint(x: 0.65, y: 1)
                )
            )
            .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.22)).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(.black.opacity(0.35)).frame(height: 1) }
            .shadow(color: .galleryShadow.opacity(0.3), radius: 1, y: 1)
            .shadow(color: .galleryShadow.opacity(0.35), radius: 14, y: 14)
            // A picture reads the same way in every language.
            .environment(\.layoutDirection, .leftToRight)
    }

    /// The painting with its pieces so far; an empty window for a picture not reached yet, which is never shown.
    @ViewBuilder
    private var window: some View {
        if picture.art != nil {
            PuzzlePictureView(picture: picture, placed: picture.placed, side: pictureSide, radius: 0)
        } else {
            Color.galleryEmpty.frame(width: pictureSide, height: pictureSide)
        }
    }

    /// The shade an edge in front casts on what lies behind it.
    private func recess(_ depth: CGFloat, opacity: Double) -> some View {
        LinearGradient(colors: [Color.galleryShadow.opacity(opacity), .clear], startPoint: .top, endPoint: .bottom)
            .frame(height: depth)
            .allowsHitTesting(false)
    }
}

/// A museum label under the frame's right edge, two lines: the title in italic (the one thing to read), then where the
/// picture hangs and its pieces. Every picture has both lines, so the label keeps its height and the wall doesn't jump
/// while swiping. No divider and no soft shadow, which read as a card: one tight shadow, as if flat on the wall.
struct GalleryLabel: View {
    let board: PuzzleBoard
    let index: Int

    /// Grows with a long title, up to the frame above it.
    static let minWidth: CGFloat = 208
    /// Two lines at the largest allowed text size, plus the padding.
    static let height: CGFloat = 72

    static func title(of picture: PuzzleBoard.Picture, at index: Int) -> Text {
        if picture.isComplete { return Text(verbatim: picture.name(in: .active)) }
        // The name shows only once the picture is finished.
        return picture.art != nil ? Text("Picture in progress") : Text("Not pieced yet")
    }

    var body: some View {
        let picture = board.pictures[index]
        let isCurrent = !picture.isComplete && picture.art != nil
        let pieces = isCurrent
            ? Text("\(picture.placed.count)/\(picture.pieces) placed").fontWeight(.semibold).foregroundStyle(Color.rewardInk)
            : Text("\(picture.pieces) pieces")
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Self.title(of: picture, at: index)
                .font(picture.isComplete ? Typography.body.weight(.semibold).italic() : Typography.body)
                .foregroundStyle(picture.isComplete ? Color.ink : .mutedInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            (Text("Picture \(index + 1)/\(board.pictures.count)") + Text(verbatim: " · ") + pieces)
                .font(Typography.micro)
                .foregroundStyle(Color.bodyInk)
                .monospacedDigit()
                .lineLimit(1)
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .frame(minWidth: Self.minWidth, minHeight: Self.height, maxHeight: Self.height, alignment: .topLeading)
        .background(Color.galleryLabel)
        .clipShape(RoundedRectangle(cornerRadius: 2))
        .shadow(color: .galleryShadow.opacity(0.22), radius: 0.5, y: 1)
        // Fixed height on a wall: the largest text sizes would spill out of the label.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .combine)
    }
}

/// The shared image: the picture hanging on the wall with its label.
private struct GalleryShareCard: View {
    let board: PuzzleBoard
    let index: Int

    private static let frameSide: CGFloat = 320

    var body: some View {
        VStack(spacing: Spacing.l) {
            GalleryFrame(picture: board.pictures[index], side: Self.frameSide)
            GalleryLabel(board: board, index: index)
                .frame(width: Self.frameSide, alignment: .trailing)
        }
        .padding(Spacing.xl)
        .padding(.vertical, Spacing.m)
        .background(Color.galleryWall)
    }
}

// MARK: - Full screen

/// The picture alone, edge to edge on the wall, zoomed by a pinch and moved with a finger; a tap or ✕ goes back.
private struct GalleryFullScreen: View {
    let picture: PuzzleBoard.Picture
    let onClose: () -> Void
    @State private var zoom: CGFloat = 1
    @State private var settledZoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var settledOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geometry in
            let side = geometry.size.width
            ZStack {
                Color.galleryWall.ignoresSafeArea()
                PuzzlePainting(art: picture.art, side: side)
                    .scaleEffect(zoom)
                    .offset(offset)
                    .frame(width: side, height: side)
                    .clipped()
                    .gesture(magnify.simultaneously(with: pan(side: side)))
                    .onTapGesture(perform: onClose)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: picture.name(in: .active)))
                    .accessibilityAddTraits(.isImage)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .safeAreaInset(edge: .top) {
            HStack {
                Spacer()
                CloseRunButton(label: "Close", action: onClose)
            }
            .padding(.horizontal, Spacing.screenGutter)
        }
        .safeAreaInset(edge: .bottom) {
            Text("Pinch to zoom")
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .padding(.bottom, Spacing.xl)
                .accessibilityHidden(true)
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .onChanged { zoom = min(max(settledZoom * $0.magnification, 1), MotionTokens.galleryMaxZoom) }
            .onEnded { _ in
                settledZoom = zoom
                if zoom == 1 { offset = .zero; settledOffset = .zero }
            }
    }

    /// Only a zoomed picture moves, and never past its own edges.
    private func pan(side: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { drag in
                guard zoom > 1 else { return }
                let limit = side * (zoom - 1) / 2
                offset = CGSize(
                    width: min(max(settledOffset.width + drag.translation.width, -limit), limit),
                    height: min(max(settledOffset.height + drag.translation.height, -limit), limit)
                )
            }
            .onEnded { _ in settledOffset = offset }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

// MARK: - Zoom from the collection (iOS 18+)

/// Which picture of which set the wall was opened on.
struct GalleryTarget: Identifiable, Hashable {
    let set: Int
    let index: Int
    var id: String { "\(set)-\(index)" }
}

extension View {
    /// A collection tile the gallery zooms out of, with the tile's rounded corners.
    @ViewBuilder
    func galleryZoomSource(_ target: GalleryTarget, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            matchedTransitionSource(id: target.id, in: namespace) { $0.clipShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous)) }
        } else {
            self
        }
    }

    /// The gallery zooming out of its tile, and back into the tile of the picture shown when it closes.
    @ViewBuilder
    func galleryZoom(_ target: GalleryTarget, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            navigationTransition(.zoom(sourceID: target.id, in: namespace))
        } else {
            self
        }
    }
}
