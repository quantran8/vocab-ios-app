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

/// "By continuing, you agree to our Terms of Use and Privacy Policy.", with both names as links.
struct LegalConsentNote: View {
    var body: some View {
        Text(note)
            .font(Typography.micro)
            .foregroundStyle(Color.mutedInk)
            .tint(Color.link)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }

    private var note: AttributedString {
        let terms = String(localized: "Terms of Use", bundle: .appLanguage)
        let privacy = String(localized: "Privacy Policy", bundle: .appLanguage)
        var note = AttributedString(
            String(localized: "By continuing, you agree to our \(terms) and \(privacy).", bundle: .appLanguage)
        )
        for (name, url) in [(terms, LegalLinks.terms), (privacy, LegalLinks.privacy)] {
            guard let range = note.range(of: name) else { continue }
            note[range].link = url
            note[range].foregroundColor = Color.link
            note[range].font = Typography.micro.weight(.semibold)
        }
        return note
    }
}

#Preview {
    LegalConsentNote()
        .padding(Spacing.screenGutter)
}
