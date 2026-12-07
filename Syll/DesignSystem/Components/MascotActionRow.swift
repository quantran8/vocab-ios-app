import SwiftUI

/// Syllie in the grid's first column, the action in the other three, both on the bottom edge
/// (design/DESIGN_SYSTEM.md 4.3). Takes exactly two subviews.
struct MascotActionRow: Layout {
    private static let columns: CGFloat = 4

    private func columnWidth(_ width: CGFloat) -> CGFloat {
        max((width - Spacing.gridGutter * (Self.columns - 1)) / Self.columns, 0)
    }

    private func actionProposal(_ width: CGFloat) -> ProposedViewSize {
        ProposedViewSize(width: max(width - columnWidth(width) - Spacing.gridGutter, 0), height: nil)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 0)).width
        let mascot = subviews[0].sizeThatFits(ProposedViewSize(width: columnWidth(width), height: nil))
        let action = subviews[1].sizeThatFits(actionProposal(width))
        return CGSize(width: width, height: max(mascot.height, action.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let column = columnWidth(bounds.width)
        subviews[0].place(at: CGPoint(x: bounds.minX + column / 2, y: bounds.maxY), anchor: .bottom,
                          proposal: ProposedViewSize(width: column, height: nil))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.maxY), anchor: .bottomTrailing,
                          proposal: actionProposal(bounds.width))
    }
}
