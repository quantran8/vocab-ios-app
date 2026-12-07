import CoreGraphics

/// The layout grid and the spacing scale: design/DESIGN_SYSTEM.md 4.3.
enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    /// Inside a component only.
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 24
    static let xl: CGFloat = 32

    /// Left and right margin of every screen and sheet, except the ones using `practiceGutter`.
    static let screenGutter: CGFloat = 24
    /// Margin of screens under a practice progress header (and their bottom bar).
    static let practiceGutter: CGFloat = 16
    /// Between the grid's columns: button pairs, two-column cards.
    static let gridGutter: CGFloat = 16
    static let minTouchTarget: CGFloat = 44
    /// Every button face (50 pt); small buttons are `buttonSmallHeight`.
    static let buttonHeight: CGFloat = 50
    static let buttonSmallHeight: CGFloat = 36
    static let fieldHeight: CGFloat = 48
    static let rowMinHeight: CGFloat = 56
    /// Round icon buttons (back, close, settings).
    static let iconButton: CGFloat = 36
    /// Rounded-square icon badges in rows and cards.
    static let iconBadge: CGFloat = 40
    static let audioButton: CGFloat = 52
    static let tileMinHeight: CGFloat = 60
    /// Match boards (Practice match, Match Madness): taller than a choice tile, easier to hit at speed.
    static let matchTileMinHeight: CGFloat = 84
    /// Sign in with Apple / Google buttons, the same height as `PrimaryButton`.
    static let socialButtonHeight: CGFloat = buttonHeight
    static let tileDepth: CGFloat = 3
    static let buttonDepth: CGFloat = 4
    static let dropHitInset: CGFloat = 12
    static let slotMinWidth: CGFloat = 132
    /// A one-line toast; its corner radius is half of this, so one line is a capsule.
    static let toastMinHeight: CGFloat = 48
    /// The filled circle leading a toast.
    static let toastIcon: CGFloat = 24
}
