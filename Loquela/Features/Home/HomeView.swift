import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ZStack {
            AmbientBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    header

                    severityCard

                    streakRow

                    quickActions

                    if let latest = store.latestDiagnostic {
                        lastScanCard(latest)
                    } else {
                        firstScanPrompt
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 70)
                .padding(.bottom, 140)
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Bonjour\(store.profile.name.isEmpty ? "" : ", \(store.profile.name)")")
                    .font(.title2.bold())
                Text(objectiveText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            NavigationLink {
                SettingsView()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .glass(.regular, in: .circle)
        }
    }

    private var objectiveText: String {
        let done = Int(store.minutesToday.rounded())
        let goal = store.profile.dailyGoalMinutes
        return done >= goal
            ? "Objectif du jour atteint 🎉"
            : "Objectif : \(done)/\(goal) min aujourd'hui"
    }

    private var severityCard: some View {
        VStack(spacing: 16) {
            if let diag = store.latestDiagnostic {
                HStack(spacing: 20) {
                    ScoreRing(value: diag.severityScore, size: 120)

                    VStack(alignment: .leading, spacing: 10) {
                        Label {
                            Text(diag.interpretation)
                                .font(.subheadline.weight(.semibold))
                        } icon: {
                            Circle().fill(Color.severity(diag.severityScore)).frame(width: 8, height: 8)
                        }
                        metric("Disfluencies / min", value: String(format: "%.1f", diag.disfluencyRate))
                        metric("Débit", value: String(format: "%.0f syll/min", diag.speechRate))
                        metric("Stabilité vocale", value: String(format: "%.0f %%", diag.phonationStability * 100))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                Text("Aucun scan pour l'instant")
                    .font(.headline)
                Text("Lance ton premier scan de 2 minutes : l'IA mesurera ta fluidité et bâtira ton plan d'entraînement.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .glass(.regular)
    }

    private func metric(_ label: String, value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.weight(.semibold)).monospacedDigit()
        }
    }

    private var streakRow: some View {
        HStack(spacing: 12) {
            statTile(icon: "flame.fill", tint: Theme.warning, title: "\(store.streak)", subtitle: "jours de suite")
            statTile(icon: "clock.fill", tint: Theme.accent, title: "\(Int(store.minutesToday)) min", subtitle: "aujourd'hui")
            statTile(icon: "arrow.down.right", tint: Theme.success, title: String(format: "-%.0f", store.improvement), subtitle: "points gagnés")
        }
    }

    private func statTile(icon: String, tint: Color, title: String, subtitle: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.title3).foregroundStyle(tint)
            Text(title).font(.title3.bold()).monospacedDigit()
            Text(subtitle).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .glass(.regular)
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            quickLink("Scan rapide", icon: "waveform", tint: Theme.accent2) {
                DiagnosticView()
            }
            quickLink("Respiration", icon: "wind", tint: Theme.success) {
                BreathingView()
            }
        }
    }

    private func quickLink<Destination: View>(_ title: String, icon: String, tint: Color,
                                              @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2).foregroundStyle(tint)
                Text(title).font(.footnote.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
        }
        .buttonStyle(.plain)
        .glass(.regular)
    }

    private func lastScanCard(_ diag: DiagnosticResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Dernier scan", systemImage: "clock.arrow.circlepath")
                .font(.subheadline.weight(.semibold))
            Text(diag.date, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)
            if !diag.hardestPhonemes.isEmpty {
                HStack(spacing: 8) {
                    ForEach(diag.hardestPhonemes, id: \.self) { p in
                        Text("/\(p)/")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .glass(.clear, in: .capsule)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glass(.clear)
    }

    private var firstScanPrompt: some View {
        GlassPressable {
        } label: {
            HStack {
                Image(systemName: "waveform.badge.magnifyingglass")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Faire mon premier scan").font(.subheadline.weight(.semibold))
                    Text("2 minutes avec le micro").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.bold))
            }
            .padding(18)
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(AppStore())
}
