import SwiftUI

/// Syll's Terms of Use and Privacy Policy on syll.me. The privacy address is read from Info.plist (`PrivacyPolicyURL`).
enum LegalLinks {
    static let terms = URL(string: "https://syll.me/terms.html")!
    static let privacy: URL = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "PrivacyPolicyURL") as? String,
              let url = URL(string: value), url.scheme != nil else {
            fatalError("Info.plist is missing PrivacyPolicyURL")
        }
        return url
    }()
}

/// "By continuing, you agree to the Terms and Privacy Policy", with both names as links. Short names and no blue, so it
/// stays quieter than the links that lead somewhere in the app.
struct LegalConsentNote: View {
    var body: some View {
        Text(note)
            .font(Typography.caption)
            .foregroundStyle(Color.mutedInk)
            .tint(Color.ink700)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }

    private var note: AttributedString {
        let terms = String(localized: "consent.terms", defaultValue: "Terms", bundle: .appLanguage)
        let privacy = String(localized: "consent.privacy", defaultValue: "Privacy Policy", bundle: .appLanguage)
        var note = AttributedString(
            String(localized: "By continuing, you agree to the \(terms) and \(privacy)", bundle: .appLanguage)
        )
        for (name, url) in [(terms, LegalLinks.terms), (privacy, LegalLinks.privacy)] {
            guard let range = note.range(of: name) else { continue }
            note[range].link = url
            note[range].foregroundColor = Color.ink700
            note[range].font = Typography.caption.weight(.semibold)
        }
        return note
    }
}

#Preview {
    LegalConsentNote()
        .padding(Spacing.screenGutter)
}
