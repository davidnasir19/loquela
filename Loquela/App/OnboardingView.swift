import SwiftUI

/// Onboarding en 3 volets : nom, objectif du jour, permissions.
/// Transition « liquide » entre les cartes, boutons en verre.
struct OnboardingView: View {
    let onFinish: (String, Int) -> Void

    @State private var step = 0
    @State private var name = ""
    @State private var goal = 10
    @Namespace private var glassNS

    var body: some View {
        ZStack {
            AmbientBackground()

            VStack(spacing: 32) {
                if step == 0 { stepWelcome.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity))) }
                if step == 1 { stepName.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity))) }
                if step == 2 { stepGoal.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity))) }

                Spacer()

                HStack {
                    if step > 0 {
                        Button("Retour") { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { step -= 1 } }
                            .glassButtonStyleIfAvailable()
                    }
                    Spacer()
                    Button(step == 2 ? "C'est parti" : "Continuer") {
                        Haptics.press()
                        if step == 2 {
                            onFinish(name, goal)
                        } else {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { step += 1 }
                        }
                    }
                    .glassProminentButtonStyleIfAvailable()
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
            .padding(.top, 80)
        }
        .ignoresSafeArea()
    }

    private var stepWelcome: some View {
        VStack(spacing: 20) {
            Image(systemName: "waveform.badge.magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(Theme.heroGradient)
                .padding(28)
                .glass()
            Text("Bienvenue sur Loquela")
                .font(.largeTitle.bold())
            Text("Un accompagnement IA pour comprendre ta fluence, t'entraîner chaque jour et gagner en confiance, à ton rythme.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding(.horizontal, 24)
    }

    private var stepName: some View {
        VStack(spacing: 20) {
            Text("Comment t'appelles-tu ?")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            TextField("Prénom", text: $name)
                .textFieldStyle(.plain)
                .font(.title2)
                .multilineTextAlignment(.center)
                .padding(20)
                .glass()
                .padding(.horizontal, 40)
        }
        .padding(.horizontal, 24)
    }

    private var stepGoal: some View {
        VStack(spacing: 24) {
            Text("Ton objectif quotidien")
                .font(.largeTitle.bold())
            Text("Même 5 minutes par jour font la différence. Tu pourras le changer plus tard.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            HStack(spacing: 14) {
                ForEach([5, 10, 15, 20], id: \.self) { minutes in
                    Button {
                        Haptics.tap()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { goal = minutes }
                    } label: {
                        Text("\(minutes) min")
                            .font(.headline)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(goal == minutes ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                    .modifier(SelectedGlass(isSelected: goal == minutes))
                }
            }
            .padding(.horizontal, 32)
        }
        .padding(.horizontal, 24)
    }
}

private struct SelectedGlass: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        if isSelected {
            content.glass(.regular)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.accent.opacity(0.6), lineWidth: 1))
        } else {
            content.opacity(0.7)
        }
    }
}
