import SwiftUI
import Charts

/// Suivi : évolution du score de sévérité entre les scans, précision des
/// séances, temps d'entraînement par jour.
struct ProgressHomeView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ZStack {
            AmbientBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Progrès")
                            .font(.largeTitle.bold())
                        Text("Ta fluidité, séance après séance.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 70)

                    severityChart

                    activityChart

                    sessionsList
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 140)
            }
        }
    }

    // MARK: - Score de sévérité

    private var severityChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Score de sévérité")
                .font(.headline)

            if store.diagnostics.count >= 2 {
                Chart(store.diagnostics.sorted(by: { $0.date < $1.date })) { diag in
                    LineMark(
                        x: .value("Date", diag.date),
                        y: .value("Score", diag.severityScore)
                    )
                    .foregroundStyle(Theme.heroGradient)
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Date", diag.date),
                        y: .value("Score", diag.severityScore)
                    )
                    .foregroundStyle(LinearGradient(colors: [Theme.accent.opacity(0.25), .clear],
                                                    startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", diag.date),
                        y: .value("Score", diag.severityScore)
                    )
                    .foregroundStyle(Color.severity(diag.severityScore))
                }
                .chartYScale(domain: 0...100)
                .frame(height: 200)
            } else {
                emptyChartHint("Fais au moins deux scans pour voir ta courbe de progression.")
            }

            if store.improvement > 0 {
                Label("Tu as gagné \(String(format: "%.0f", store.improvement)) points depuis ton premier scan",
                      systemImage: "arrow.down.right.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.success)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(.regular)
    }

    // MARK: - Activité

    private var activityChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Temps d'entraînement (7 derniers jours)")
                .font(.headline)

            let daily = last7Days()

            if daily.allSatisfy({ $0.minutes == 0 }) {
                emptyChartHint("Chaque séance apparaîtra ici.")
            } else {
                Chart(daily, id: \.day) { entry in
                    BarMark(
                        x: .value("Jour", entry.day),
                        y: .value("Minutes", entry.minutes)
                    )
                    .foregroundStyle(Theme.calmGradient)
                    .cornerRadius(6)
                }
                .frame(height: 160)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(.regular)
    }

    private struct DayEntry {
        let day: String
        let minutes: Double
    }

    private func last7Days() -> [DayEntry] {
        let cal = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        return (0..<7).reversed().compactMap { offset -> DayEntry? in
            guard let date = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            let key = cal.dayKey(date)
            let minutes = store.sessions
                .filter { cal.dayKey($0.date) == key }
                .reduce(0) { $0 + $1.durationSeconds } / 60
            return DayEntry(day: formatter.string(from: date).capitalized, minutes: minutes)
        }
    }

    // MARK: - Séances

    private var sessionsList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Séances récentes")
                .font(.headline)

            let recent = store.sessions.sorted(by: { $0.date > $1.date }).prefix(8)
            if recent.isEmpty {
                emptyChartHint("Aucune séance pour l'instant — lance un exercice depuis l'onglet Coach.")
            } else {
                ForEach(Array(recent)) { session in
                    HStack(spacing: 14) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.success)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.exerciseName).font(.subheadline.weight(.semibold))
                            Text(session.date, style: .date)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(Int(session.accuracy * 100)) %")
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                            Text("\(session.repetitions) reps")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(.clear)
    }

    private func emptyChartHint(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 20)
    }
}

#Preview {
    ProgressHomeView()
        .environmentObject(AppStore())
}
