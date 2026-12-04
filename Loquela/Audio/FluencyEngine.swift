import Foundation
import Combine

/// Événement de disfluence détecté en direct pendant une prise de parole.
enum FluencyEvent: Equatable {
    case block(duration: Double)      // silence anormalement long dans un mot
    case repetition                   // suite de bursts courts rapprochés
    case prolongation                 // son tenu trop longtemps
    case goodFluentRun(duration: Double)
}

/// Sortie consolidée d'une prise de parole analysée.
struct FluencyAnalysis {
    var disfluencyRate: Double        // événements / minute de parole
    var speechRate: Double            // "syllabes" (bursts sonores) / minute
    var blockCount: Int
    var phonationStability: Double    // régularité 0-1
    var severityScore: Double         // 0-100
}

/// Moteur d'analyse de fluence temps réel.
///
/// v1 : analyse par enveloppe d'énergie (onset/offset, bursts, silences) —
/// 100 % on-device, aucune dépendance réseau. L'architecture (protocol + flux)
/// permet de brancher plus tard SFSpeechRecognizer (mots réels) et un modèle
/// CreateML entraîné sur les disfluencies sans toucher aux vues.
final class FluencyEngine {
    // Seuils réglables
    var voiceThreshold: Double = 0.18
    var blockMinimumDuration: Double = 0.35
    var repetitionMaxGap: Double = 0.25
    var repetitionMinimumBursts: Int = 3

    private(set) var voicedSegments: [(start: Double, end: Double)] = []
    private(set) var bursts: [Double] = []
    private(set) var blocks: [(start: Double, duration: Double)] = []
    private(set) var levels: [(t: Double, v: Double)] = []

    private var sessionStart: Date?
    private var wasVoiced = false
    private var wasEverVoiced = false
    private var segmentStart: Double = 0
    private var recentBursts: [Double] = []

    var elapsed: Double {
        guard let start = sessionStart else { return 0 }
        return Date().timeIntervalSince(start)
    }

    func begin() {
        reset()
        sessionStart = Date()
    }

    func reset() {
        voicedSegments = []
        bursts = []
        blocks = []
        levels = []
        recentBursts = []
        wasVoiced = false
        wasEverVoiced = false
        sessionStart = nil
    }

    /// À appeler ~20×/s avec le niveau normalisé courant.
    func ingest(level: Double) {
        guard sessionStart != nil else { return }
        let t = elapsed
        levels.append((t, level))

        let voiced = level > voiceThreshold
        switch (wasVoiced, voiced) {
        case (false, true):
            let gap = t - segmentStart
            if wasEverVoiced && gap > blockMinimumDuration && gap < 2.5 {
                blocks.append((segmentStart, gap))
            }
            segmentStart = t
        case (true, false):
            let duration = t - segmentStart
            voicedSegments.append((segmentStart, t))
            if duration < repetitionMaxGap * 4 {
                registerBurst(at: t)
            }
        default:
            break
        }
        wasVoiced = voiced
    }

    private func registerBurst(at t: Double) {
        bursts.append(t)
        recentBursts.append(t)
        recentBursts.removeAll { t - $0 > 1.2 }
        if recentBursts.count >= repetitionMinimumBursts {
            let gaps = zip(recentBursts, recentBursts.dropFirst()).map { $1 - $0 }
            if gaps.allSatisfy({ $0 < repetitionMaxGap * 2 }) {
                recentBursts.removeAll()
            }
        }
        wasEverVoiced = true
    }

    /// Analyse consolidée de la session en cours.
    func analyze() -> FluencyAnalysis {
        let speakingTime = voicedSegments.reduce(0) { $0 + ($1.end - $1.start) }
        let minutes = max(speakingTime / 60, 1.0 / 60)

        let repetitionCount = bursts.count / max(repetitionMinimumBursts, 1)
        let disfluencies = blocks.count + repetitionCount
        let disfluencyRate = Double(disfluencies) / minutes
        let speechRate = Double(bursts.count) / minutes

        let stabilities = voicedSegments.map { seg -> Double in
            let inSeg = levels.filter { $0.t >= seg.start && $0.t <= seg.end }
            guard inSeg.count > 2 else { return 0.5 }
            let mean = inSeg.map(\.v).reduce(0, +) / Double(inSeg.count)
            let variance = inSeg.map { pow($0.v - mean, 2) }.reduce(0, +) / Double(inSeg.count)
            return max(0, 1 - sqrt(variance) / max(mean, 0.001))
        }
        let stability = stabilities.isEmpty ? 0 : stabilities.reduce(0, +) / Double(stabilities.count)

        let ratePenalty = min(30, disfluencyRate * 4)
        let blockPenalty = min(30, Double(blocks.count) * 5)
        let stabilityPenalty = (1 - stability) * 30
        let score = min(100, ratePenalty + blockPenalty + stabilityPenalty)

        return FluencyAnalysis(
            disfluencyRate: disfluencyRate,
            speechRate: speechRate,
            blockCount: blocks.count,
            phonationStability: stability,
            severityScore: score
        )
    }
}
