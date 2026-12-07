import SwiftUI

/// A year's issue (docs/year-in-review.md §6): the frame and the data colours stay, the issue changes the cover, the stamps,
/// the way charts are printed and the album paper. Its accent is only used where colour carries no data meaning.
enum YearEdition: Equatable {
    case y2027
    case y2028

    enum Cover { case driftingWords, wordRings }
    enum Weave { case rows, rings }
    enum MonthChart { case columns, dots }
    enum Paper { case ruled, dotted }

    var accent: Color {
        switch self {
        case .y2027: .blue500
        case .y2028: .green600
        }
    }

    /// The big stamp's panel and the weave printed on it.
    var stampPanel: Color {
        switch self {
        case .y2027: .blue600
        case .y2028: .green700
        }
    }

    var stampWeave: Color {
        switch self {
        case .y2027: .blue300
        case .y2028: .green200
        }
    }

    var postmarkInk: Color {
        switch self {
        case .y2027: .ink800
        case .y2028: .green900
        }
    }

    var cover: Cover {
        switch self {
        case .y2027: .driftingWords
        case .y2028: .wordRings
        }
    }

    var weave: Weave {
        switch self {
        case .y2027: .rows
        case .y2028: .rings
        }
    }

    var monthChart: MonthChart {
        switch self {
        case .y2027: .columns
        case .y2028: .dots
        }
    }

    var paper: Paper {
        switch self {
        case .y2027: .ruled
        case .y2028: .dotted
        }
    }

    var paperColor: Color {
        switch self {
        case .y2027: .galleryWall
        case .y2028: .ink50
        }
    }

    /// Home card art, rendered by `tools/year_review_backgrounds.py` at the card's 342 × 320 design size.
    var homeBackground: String {
        switch self {
        case .y2027: "YearReview/home-2027"
        case .y2028: "YearReview/home-2028"
        }
    }

    /// The eyebrow and the year over the Home art: white on a dark top band, Ink 950 if a year's art is light there
    /// (the brief in docs/year-in-review.md §6 asks for a dark, quiet top band).
    var homeInk: Color {
        switch self {
        case .y2027, .y2028: .white
        }
    }

    /// Width ÷ height of the big stamp.
    var bigStampAspect: CGFloat {
        switch self {
        case .y2027: 196.0 / 230.0
        case .y2028: 1
        }
    }

    /// The big stamp leans one way, the postmark the other.
    var stampTilt: Angle {
        switch self {
        case .y2027: .degrees(-2)
        case .y2028: .degrees(2)
        }
    }
}
