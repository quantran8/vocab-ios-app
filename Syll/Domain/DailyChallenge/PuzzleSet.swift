import CoreGraphics
import Foundation

/// A year's set of 12 pictures. The Lab's copy is bundled and every picture is a crop of one demo painting; the real ones come from the server.
struct PuzzleSet: Codable, Equatable {
    struct Crop: Codable, Equatable {
        let x: CGFloat
        let y: CGFloat
        let side: CGFloat
    }

    struct Picture: Codable, Equatable {
        /// 5, 8, 10 or 15.
        let pieces: Int
        /// The part of the demo painting this picture shows, as shares of its side.
        let crop: Crop
        /// The order pieces come to the tray: background first, the subject last.
        let order: [Int]
        let names: [String: String]

        func name(in language: AppLanguage) -> String { names[language.rawValue] ?? names["en"] ?? "" }
    }

    let id: String
    let pictures: [Picture]

    var pieceCount: Int { pictures.reduce(0) { $0 + $1.pieces } }

    static func load(bundle: Bundle = .main) throws -> PuzzleSet {
        guard let url = bundle.url(forResource: "puzzle_set", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        return try JSONDecoder().decode(PuzzleSet.self, from: Data(contentsOf: url))
    }

    func validate() -> [String] {
        var issues: [String] = []
        if pictures.count != 12 { issues.append("A set has 12 pictures") }
        for (index, picture) in pictures.enumerated() {
            if !PuzzleCut.counts.contains(picture.pieces) { issues.append("Picture \(index + 1): no cut into \(picture.pieces)") }
            if picture.order.sorted() != Array(0..<picture.pieces) { issues.append("Picture \(index + 1): order must list each piece once") }
        }
        return issues
    }
}

/// The pieces a learner has placed, and those still to place.
struct PuzzleProgress: Codable, Equatable {
    static let traySize = 3

    /// Placed pieces of each picture that has any, in the order they were placed.
    private(set) var placed: [Int: [Int]] = [:]
    /// Earned but not placed yet. They never expire.
    private(set) var waiting = 0
    /// Face-down pieces of the current picture. A placed one is replaced where it lay.
    private(set) var tray: [Int] = []

    init(set: PuzzleSet) {
        refillTray(set)
    }

    func placed(in picture: Int) -> [Int] { placed[picture] ?? [] }

    func isComplete(_ picture: Int, of set: PuzzleSet) -> Bool { placed(in: picture).count == set.pictures[picture].pieces }

    /// Pictures are finished one after another; nil once all are.
    func current(in set: PuzzleSet) -> Int? { set.pictures.indices.first { !isComplete($0, of: set) } }

    func completedCount(of set: PuzzleSet) -> Int { current(in: set) ?? set.pictures.count }

    /// Places nothing has been earned for yet.
    func remaining(in set: PuzzleSet) -> Int { set.pieceCount - placed.values.reduce(0) { $0 + $1.count } - waiting }

    mutating func earn(_ pieces: Int, in set: PuzzleSet) {
        waiting += min(pieces, remaining(in: set))
    }

    /// Nil when there is nothing to place or the piece isn't in the tray; false when it doesn't fit there.
    mutating func place(_ piece: Int, at place: Int, in set: PuzzleSet) -> Bool? {
        guard waiting > 0, let picture = current(in: set), let slot = tray.firstIndex(of: piece),
              !placed(in: picture).contains(place) else { return nil }
        guard piece == place else { return false }
        placed[picture, default: []].append(piece)
        waiting -= 1
        if isComplete(picture, of: set) {
            refillTray(set)
        } else if let next = set.pictures[picture].order.first(where: { !placed(in: picture).contains($0) && !tray.contains($0) }) {
            tray[slot] = next
        } else {
            tray.remove(at: slot)
        }
        return true
    }

    /// Lab only: everything placed but the last `open` pieces of the current picture (or of the whole set), with one to place.
    mutating func skipAhead(to open: Int = 1, wholeSet: Bool, in set: PuzzleSet) {
        guard let current = current(in: set) else { return }
        let last = wholeSet ? set.pictures.count - 1 : current
        for picture in current...last {
            let order = set.pictures[picture].order
            placed[picture] = Array(order.prefix(picture == last ? order.count - open : order.count))
        }
        waiting = 1
        refillTray(set)
    }

    private mutating func refillTray(_ set: PuzzleSet) {
        guard let picture = current(in: set) else {
            tray = []
            return
        }
        tray = Array(set.pictures[picture].order.filter { !placed(in: picture).contains($0) }.prefix(Self.traySize))
    }
}
