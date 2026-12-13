import SwiftUI

/// Home's card in season (design/ui-design-mockup/ui-mockup.html 11.0): the one card on Home that leaves the app's card style, after Wrapped.
/// The issue's art is an image (big shapes cropped by the edge, paper grain); the year, the numbers, the stickers and the
/// button are drawn here on the art's 342 × 320 grid, scaled to the card's width. The card keeps that ratio on every phone,
/// so the year always runs across the circle and the stickers sit on the seam.
struct YearReviewHomeCard: View {
    let entry: YearReviewResponse.YearEntry
    /// The season's year when loaded: its comeback word becomes a sticker. Without it the sticker is simply not there.
    let review: YearReview?
    let action: () -> Void
    @Environment(\.locale) private var locale

    private static let design = CGSize(width: 342, height: 320)

    var body: some View {
        let edition = YearEdition(key: entry.edition)
        Button(action: action) {
            GeometryReader { geometry in
                let k = geometry.size.width / Self.design.width
                ZStack(alignment: .topLeading) {
                    Image(edition.homeBackground)
                        .resizable()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                    art(k: k, edition: edition)
                }
            }
            .aspectRatio(Self.design.width / Self.design.height, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Your year of learning") + Text(verbatim: ", \(entry.year)"))
        .accessibilityValue(Text("\(entry.newWords) new words") + Text(verbatim: ", ") + Text("\(entry.activeDays) study days"))
        .accessibilityHint(Text("Look back at your year"))
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private func art(k: CGFloat, edition: YearEdition) -> some View {
        (Text(verbatim: "Syll · ") + Text("Your year of learning"))
            .font(.system(size: 11 * k, weight: .heavy))
            .tracking(1.6 * k)
            .textCase(.uppercase)
            .foregroundStyle(edition.homeInk)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .offset(x: 16 * k, y: 16 * k)
        Text(verbatim: String(entry.year))
            .font(.system(size: 128 * k, weight: .black))
            .tracking(-8 * k)
            .foregroundStyle(edition.homeInk)
            .shadow(color: .ink950.opacity(0.15), radius: 0, y: 2 * k)
            .fixedSize()
            .offset(x: 8 * k, y: 20 * k)
        YearWeekStamp(width: 46 * k)
            .rotationEffect(.degrees(14))
            .shadow(color: .black.opacity(0.3), radius: 3 * k, y: 3 * k)
            .offset(x: (Self.design.width - 18 - 46) * k, y: 132 * k)
        sticker(String(localized: "**\(entry.newWords)** new words", bundle: .appLanguage), size: 17 * k, fill: .white, ink: .ink950, k: k)
            .rotationEffect(.degrees(-6))
            .offset(x: 16 * k, y: 168 * k)
        sticker(String(localized: "**\(entry.activeDays)** study days", bundle: .appLanguage), size: 15 * k, fill: .ink950, ink: .white, k: k)
            .rotationEffect(.degrees(4))
            .offset(x: 158 * k, y: 176 * k)
        if let comeback = review?.comeback {
            HStack(spacing: 4 * k) {
                Image(systemName: "arrow.counterclockwise")
                Text(verbatim: comeback.lemma)
            }
            .font(.system(size: 13 * k, weight: .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 12 * k)
            .frame(height: 32 * k)
            .background(Color.coral400, in: Capsule())
            .background(Color.ink950.opacity(0.3), in: Capsule().offset(y: 3 * k))
            .rotationEffect(.degrees(3))
            .offset(x: 40 * k, y: 224 * k)
        }
        HStack(spacing: 8 * k) {
            Text("Look back at your year")
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Image(systemName: "chevron.right")
                .font(.system(size: 13 * k, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 32 * k, height: 32 * k)
                .background(Color.ink950, in: Circle())
        }
        .font(.system(size: 15 * k, weight: .heavy))
        .foregroundStyle(Color.ink950)
        .padding(.leading, 16 * k)
        .padding(.trailing, 6 * k)
        .frame(height: 44 * k)
        .background(Color.white, in: Capsule())
        .frame(width: Self.design.width * k - 16 * k, height: Self.design.height * k - 16 * k, alignment: .bottomTrailing)
    }

    /// A cut-out sticker stuck on at an angle: the number bold, its label after it. The Markdown is parsed here because
    /// `Text` shows the asterisks of a string with plural forms.
    private func sticker(_ markdown: String, size: CGFloat, fill: Color, ink: Color, k: CGFloat) -> some View {
        Text((try? AttributedString(markdown: markdown)) ?? AttributedString(markdown.replacingOccurrences(of: "**", with: "")))
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 12 * k)
            .frame(height: 42 * k)
            .background(fill, in: RoundedRectangle(cornerRadius: 10 * k, style: .continuous))
            .background(Color.ink950.opacity(0.3), in: RoundedRectangle(cornerRadius: 10 * k, style: .continuous).offset(y: 4 * k))
            .frame(maxWidth: 170 * k, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The learner's own year from the server: Home's card (the season) and Settings' entry. While it loads Syllie flies; a
/// failure says so and offers to try again.
struct YearReviewLiveView: View {
    /// Nil: the season's year, or the newest year with a set out of season.
    let year: Int?
    let onClose: () -> Void
    @Environment(YearReviewStore.self) private var store
    @State private var review: YearReview?
    @State private var outcome: Outcome = .loading

    private enum Outcome { case loading, empty, failed }

    /// Already loaded (Home's season year, or a year opened before): shown from the first frame, so the cover's slide-up
    /// isn't a loading Syllie swapped for the cover halfway.
    private var cached: YearReview? {
        year.map { store.reviews[$0] } ?? store.seasonReview
    }

    var body: some View {
        Group {
            if let review = review ?? cached {
                YearReviewView(review: review, onClose: onClose)
            } else {
                switch outcome {
                case .loading:
                    SyllieLoadingView()
                        .frame(width: 220, height: 220)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .empty:
                    StatusScreen(title: "No year to look back on yet", art: .stampBook) {
                        SecondaryButton(title: "Close") { onClose() }
                    }
                case .failed:
                    StatusScreen(title: "Couldn’t load your year", art: .crashedPlane) {
                        PrimaryButton(title: "Try again") { Task { await load() } }
                        SecondaryButton(title: "Close") { onClose() }
                    }
                }
            }
        }
        .background(Color.canvas)
        .task { await load() }
    }

    private func load() async {
        if let cached {
            review = cached
            return
        }
        outcome = .loading
        if let year {
            review = await store.load(year: year)
        } else {
            await store.refreshSeason()
            if let seasonReview = store.seasonReview {
                review = seasonReview
            } else if let newest = store.years.first {
                review = await store.load(year: newest.year)
            }
        }
        guard review == nil else { return }
        let state = year.map { store.yearLoads[$0] ?? .idle } ?? store.seasonLoad
        if case .failed = state {
            outcome = .failed
        } else {
            outcome = .empty
        }
    }
}
