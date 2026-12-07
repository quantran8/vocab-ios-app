import CoreGraphics
import Foundation

/// How a square picture is cut into 5, 8, 10 or 15 jigsaw pieces. The four cuts serve every picture. Pieces are numbered
/// from 0, left to right, top to bottom. The same shapes are drawn in design/ui-design-mockup/ui-mockup.html (`pzPieces`).
struct PuzzleCut {
    struct Piece: Identifiable {
        let id: Int
        /// In picture units: the picture is `PuzzleCut.side` wide.
        let path: CGPath
        /// Around the outline, knobs included.
        let box: CGRect
        /// Of the piece's own cell, knobs left out.
        let center: CGPoint
    }

    static let side: CGFloat = 220
    static let counts = [5, 8, 10, 15]

    let pieces: [Piece]

    static func cut(into count: Int) -> PuzzleCut {
        guard let cut = all[count] else { preconditionFailure("No cut into \(count) pieces") }
        return cut
    }

    /// The empty place a dropped piece is nearest to, if it is near enough to mean one.
    func place(nearest point: CGPoint, placed: [Int]) -> Int? {
        pieces
            .filter { !placed.contains($0.id) }
            .map { (id: $0.id, distance: hypot($0.center.x - point.x, $0.center.y - point.y)) }
            .min { $0.distance < $1.distance }
            .flatMap { $0.distance < Self.side * 0.14 ? $0.id : nil }
    }

    private static let all: [Int: PuzzleCut] = [
        5: PuzzleCut(knob: 12, rows: [[0.46, 0.54], [0.36, 0.3, 0.34]], seed: 5),
        8: PuzzleCut(knob: 9.5, rows: [[0.3, 0.36, 0.34], [0.46, 0.54], [0.34, 0.3, 0.36]], seed: 8),
        10: PuzzleCut(knob: 8.5, rows: [[0.3, 0.36, 0.34], [0.27, 0.24, 0.23, 0.26], [0.36, 0.3, 0.34]], seed: 10),
        15: PuzzleCut(knob: 7, rows: [[0.27, 0.22, 0.23, 0.28], [0.36, 0.3, 0.34], [0.25, 0.27, 0.22, 0.26], [0.22, 0.28, 0.26, 0.24]], seed: 15),
    ]

    private init(knob: CGFloat, rows: [[CGFloat]], seed: Int) {
        let height = Self.side / CGFloat(rows.count)
        // Column borders of each row, from 0 to the picture's width.
        let borders = rows.map { widths -> [CGFloat] in
            var x: CGFloat = 0
            let inner = widths.dropLast().map { width -> CGFloat in
                x += width * Self.side
                return x
            }
            return [0] + inner + [Self.side]
        }
        var seed = seed
        // Horizontal edges, cut wherever a column above or below ends, so both neighbours share each one.
        let across = (0...rows.count).map { row -> [(from: CGFloat, to: CGFloat, edge: Edge)] in
            let isOuter = row == 0 || row == rows.count
            let cuts = isOuter ? borders[row == 0 ? 0 : row - 1] : Array(Set(borders[row - 1] + borders[row])).sorted()
            let y = CGFloat(row) * height
            return zip(cuts, cuts.dropFirst()).map { from, to in
                seed += 1
                return (from, to, Edge(from: CGPoint(x: from, y: y), to: CGPoint(x: to, y: y), knob: isOuter ? 0 : knob, seed: seed))
            }
        }
        let down = borders.enumerated().map { row, xs in
            xs.enumerated().map { column, x -> Edge in
                seed += 1
                let isOuter = column == 0 || column == xs.count - 1
                return Edge(
                    from: CGPoint(x: x, y: CGFloat(row) * height), to: CGPoint(x: x, y: CGFloat(row + 1) * height),
                    knob: isOuter ? 0 : knob, seed: seed
                )
            }
        }
        var pieces: [Piece] = []
        for (row, xs) in borders.enumerated() {
            for column in 0..<(xs.count - 1) {
                let left = xs[column], right = xs[column + 1]
                func edges(_ border: Int) -> [Edge] {
                    across[border].filter { $0.from >= left - 0.01 && $0.to <= right + 0.01 }.map(\.edge)
                }
                let outline = edges(row) + [down[row][column + 1]] + edges(row + 1).reversed().map(\.reversed) + [down[row][column].reversed]
                let path = CGMutablePath()
                path.move(to: outline[0].start)
                for curve in outline.flatMap(\.curves) { path.addCurve(to: curve.end, control1: curve.control1, control2: curve.control2) }
                path.closeSubpath()
                pieces.append(Piece(
                    id: pieces.count, path: path, box: path.boundingBoxOfPath,
                    center: CGPoint(x: (left + right) / 2, y: (CGFloat(row) + 0.5) * height)
                ))
            }
        }
        self.pieces = pieces
    }
}

/// One side of a piece: straight, or with a knob that points to either side.
private struct Edge {
    struct Curve {
        let control1: CGPoint
        let control2: CGPoint
        let end: CGPoint

        static func line(_ from: CGPoint, _ to: CGPoint) -> Curve { Curve(control1: from, control2: to, end: to) }
    }

    let start: CGPoint
    let curves: [Curve]

    private init(start: CGPoint, curves: [Curve]) {
        self.start = start
        self.curves = curves
    }

    init(from: CGPoint, to: CGPoint, knob: CGFloat, seed: Int) {
        start = from
        let length = hypot(to.x - from.x, to.y - from.y)
        // Too short for a knob.
        guard knob > 0, length >= knob * 3.6 else {
            curves = [.line(from, to)]
            return
        }
        let unit = CGVector(dx: (to.x - from.x) / length, dy: (to.y - from.y) / length)
        // Fixed noise: the cut is the same on every device and every launch.
        func noise(_ k: Double) -> CGFloat {
            let value = sin(Double(seed) * 12.9898 + k * 78.233) * 43758.5453
            return CGFloat(value - value.rounded(.down))
        }
        let side: CGFloat = noise(1) < 0.5 ? -1 : 1
        let middle = length * (0.42 + noise(2) * 0.16)
        /// `along` from the knob's middle and `out` from the edge, both in knob sizes.
        func point(_ along: CGFloat, _ out: CGFloat) -> CGPoint {
            let u = middle + along * knob, v = out * knob * side
            return CGPoint(x: from.x + unit.dx * u - unit.dy * v, y: from.y + unit.dy * u + unit.dx * v)
        }
        curves = [
            .line(from, point(-0.62, 0)),
            Curve(control1: point(-0.3, 0), control2: point(-0.34, 0.3), end: point(-0.55, 0.62)),
            Curve(control1: point(-0.98, 1.12), control2: point(-0.6, 1.72), end: point(0, 1.72)),
            Curve(control1: point(0.6, 1.72), control2: point(0.98, 1.12), end: point(0.55, 0.62)),
            Curve(control1: point(0.34, 0.3), control2: point(0.3, 0), end: point(0.62, 0)),
            .line(point(0.62, 0), to),
        ]
    }

    /// The same line, walked the other way by the neighbour.
    var reversed: Edge {
        let starts = [start] + curves.dropLast().map(\.end)
        return Edge(
            start: curves[curves.count - 1].end,
            curves: zip(curves, starts).map { Curve(control1: $0.control2, control2: $0.control1, end: $1) }.reversed()
        )
    }
}
