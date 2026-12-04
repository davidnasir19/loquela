import SwiftUI

/// Session d'exercice guidée : l'IA écoute chaque répétition, mesure le
/// niveau de fluidité et donne un feedback immédiat (succès / réessai),
/// avec la technique affichée en permanence.
struct ExerciseSessionView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let exercise: Exercise

    @StateObject private var audio = AudioCaptureEngine()
    private let fluency = FluencyEngine()

    @State private var itemIndex = 0
    @State private var phase: Phase = .listen
    @State private var scores: [Double] = []
    @State private var sessionStart = Date()
    @State private var showSummary = false

    enum Phase {
        case listen   // l'IA montre / rappelle la technique
        case speaking // l'utilisateur parle
        case feedback // verdict sur la répétition
    }

    private var currentItem: String { exercise.words[itemIndex] }
    private var progress: Double { Double(itemIndex) / Double(exercise.words.count) }

    var body: some View {
        ZStack {
            AmbientBackground()

            VStack(spacing: 24) {
                header

                if !showSummary {
                    card
                    controls
                } else {
                    summary
                }

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 100)
        }
        .onAppear {
            Task {
                fluency.begin()
                await audio.start()
                ingestLoop()
            }
        }
        .onDisappear { audio.stop() }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button {
                audio.stop()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.bold))
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
            .glass(.clear, in: .circle)

            Spacer()

            VStack(spacing: 2) {
                Text(exercise.name).font(.headline)
                Text(exercise.technique)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            Text("\(itemIndex)/\(exercise.words.count)")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .frame(width: 44, height: 38)
                .glass(.clear, in: .capsule)
        }
    }

    // MARK: - Carte de répétition

    private var card: some View {
        VStack(spacing: 26) {
            if !showSummary {
                switch phase {
                case .listen:
                    VStack(spacing: 14) {
                        Image(systemName: "ear.badge.checkmark")
                            .font(.system(size: 40))
                            .foregroundStyle(exercise.tint)
                        Text("Écoute le conseil, puis dis :")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)
                case .speaking:
                    LiveWaveform(levels: audio.waveform)
                        .frame(height: 100)
                        .padding(.horizontal, 8)
                case .feedback:
                    feedbackView
                }

                Text(currentItem)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.heroGradient)
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
                    .glass(.regular)
                    .id("item-\(itemIndex)-\(phase == .listen)")
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.85).combined(with: .opacity),
                        removal: .move(edge: .top).combined(with: .opacity)))

                if phase == .speaking {
                    Text("Je t'écoute…")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .glass(.clear)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: phase)
    }

    @ViewBuilder private var feedbackView: some View {
        let last = scores.last ?? 0
        HStack(spacing: 10) {
            Image(systemName: last > 0.55 ? "checkmark.seal.fill" : "arrow.counterclockwise")
                .foregroundStyle(last > 0.55 ? Theme.success : Theme.warning)
            Text(last > 0.55 ? "Bien tenu, continue !" : "Presque — réessaie plus doucement")
                .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .glass(.clear, in: .capsule)
    }

    // MARK: - Contrôles

    private var controls: some View {
        Group {
            switch phase {
            case .listen:
                GlassPressable(tint: exercise.tint) {
                    startRepetition()
                } label: {
                    Label("À toi", systemImage: "mic.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
            case .speaking:
                Text("Parle puis reste silencieux 1 s…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 22)
            case .feedback:
                HStack(spacing: 12) {
                    GlassPressable {
                        retry()
                    } label: {
                        Text("Réessayer")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                    GlassPressable(tint: Theme.accent) {
                        nextItem()
                    } label: {
                        Text(itemIndex + 1 < exercise.words.count ? "Suivant" : "Terminer")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                }
            }
        }
        .padding(.top, 6)
    }

    // MARK: - Résumé

    private var summary: some View {
        VStack(spacing: 20) {
            Image(systemName: "party.popper.fill")
                .font(.system(size: 48))
                .foregroundStyle(Theme.heroGradient)

            Text("Session terminée")
                .font(.title.bold())

            let average = scores.isEmpty ? 0 : scores.reduce(0, +) / Double(scores.count)
            ScoreRing(value: average * 100, size: 150)

            Text("\(scores.count) répétitions · \(String(format: "%.0f", Date().timeIntervalSince(sessionStart) / 60)) min")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            GlassPressable(tint: Theme.accent) {
                saveSession(average: average)
                dismiss()
            } label: {
                Text("Enregistrer")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
        }
        .padding(24)
        .glass(.regular)
    }

    // MARK: - Logique

    private func startRepetition() {
        Haptics.press()
        withAnimation { phase = .speaking }
        fluency.reset()
        fluency.begin()
        checkSilence()
    }

    /// Détecte la fin de la répétition : 1 s de silence continu.
    private func checkSilence() {
        Task {
            var silentSince: Date? = nil
            while phase == .speaking {
                if audio.level < 0.12 {
                    if let since = silentSince {
                        if Date().timeIntervalSince(since) > 1.0 {
                            await MainActor.run { endRepetition() }
                            return
                        }
                    } else {
                        silentSince = Date()
                    }
                } else {
                    silentSince = nil
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    private func endRepetition() {
        let analysis = fluency.analyze()
        let score = max(0, 1 - analysis.severityScore / 100)
        scores.append(score)
        if score > 0.55 { Haptics.success() } else { Haptics.warning() }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { phase = .feedback }
    }

    private func retry() {
        scores.removeLast()
        withAnimation { phase = .listen }
    }

    private func nextItem() {
        if itemIndex + 1 < exercise.words.count {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                itemIndex += 1
                phase = .listen
            }
        } else {
            withAnimation { showSummary = true }
        }
    }

    private func ingestLoop() {
        Task {
            while audio.isRunning {
                fluency.ingest(level: audio.level)
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }

    private func saveSession(average: Double) {
        let record = SessionRecord(
            date: Date(),
            exerciseID: exercise.id,
            exerciseName: exercise.name,
            accuracy: average,
            repetitions: scores.count,
            durationSeconds: Date().timeIntervalSince(sessionStart)
        )
        store.add(session: record)
        Haptics.success()
    }
}
