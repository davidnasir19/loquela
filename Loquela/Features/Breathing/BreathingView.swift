import SwiftUI

/// Respiration diaphragmatique guidée : 4 s inspiration → 4 s pause →
/// 6 s expiration. L'orbe en verre grandit à l'inspiration, se contracte à
/// l'expiration. Trois cycles recommandés avant une prise de parole.
struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var scale: Double = 0.55
    @State private var phaseLabel = "Prêt ?"
    @State private var cyclesDone = 0
    @State private var running = false

    var body: some View {
        ZStack {
            AmbientBackground(intensity: 0.8)

            VStack(spacing: 40) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.plain)
                    .glass(.clear, in: .circle)
                    Spacer()
                    Text("\(cyclesDone) cycles")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .glass(.clear, in: .capsule)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                Spacer()

                ZStack {
                    Circle()
                        .fill(Theme.calmGradient)
                        .frame(width: 240, height: 240)
                        .blur(radius: 40)
                        .opacity(0.6)
                        .scaleEffect(scale)

                    Circle()
                        .stroke(.white.opacity(0.15), lineWidth: 2)
                        .frame(width: 280, height: 280)

                    Circle()
                        .fill(Theme.calmGradient.opacity(0.35))
                        .frame(width: 220, height: 220)
                        .glass(.clear, in: .circle)
                        .scaleEffect(scale)

                    VStack(spacing: 6) {
                        Text(phaseLabel)
                            .font(.title3.bold())
                        Text("suis l'orbe")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if !running {
                    GlassPressable(tint: Theme.success) {
                        running = true
                        runCycles()
                    } label: {
                        Label(cyclesDone == 0 ? "Commencer" : "Recommencer", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                    .padding(.horizontal, 40)
                } else {
                    Text("Inspire par le nez, expire lentement par la bouche.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 60)
        }
    }

    private func runCycles() {
        Task {
            cyclesDone = 0
            for cycle in 0..<3 {
                await breathePhase("Inspire", duration: 4, from: 0.55, to: 1.0)
                await breathePhase("Retiens", duration: 4, from: 1.0, to: 1.0)
                await breathePhase("Expire", duration: 6, from: 1.0, to: 0.55)
                cyclesDone = cycle + 1
                Haptics.tap()
            }
            phaseLabel = "Terminé ✨"
            Haptics.success()
            running = false
        }
    }

    private func breathePhase(_ label: String, duration: Double, from: Double, to: Double) async {
        phaseLabel = label
        withAnimation(.easeInOut(duration: duration)) { scale = to }
        try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
    }
}
