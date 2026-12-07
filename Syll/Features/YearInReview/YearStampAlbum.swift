import SwiftUI

// The stamp album (design/ui-design-mockup/ui-mockup.html 11.A1–11.A3, docs/year-in-review.md §6): every year's set, kept after the season.

/// A year the album opens (11.A3).
struct YearAlbumSelection: Identifiable, Hashable {
    let year: Int
    var id: Int { year }
}

/// The Profile block (11.A1): the big stamp of the newest years, at most three, then "+N", on an album strip.
struct YearAlbumShelf: View {
    let onSeeAll: () -> Void
    let onOpen: (Int) -> Void
    @Environment(YearReviewStore.self) private var store
    @Environment(\.locale) private var locale

    private static let shown = 3
    private static let tilts: [Double] = [-3, 2, -1]
    /// The strip's stamps keep one height; a square 2028 stamp is as tall as a 2027 one.
    private static let stampHeight: CGFloat = 80

    var body: some View {
        let entries = Array(store.years.prefix(Self.shown))
        let extra = store.years.count - entries.count
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(text: Text("Stamp album") + Text(verbatim: "  ")
                + Text("\(store.years.count) sets").font(Typography.secondary.weight(.semibold)).foregroundColor(.mutedInk)) {
                TextLink(title: "See all", action: onSeeAll)
                    .padding(.vertical, -Spacing.s)
            }
            HStack(alignment: .bottom, spacing: Spacing.m) {
                ForEach(Array(entries.enumerated()), id: \.element.year) { index, entry in
                    Button { onOpen(entry.year) } label: {
                        VStack(spacing: Spacing.xs) {
                            YearAlbumStamp(entry: entry, height: Self.stampHeight)
                                .rotationEffect(.degrees(Self.tilts[index % Self.tilts.count]))
                            Text(verbatim: String(entry.year))
                                .font(Typography.micro.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(Color.ink)
                        }
                    }
                    .buttonStyle(PressScaleButtonStyle())
                    .accessibilityLabel(Text("Your \(String(entry.year)) stamp set"))
                }
                if extra > 0 {
                    VStack(spacing: Spacing.xs) {
                        Text(verbatim: "+\(extra.formatted(.number.locale(locale)))")
                            .font(Typography.secondary.weight(.bold))
                            .foregroundStyle(Color.bodyInk)
                            .frame(width: 60, height: Self.stampHeight - 6)
                            .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: Radii.badge, style: .continuous))
                        Text(verbatim: " ").font(Typography.micro.weight(.bold))
                    }
                    .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.m)
            .padding(.top, Spacing.m)
            .padding(.bottom, Spacing.s)
            .background(YearAlbumStrip())
            .clipShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
        }
        .task(id: entries.map(\.year)) { await store.loadMissing(entries.map(\.year)) }
    }
}

/// The ivory album paper behind the shelf: ruled like the 2027 album page.
private struct YearAlbumStrip: View {
    var body: some View {
        Color.galleryWall.overlay {
            Canvas { context, size in
                for y in stride(from: CGFloat(23), to: size.height, by: 24) {
                    context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.galleryShadow.opacity(0.05)))
                }
            }
        }
    }
}

/// One year's big stamp at album size, in that year's own issue. While its pages load it is a skeleton; a year that
/// couldn't load still shows its stamp from the album's figures.
private struct YearAlbumStamp: View {
    let entry: YearReviewResponse.YearEntry
    let height: CGFloat
    @Environment(YearReviewStore.self) private var store

    var body: some View {
        let edition = YearEdition(key: entry.edition)
        let width = height * edition.bigStampAspect
        if let review = store.reviews[entry.year] ?? fallback {
            YearBigStamp(review: review, width: width)
        } else {
            SkeletonBlock(width: width, height: height, radius: Radii.badge)
                .skeletonSweep()
                .skeletonAccessibility()
        }
    }

    private var fallback: YearReview? {
        if case .failed = store.yearLoads[entry.year] { return YearReview(stampOf: entry) }
        return nil
    }
}

/// The album page (11.A2): one row per year, newest first, each that year's album page in miniature.
struct YearAlbumView: View {
    @Environment(YearReviewStore.self) private var store
    @Environment(\.locale) private var locale
    @State private var opened: YearAlbumSelection?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenTitle("Stamp album")
                Text("One stamp set a year, since the year you started learning.")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .padding(.top, Spacing.xs)
                LazyVStack(spacing: Spacing.m) {
                    ForEach(store.years) { entry in
                        row(entry)
                    }
                }
                .padding(.top, Spacing.l)
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.vertical, Spacing.l)
        }
        .background(Color.canvas)
        .fullScreenCover(item: $opened) { selection in
            YearAlbumYearView(year: selection.year) { opened = nil }
        }
    }

    private func row(_ entry: YearReviewResponse.YearEntry) -> some View {
        Button { opened = YearAlbumSelection(year: entry.year) } label: {
            HStack(spacing: Spacing.m) {
                YearAlbumThumbnail(entry: entry)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    HStack(spacing: Spacing.xs) {
                        Text(verbatim: String(entry.year))
                            .font(.system(size: 22, weight: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(Color.ink)
                        if entry.year == store.season {
                            StatusPill("New", tone: .accent)
                        }
                    }
                    Text(verbatim: YearDay.period(YearPeriod(year: entry.year)))
                        .font(Typography.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.mutedInk)
                    Text("\(entry.newWords) new words")
                    Text("\(entry.activeDays) study days")
                }
                .font(Typography.secondary)
                .foregroundStyle(Color.bodyInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.ink400)
                    .flipsForRightToLeftLayoutDirection(true)
                    .accessibilityHidden(true)
            }
            .padding(Spacing.m)
            .cardSurface()
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .task { await store.loadMissing([entry.year]) }
    }
}

/// The year's album page, the share image itself, at 0.38.
private struct YearAlbumThumbnail: View {
    let entry: YearReviewResponse.YearEntry
    @Environment(YearReviewStore.self) private var store

    private static let scale: CGFloat = 0.38

    var body: some View {
        let size = YearStampSetFormat.story.size
        Group {
            if let review = store.reviews[entry.year] ?? fallback {
                YearStampSetCard(review: review, format: .story)
                    .scaleEffect(Self.scale, anchor: .topLeading)
                    .frame(width: size.width * Self.scale, height: size.height * Self.scale, alignment: .topLeading)
            } else {
                SkeletonBlock(width: size.width * Self.scale, height: size.height * Self.scale, radius: Radii.badge)
                    .skeletonSweep()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Radii.badge, style: .continuous))
        .shadow(color: .galleryShadow.opacity(0.25), radius: 0, y: 2)
        .accessibilityHidden(true)
    }

    private var fallback: YearReview? {
        if case .failed = store.yearLoads[entry.year] { return YearReview(stampOf: entry) }
        return nil
    }
}

/// One year of the album (11.A3): the set at full size, the year's flow again (in its own issue), share or save.
struct YearAlbumYearView: View {
    let year: Int
    let onClose: () -> Void
    @Environment(YearReviewStore.self) private var store
    @State private var image: UIImage?
    @State private var isSaved = false
    @State private var couldNotSave = false
    @State private var isReplaying = false
    @State private var isLoading = false

    private var review: YearReview? { store.reviews[year] }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                CloseRunButton(label: "Close") { onClose() }
            }
            .padding(.horizontal, Spacing.xs)
            if let review {
                content(review)
            } else if isLoading {
                Spacer()
                SkeletonBlock(width: YearStampSetFormat.story.size.width, height: YearStampSetFormat.story.size.height, radius: Radii.tile)
                    .skeletonSweep()
                    .skeletonAccessibility()
                Spacer()
            } else {
                StatusScreen(title: "Couldn’t load your year", art: .crashedPlane) {
                    PrimaryButton(title: "Try again") { Task { await load() } }
                }
            }
        }
        .background(Color.canvas)
        .task { await load() }
        .fullScreenCover(isPresented: $isReplaying) {
            if let review {
                YearReviewView(review: review) { isReplaying = false }
            }
        }
    }

    private func content(_ review: YearReview) -> some View {
        VStack(spacing: 0) {
            Text("Your \(String(review.year)) stamp set")
                .font(Typography.sheetTitle)
                .tracking(Typography.sheetTracking)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            YearStampSetCard(review: review, format: .story)
                .shadow(color: .galleryShadow.opacity(0.45), radius: 15, y: 12)
                .padding(.top, Spacing.m)
            Spacer(minLength: Spacing.m)
            if couldNotSave {
                Text("The image couldn’t be saved. Check photo access for Syll in the Settings app.")
                    .font(Typography.secondary)
                    .foregroundStyle(Color.errorInk)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, Spacing.s)
            }
            VStack(spacing: Spacing.s) {
                PrimaryButton(title: "Look back at \(String(review.year))", systemImage: "arrow.counterclockwise") {
                    isReplaying = true
                }
                HStack(spacing: Spacing.gridGutter) {
                    if let image {
                        ShareLink(item: Image(uiImage: image),
                                  preview: SharePreview(Text("Your \(String(review.year)) stamp set"), image: Image(uiImage: image))) {
                            ActionButtonLabel(title: "Share", systemImage: "square.and.arrow.up", iconLeading: true)
                        }
                        .buttonStyle(ActionButtonStyle(kind: .outline))
                    }
                    SecondaryButton(title: isSaved ? "Image saved" : "Save image",
                                    systemImage: isSaved ? "checkmark" : "square.and.arrow.down", kind: .outline) {
                        Task { await save() }
                    }
                    .disabled(isSaved || image == nil)
                }
            }
        }
        .padding(.horizontal, Spacing.screenGutter)
        .padding(.bottom, Spacing.m)
        .onAppear { image = YearStampSetCard.render(review: review, format: .story) }
    }

    private func load() async {
        guard review == nil else { return }
        isLoading = true
        await store.load(year: year)
        isLoading = false
    }

    private func save() async {
        guard let image else { return }
        do {
            try await YearStampSetCard.save(image)
            isSaved = true
            couldNotSave = false
        } catch {
            couldNotSave = true
        }
    }
}
