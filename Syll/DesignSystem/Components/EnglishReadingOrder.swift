import SwiftUI

extension View {
    /// Lays English out left to right in every app language. Needed wherever an English word or sentence is built from
    /// separate views (letters, tiles, keys, words): in Arabic the rows mirror, and "qualify" would read "yfilauq".
    /// A single `Text` needs nothing, it finds its own direction. Interface text inside goes back to the app's direction.
    func englishReadingOrder() -> some View {
        environment(\.layoutDirection, .leftToRight)
    }
}
