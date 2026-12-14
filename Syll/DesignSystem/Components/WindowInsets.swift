import UIKit

/// The window's own safe area: the status bar and the home indicator only. Unlike SwiftUI's safe area it doesn't move
/// during a screen transition or while a `NavigationStack` settles its bar, so a screen drawn to the edges can't jump.
@MainActor
enum WindowInsets {
    static var current: UIEdgeInsets {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.safeAreaInsets ?? .zero
    }
}
