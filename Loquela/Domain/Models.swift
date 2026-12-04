import Foundation
import SwiftUI

// MARK: - Diagnostic

struct DiagnosticResult: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var date: Date = Date()

    /// Score global de sévérité 0 (fluide) → 100 (sévère).
    var severityScore: Double
    /// Disfluencies détectées par minute de parole.
    var disfluencyRate: Double
    /// Débit de parole en syllabes/minute (approx. via énergie).
    var speechRate: Double
    /// Nombre de blocages/silences anormaux détectés.
    var blockCount: Int
    /// Régularité de la phonation tenue (0-1).
    var phonationStability: Double
    /// Phonèmes les plus difficiles détectés pendant le scan.
    var hardestPhonemes: [String]
    /// Niveau micro moyen pendant le scan (dBFS), utile pour valider la qualité d'écoute.
    var averageMicLevel: Double

    var interpretation: String {
        switch severityScore {
        case ..<25: return "Fluente — entretien léger recommandé"
        case ..<50: return "Bégaiement léger à modéré — plan ciblé"
        case ..<75: return "Bégaiement modéré — plan intensif conseillé"
        default:    return "Bégaiement sévère — accompagnement rapproché"
        }
    }
}

// MARK: - Séances

struct SessionRecord: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var date: Date = Date()
    var exerciseID: String
    var exerciseName: String
    /// Précision moyenne sur les répétitions (0-1).
    var accuracy: Double
    var repetitions: Int
    var durationSeconds: Double
}

struct Exercise: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    let words: [String]
    /// Technique de fluence associée (easy onset, contact léger…).
    let technique: String

    static let all: [Exercise] = [
        Exercise(id: "easy-onset", name: "Départ en douceur",
                 subtitle: "Commencer chaque mot dans un souffle, sans à-coup",
                 systemImage: "leaf.fill", tint: Theme.success,
                 words: ["aujourd'hui", "éléphant", "olive", "août", "hélicoptère"],
                 technique: "Easy onset : étire la première voyelle 2 s avant de finir le mot."),
        Exercise(id: "light-contact", name: "Contact léger",
                 subtitle: "Poser les lèvres et la langue sans forcer",
                 systemImage: "hand.raised.fill", tint: Theme.warning,
                 words: ["papillon", "tentative", "kangourou", "gâteau", "bouton"],
                 technique: "Articule le son initial avec 30 % de la pression habituelle."),
        Exercise(id: "syllable-rhythm", name: "Rythme syllabique",
                 subtitle: "Un tempo régulier pour éviter les blocages",
                 systemImage: "metronome.fill", tint: Theme.accent,
                 words: ["ta-ta-ta", "pa-pa-pa", "ka-ka-ka", "la-la-la", "cha-cha-cha"],
                 technique: "Suis le métronome visuel : une syllabe par pulsation."),
        Exercise(id: "r-sounds", name: "Le son R",
                 subtitle: "Position de langue ciblée pour /ʁ/",
                 systemImage: "waveform.path.ecg", tint: Theme.accent3,
                 words: ["rouge", "pyramide", "voir", "très", "orange"],
                 technique: "Pointe de langue basse, gorge légèrement serrée — regarde le simulateur."),
        Exercise(id: "s-sounds", name: "Le son S",
                 subtitle: "Sifflet précis pour /s/",
                 systemImage: "wind", tint: Theme.accent2,
                 words: ["soleil", "maison", "danse", "six", "poisson"],
                 technique: "Sillon central : laisse l'air passer par un fin canal au milieu de la langue."),
        Exercise(id: "phrases", name: "Phrases du quotidien",
                 subtitle: "Transférer les techniques à la vraie vie",
                 systemImage: "bubble.left.and.bubble.right.fill", tint: Theme.accent,
                 words: ["Je voudrais un café, s'il vous plaît.",
                         "On se retrouve à sept heures devant la gare.",
                         "Il faudrait que je raconte cette histoire à ma sœur."],
                 technique: "Applique le départ en douceur sur le premier mot de chaque phrase."),
    ]
}

// MARK: - Phonèmes (simulateur de langue)

struct PhonemeTarget: Identifiable, Hashable {
    let id: String
    let symbol: String
    let example: String
    let tip: String
    /// Pointes de langue : apex, dorsum, racine — positions normalisées 0-1
    /// dans la coupe sagittale (x vers l'avant, y vers le haut).
    let apex: CGPoint
    let dorsum: CGPoint
    let root: CGPoint
    /// Hauteur du voile du palais (0 bas = nasal, 1 haut = oral).
    let velum: Double
    let tint: Color

    static let rest = PhonemeTarget(
        id: "rest", symbol: "Repos", example: "Respire",
        tip: "Langue détendue, pointe derrière les dents du bas.",
        apex: CGPoint(x: 0.28, y: 0.42), dorsum: CGPoint(x: 0.45, y: 0.40),
        root: CGPoint(x: 0.68, y: 0.46), velum: 0.8, tint: Theme.accent)

    static let all: [PhonemeTarget] = [
        rest,
        PhonemeTarget(id: "r", symbol: "R", example: "Rouge",
                      tip: "Pointe de langue basse et reculée ; la vibration vient de la gorge, pas de la pointe.",
                      apex: CGPoint(x: 0.34, y: 0.46), dorsum: CGPoint(x: 0.55, y: 0.58),
                      root: CGPoint(x: 0.72, y: 0.56), velum: 1.0, tint: Theme.accent3),
        PhonemeTarget(id: "s", symbol: "S", example: "Six",
                      tip: "Sillon central fin : l'air doit siffler au milieu, la pointe vers les alvéoles.",
                      apex: CGPoint(x: 0.52, y: 0.66), dorsum: CGPoint(x: 0.44, y: 0.50),
                      root: CGPoint(x: 0.66, y: 0.48), velum: 1.0, tint: Theme.accent2),
        PhonemeTarget(id: "l", symbol: "L", example: "Lune",
                      tip: "Pointe de langue touche les alvéoles, les côtés laissent passer l'air.",
                      apex: CGPoint(x: 0.55, y: 0.72), dorsum: CGPoint(x: 0.42, y: 0.44),
                      root: CGPoint(x: 0.65, y: 0.47), velum: 1.0, tint: Theme.success),
        PhonemeTarget(id: "t", symbol: "T", example: "Taxi",
                      tip: "Coup sec de la pointe sur les alvéoles, puis relâchement immédiat.",
                      apex: CGPoint(x: 0.56, y: 0.74), dorsum: CGPoint(x: 0.40, y: 0.42),
                      root: CGPoint(x: 0.64, y: 0.47), velum: 1.0, tint: Theme.warning),
        PhonemeTarget(id: "k", symbol: "K", example: "Cake",
                      tip: "Le dos de langue plaque le palais profond, puis explose vers le bas.",
                      apex: CGPoint(x: 0.30, y: 0.44), dorsum: CGPoint(x: 0.58, y: 0.72),
                      root: CGPoint(x: 0.70, y: 0.60), velum: 1.0, tint: Theme.accent),
        PhonemeTarget(id: "ch", symbol: "CH", example: "Chat",
                      tip: "Large contact du dos de langue sur le palais, l'air frise sur les bords.",
                      apex: CGPoint(x: 0.38, y: 0.56), dorsum: CGPoint(x: 0.52, y: 0.68),
                      root: CGPoint(x: 0.68, y: 0.52), velum: 1.0, tint: Theme.accent2),
    ]
}

// MARK: - Profil

struct UserProfile: Codable, Equatable {
    var name: String = ""
    var hasCompletedOnboarding: Bool = false
    var dailyGoalMinutes: Int = 10
    var micSensitivity: Double = 0.6
    var tongueScanEnabled: Bool = true
    var remindersEnabled: Bool = true
}

// MARK: - Streak

extension Calendar {
    func dayKey(_ date: Date) -> String {
        let c = components([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
