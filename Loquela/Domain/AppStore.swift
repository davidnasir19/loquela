import Foundation
import SwiftUI

/// Store applicatif unique : profil, diagnostics, séances, streak.
/// Persistance JSON simple dans le dossier Documents.
@MainActor
final class AppStore: ObservableObject {
    @Published var profile: UserProfile { didSet { persist() } }
    @Published var diagnostics: [DiagnosticResult] { didSet { persist() } }
    @Published var sessions: [SessionRecord] { didSet { persist() } }

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("loquela-store.json")

        let loaded: StorePayload = (try? JSONDecoder().decode(StorePayload.self, from: (try? Data(contentsOf: fileURL)) ?? Data())) ?? StorePayload()
        profile = loaded.profile
        diagnostics = loaded.diagnostics
        sessions = loaded.sessions
    }

    struct StorePayload: Codable {
        var profile = UserProfile()
        var diagnostics: [DiagnosticResult] = []
        var sessions: [SessionRecord] = []
    }

    private func persist() {
        let payload = StorePayload(profile: profile, diagnostics: diagnostics, sessions: sessions)
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    // MARK: Dérivés

    var latestDiagnostic: DiagnosticResult? {
        diagnostics.max(by: { $0.date < $1.date })
    }

    /// Progression depuis le premier diagnostic : baisse du score = mieux.
    var improvement: Double {
        guard let first = diagnostics.min(by: { $0.date < $1.date }),
              let last = latestDiagnostic, diagnostics.count > 1 else { return 0 }
        return max(0, first.severityScore - last.severityScore)
    }

    /// Jours consécutifs avec au moins une séance (aujourd'hui inclus si fait).
    var streak: Int {
        let cal = Calendar.current
        let days = Set(sessions.map { cal.dayKey($0.date) })
        var count = 0
        var cursor = cal.startOfDay(for: Date())
        if !days.contains(cal.dayKey(cursor)) {
            cursor = cal.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        while days.contains(cal.dayKey(cursor)) {
            count += 1
            cursor = cal.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        return count
    }

    var minutesToday: Double {
        let cal = Calendar.current
        return sessions.filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.durationSeconds } / 60
    }

    // MARK: Mutations

    func completeOnboarding(name: String) {
        profile.name = name
        profile.hasCompletedOnboarding = true
    }

    func add(diagnostic: DiagnosticResult) {
        diagnostics.append(diagnostic)
    }

    func add(session: SessionRecord) {
        sessions.append(session)
    }
}
