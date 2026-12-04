import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AmbientBackground(intensity: 0.6)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.subheadline.weight(.bold))
                                .frame(width: 38, height: 38)
                        }
                        .buttonStyle(.plain)
                        .glass(.clear, in: .circle)
                        Spacer()
                    }
                    .padding(.top, 16)

                    Text("Réglages")
                        .font(.largeTitle.bold())

                    section("Profil") {
                        HStack {
                            Text("Prénom")
                            Spacer()
                            TextField("—", text: Binding(
                                get: { store.profile.name },
                                set: { store.profile.name = $0 }))
                                .multilineTextAlignment(.trailing)
                                .frame(width: 140)
                        }
                    }

                    section("Entraînement") {
                        Stepper(value: Binding(
                            get: { store.profile.dailyGoalMinutes },
                            set: { store.profile.dailyGoalMinutes = $0 }), in: 5...60, step: 5) {
                            HStack {
                                Text("Objectif quotidien")
                                Spacer()
                                Text("\(store.profile.dailyGoalMinutes) min")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    section("Micro & capteurs") {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Sensibilité du micro")
                                Spacer()
                                Text("\(Int(store.profile.micSensitivity * 100)) %")
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: Binding(
                                get: { store.profile.micSensitivity },
                                set: { store.profile.micSensitivity = $0 }), in: 0.2...1.0)
                        }
                        Toggle("Scan caméra de la langue", isOn: Binding(
                            get: { store.profile.tongueScanEnabled },
                            set: { store.profile.tongueScanEnabled = $0 }))
                        Toggle("Rappels quotidiens", isOn: Binding(
                            get: { store.profile.remindersEnabled },
                            set: { store.profile.remindersEnabled = $0 }))
                    }

                    section("Données") {
                        Button(role: .destructive) {
                            store.diagnostics = []
                            store.sessions = []
                            Haptics.warning()
                        } label: {
                            Label("Effacer mon historique", systemImage: "trash")
                        }
                        .buttonStyle(.plain)
                    }

                    Text("Loquela ne remplace pas un orthophoniste. Pour un bégaiement persistant, un accompagnement professionnel reste la meilleure voie.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100)
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            content()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(.regular)
    }
}
