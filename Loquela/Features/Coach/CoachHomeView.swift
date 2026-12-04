import SwiftUI

/// Liste des exercices du plan, classés par technique de fluence.
/// L'ordre priorise les phonèmes détectés comme difficiles au scan.
struct CoachHomeView: View {
    @EnvironmentObject private var store: AppStore

    private var recommended: [Exercise] {
        let hard = Set(store.latestDiagnostic?.hardestPhonemes ?? [])
        return Exercise.all.sorted { a, b in
            let aHard = hard.contains(a.id.components(separatedBy: "-").first ?? "")
            let bHard = hard.contains(b.id.components(separatedBy: "-").first ?? "")
            return aHard && !bHard
        }
    }

    var body: some View {
        ZStack {
            AmbientBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Coach")
                            .font(.largeTitle.bold())
                        Text("Chaque exercice suit une technique validée : pars doucement, répète, progresse.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 70)

                    if store.latestDiagnostic != nil {
                        Label("Basé sur ton dernier scan", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .glass(.clear, in: .capsule)
                    }

                    BreathingCard()

                    ForEach(recommended) { exercise in
                        NavigationLink {
                            ExerciseSessionView(exercise: exercise)
                        } label: {
                            ExerciseCard(exercise: exercise)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 140)
            }
        }
    }
}

/// Carte de respiration diaphragmatique — technique de gestion de l'angoisse
/// de parole, la première compétence enseignée en orthophonie.
struct BreathingCard: View {
    var body: some View {
        NavigationLink {
            BreathingView()
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Theme.success.opacity(0.25))
                        .frame(width: 54, height: 54)
                    Image(systemName: "wind")
                        .font(.title2)
                        .foregroundStyle(Theme.success)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Respiration calmante")
                        .font(.headline)
                    Text("3 minutes avant de parler — réduit la tension")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .glass(.clear)
        }
        .buttonStyle(.plain)
    }
}

struct ExerciseCard: View {
    let exercise: Exercise

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: exercise.systemImage)
                .font(.title2)
                .foregroundStyle(exercise.tint)
                .frame(width: 54, height: 54)
                .glass(.clear, in: .circle)

            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(exercise.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .glass(.regular)
    }
}

#Preview {
    CoachHomeView()
        .environmentObject(AppStore())
}
