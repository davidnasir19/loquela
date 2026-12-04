import SwiftUI

/// Palette et typographie Loquela — atmosphère « verre liquide » sombre,
/// accents cyan → indigo → rose comme sur liquidglassdesign.com.
enum Theme {
    static let accent = Color(red: 0.36, green: 0.78, blue: 1.00)      // cyan clair
    static let accent2 = Color(red: 0.55, green: 0.45, blue: 1.00)     // indigo
    static let accent3 = Color(red: 1.00, green: 0.42, blue: 0.75)     // rose
    static let success = Color(red: 0.30, green: 0.90, blue: 0.62)
    static let warning = Color(red: 1.00, green: 0.76, blue: 0.28)
    static let danger  = Color(red: 1.00, green: 0.42, blue: 0.42)

    static let heroGradient = LinearGradient(
        colors: [accent, accent2, accent3],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let calmGradient = LinearGradient(
        colors: [accent, accent2],
        startPoint: .top, endPoint: .bottom
    )

    /// Fond de scène : bleu nuit profond qui laisse vivre les reflets du verre.
    static let sceneBase = Color(red: 0.05, green: 0.06, blue: 0.12)
}

extension Color {
    /// Couleur du score de sévérité (0 = fluide, 100 = sévère).
    static func severity(_ score: Double) -> Color {
        switch score {
        case ..<25: return Theme.success
        case ..<50: return Theme.warning
        default:    return Theme.danger
        }
    }
}
