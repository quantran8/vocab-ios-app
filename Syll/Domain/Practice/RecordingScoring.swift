import Foundation

/// Who scores a recording task. See memory recording-scoring-modes.
enum RecordingScoring: Equatable {
    /// Upload the audio to `recording-assess`; the receipt is committed.
    case backend
    /// Transcribe on the device and compare with the task's `acceptedResponses`; each take commits as `transcribed`.
    /// Falls back to the backend when the task has no reference text or recognition can't run.
    case onDevice
    /// The free tier (backend FRONTEND_FLOW §16): like `onDevice`, but never uploads, since the backend answers
    /// `403 PREMIUM_REQUIRED`. Without recognition the take can't be checked and the task commits as `unavailable`.
    case onDeviceOnly
    /// Premium whose scoring minutes are used up (`429 SPEECH_QUOTA_EXCEEDED`): scored like `onDeviceOnly`,
    /// without the Premium hint. Nil when the server didn't say when the minutes come back.
    case quotaUsedUp(resetsAt: Date?)

    /// Never uploads: a take is checked on the device or not at all.
    var neverUploads: Bool {
        switch self {
        case .onDeviceOnly, .quotaUsedUp: true
        case .backend, .onDevice: false
        }
    }
}

/// Instant feedback only: the backend re-checks the committed transcript the same way.
/// A transcript can't measure pronunciation, so a take is only right or wrong and carries no score.
enum TranscriptMatcher {
    static func assess(_ candidates: [String], target: String) -> RecordingAssessment {
        let expected = normalize(target)
        // Only the recognizer's top pick counts: lower alternatives would let a wrong reading through.
        guard !expected.isEmpty, let heard = candidates.map(normalize).first(where: { !$0.isEmpty }) else {
            return RecordingAssessment(assessmentReceiptId: "on-device", validity: "invalid", passed: nil, accuracyScore: nil)
        }
        return RecordingAssessment(
            assessmentReceiptId: "on-device",
            validity: "valid",
            passed: heard == expected,
            accuracyScore: nil,
            heard: heard
        )
    }

    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
            .replacingOccurrences(of: "’", with: "'")
        let kept = folded.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) || $0 == "'" ? Character($0) : " " }
        return String(kept).split(separator: " ").joined(separator: " ")
    }
}
