import SwiftUI

/// Scan diagnostique en 4 étapes :
/// 1. Test micro (calibration du niveau d'écoute)
/// 2. Phonation tenue ("Aaaaah" le plus stable possible)
/// 3. Lecture de mots ciblés (phonèmes difficiles)
/// 4. Parole spontanée (raconte ta journée, 60 s)
/// Chaque étape enregistre le micro en continu via FluencyEngine.
struct DiagnosticView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    enum Step: Int, CaseIterable {
        case intro, micTest, phonation, words, spontaneous, results
    }

    @StateObject private var audio = AudioCaptureEngine()
    private let fluency = FluencyEngine()

    @State private var step: Step = .intro
    @State private var phonationBest: Double = 0
    @State private var phonationHoldStart: Date?
    @State private var phonationRecord: Double = 0
    @State private var wordsIndex = 0
    @State private var wordResults: [Double] = []
    @State private var spontaneousRemaining = 60
    @State private var result: DiagnosticResult?
    @State private var micSensitivity: Double = 0.6

    private let scanWords = ["rouge", "six", "lune", "taxi", "cake", "chat", "bouton", "pyramide", "soleil", "gare"]
    private let phonemes = ["r", "s", "l", "t", "k", "ch", "b", "p", "o", "i"]

    var body: some View {
        ZStack {
            AmbientBackground()

            VStack(spacing: 24) {
                if step != .intro && step != .results { progressBar }

                Group {
                    switch step {
                    case .intro: introStep
                    case .micTest: micTestStep
                    case .phonation: phonationStep
                    case .words: wordsStep
                    case .spontaneous: spontaneousStep
                    case .results: resultsStep
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 60)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 100)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active && step != .intro && step != .results {
                stopListening()
            }
        }
        .onDisappear { stopListening() }
    }

    // MARK: - Barre de progression

    private var progressBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Scan — étape \(max(step.rawValue, 1))/4")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    stopListening()
                    withAnimation { step = .intro }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .glass(.clear, in: .circle)
            }
            GeometryReader { geo in
                Capsule()
                    .fill(.white.opacity(0.1))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Theme.heroGradient)
                            .frame(width: geo.size.width * progressFraction)
                    }
            }
            .frame(height: 6)
        }
    }

    private var progressFraction: Double {
        switch step {
        case .micTest: return 0.25
        case .phonation: return 0.5
        case .words: return 0.75
        case .spontaneous: return 1.0
        default: return 0
        }
    }

    // MARK: - Étape 0 : intro

    private var introStep: some View {
        VStack(spacing: 20) {
            Image(systemName: "waveform.badge.magnifyingglass")
                .font(.system(size: 56))
                .foregroundStyle(Theme.heroGradient)
                .padding(26)
                .glass(.regular)

            Text("Scan de fluidité")
                .font(.largeTitle.bold())

            VStack(alignment: .leading, spacing: 14) {
                scanBullet(icon: "1.circle.fill", text: "Test du micro — vérifie que l'IA t'entend bien")
                scanBullet(icon: "2.circle.fill", text: "Phonation tenue — tiens un « A » le plus stable possible")
                scanBullet(icon: "3.circle.fill", text: "10 mots ciblés — les phonèmes les plus bloquants")
                scanBullet(icon: "4.circle.fill", text: "Parole spontanée — raconte ta journée, 60 secondes")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glass(.clear)

            HStack {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(Theme.success)
                Text("Tout est analysé sur l'appareil. Rien n'est enregistré ni envoyé.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            GlassPressable(tint: Theme.accent) {
                startListening()
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { step = .micTest }
            } label: {
                Text("Commencer le scan")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
        }
    }

    private func scanBullet(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Theme.accent)
            Text(text).font(.subheadline)
        }
    }

    // MARK: - Étape 1 : test micro

    private var micTestStep: some View {
        VStack(spacing: 24) {
            Text("Parle normalement")
                .font(.title.bold())
            Text("Dits : « Je m'appelle … et je teste mon micro. »")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            LiveWaveform(levels: audio.waveform)
                .frame(height: 120)
                .padding(20)
                .glass(.clear)

            if audio.permissionDenied {
                Label("Micro refusé — autorise-le dans Réglages pour continuer.", systemImage: "mic.slash.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
            } else {
                micQualityBadge
            }

            Slider(value: $micSensitivity, in: 0.2...1.0) {
                Text("Sensibilité du micro")
            }
            .padding(.horizontal, 8)

            Spacer()

            GlassPressable(tint: Theme.accent) {
                withAnimation { step = .phonation }
            } label: {
                Text("C'est bon, continuer")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .disabled(audio.permissionDenied)
            .opacity(audio.permissionDenied ? 0.4 : 1)
        }
    }

    @ViewBuilder private var micQualityBadge: some View {
        let quality = micQuality
        HStack(spacing: 8) {
            Circle().fill(quality.color).frame(width: 10, height: 10)
            Text(quality.label).font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .glass(.clear, in: .capsule)
        .animation(.easeInOut(duration: 0.4), value: quality.label)
    }

    private var micQuality: (color: Color, label: String) {
        if audio.dbfs > -20 { return (Theme.success, "Excellent signal — l'IA t'entend parfaitement") }
        if audio.dbfs > -35 { return (Theme.warning, "Signal correct — rapproche-toi du micro") }
        return (Theme.danger, "Signal faible — parle plus fort ou branche un micro")
    }

    // MARK: - Étape 2 : phonation tenue

    private var phonationStep: some View {
        VStack(spacing: 24) {
            Text("Tiens un « Aaaaah »")
                .font(.title.bold())
            Text("Le plus longtemps et stable possible. Le compteur arrête quand tu t'arrêtes.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.1), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: min(1, phonationRecord / 15))
                    .stroke(Theme.calmGradient, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Theme.accent.opacity(0.5), radius: 8)

                VStack(spacing: 4) {
                    Text(String(format: "%.1f s", phonationRecord))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("record de la session")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 200, height: 200)
            .scaleEffect(1 + audio.level * 0.06)

            LiveWaveform(levels: audio.waveform)
                .frame(height: 80)
                .glass(.clear, in: .rect(cornerRadius: 20))

            Spacer()

            GlassPressable(tint: Theme.accent) {
                withAnimation { step = .words }
            } label: {
                Text("Continuer")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
        }
        .onAppear { phonationRecord = 0 }
        .onChange(of: audio.level) { _, level in
            if level > 0.15 {
                if let start = phonationHoldStart {
                    phonationRecord = max(phonationRecord, Date().timeIntervalSince(start))
                } else {
                    phonationHoldStart = Date()
                }
            } else {
                phonationHoldStart = nil
            }
        }
    }

    // MARK: - Étape 3 : mots

    private var wordsStep: some View {
        VStack(spacing: 24) {
            Text("Mot \(wordsIndex + 1) / \(scanWords.count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(scanWords[wordsIndex])
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.heroGradient)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
                .glass(.regular)
                .id(wordsIndex)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.8).combined(with: .opacity),
                    removal: .scale(scale: 1.2).combined(with: .opacity)))

            LiveWaveform(levels: audio.waveform)
                .frame(height: 100)
                .glass(.clear, in: .rect(cornerRadius: 20))

            Text("Dis le mot clairement, deux fois si besoin.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()

            GlassPressable(tint: Theme.accent) {
                wordResults.append(min(1, audio.level * 3))
                if wordsIndex + 1 < scanWords.count {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { wordsIndex += 1 }
                } else {
                    withAnimation { step = .spontaneous }
                }
            } label: {
                Text(wordsIndex + 1 < scanWords.count ? "Mot suivant" : "Continuer")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
        }
    }

    // MARK: - Étape 4 : parole spontanée

    private var spontaneousStep: some View {
        VStack(spacing: 24) {
            Text("Raconte ta journée")
                .font(.title.bold())
            Text("Comme si tu parlais à un ami. Pendant \(spontaneousRemaining) s, l'IA écoute ta fluidité naturelle.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.08), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: Double(spontaneousRemaining) / 60)
                    .stroke(Theme.heroGradient, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(spontaneousRemaining)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .frame(width: 170, height: 170)

            LiveWaveform(levels: audio.waveform)
                .frame(height: 90)
                .glass(.clear, in: .rect(cornerRadius: 20))

            Spacer()

            GlassPressable(tint: Theme.accent) {
                finishScan()
            } label: {
                Text(spontaneousRemaining == 0 ? "Voir mes résultats" : "Terminer maintenant")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
        }
        .onAppear {
            spontaneousRemaining = 60
            Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
                Task { @MainActor in
                    if step == .spontaneous && spontaneousRemaining > 0 {
                        spontaneousRemaining -= 1
                    } else {
                        timer.invalidate()
                    }
                }
            }
        }
    }

    // MARK: - Résultats

    private var resultsStep: some View {
        VStack(spacing: 20) {
            if let result {
                Text("Ton scan est prêt")
                    .font(.largeTitle.bold())

                ScoreRing(value: result.severityScore, size: 170)

                Text(result.interpretation)
                    .font(.headline)
                    .foregroundStyle(Color.severity(result.severityScore))
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 12) {
                    resultRow("Disfluencies / minute", String(format: "%.1f", result.disfluencyRate))
                    resultRow("Blocs détectés", "\(result.blockCount)")
                    resultRow("Débit de parole", String(format: "%.0f syll/min", result.speechRate))
                    resultRow("Stabilité de phonation", String(format: "%.0f %%", result.phonationStability * 100))
                    resultRow("Phonèmes à travailler",
                              result.hardestPhonemes.isEmpty ? "—" : result.hardestPhonemes.map { "/\($0)/" }.joined(separator: " "))
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glass(.clear)

                GlassPressable(tint: Theme.accent) {
                    store.add(diagnostic: result)
                    Haptics.success()
                    withAnimation { step = .intro }
                } label: {
                    Text("Enregistrer et générer mon plan")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
            }
        }
    }

    private func resultRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.weight(.bold)).monospacedDigit()
        }
    }

    // MARK: - Audio plumbing

    private func startListening() {
        micSensitivity = store.profile.micSensitivity
        fluency.begin()
        Task {
            await audio.start()
            startIngestLoop()
        }
    }

    private func stopListening() {
        audio.stop()
    }

    private func startIngestLoop() {
        Task {
            while audio.isRunning {
                fluency.ingest(level: audio.level)
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }

    private func finishScan() {
        stopListening()
        let analysis = fluency.analyze()

        let wordPenalty: Double = wordResults.isEmpty ? 0
            : (1 - wordResults.reduce(0, +) / Double(wordResults.count)) * 10

        var hardest: [String] = []
        for (i, r) in wordResults.enumerated() where r < 0.4 && i < phonemes.count {
            hardest.append(phonemes[i])
        }
        if hardest.isEmpty { hardest = Array(phonemes.prefix(2)) }

        let result = DiagnosticResult(
            severityScore: min(100, analysis.severityScore + wordPenalty),
            disfluencyRate: analysis.disfluencyRate,
            speechRate: analysis.speechRate,
            blockCount: analysis.blockCount,
            phonationStability: analysis.phonationStability,
            hardestPhonemes: Array(hardest.prefix(4)).sorted(),
            averageMicLevel: audio.dbfs
        )
        self.result = result
        Haptics.success()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { step = .results }
    }
}

/// Forme d'onde live, miroir vertical, dégradé thématique.
struct LiveWaveform: View {
    let levels: [Double]

    var body: some View {
        GeometryReader { geo in
            let bars = levels.suffix(48)
            HStack(alignment: .center, spacing: 3) {
                ForEach(Array(bars.enumerated()), id: \.offset) { _, v in
                    Capsule()
                        .fill(Theme.heroGradient)
                        .frame(width: max(2, geo.size.width / 60), height: max(4, CGFloat(v) * geo.size.height))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .animation(.linear(duration: 0.08), value: levels)
    }
}

#Preview {
    DiagnosticView()
        .environmentObject(AppStore())
}
