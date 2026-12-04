import SwiftUI
import AVFoundation
import Vision

/// Le « simulateur de langue » : choisit un phonème, voit la langue bouger
/// en coupe sagittale, écoute le conseil, puis peut s'enregistrer en miroir
/// (scan caméra optionnel : la caméra cadre la bouche via Vision, 100 %
/// on-device) pendant qu'il répète le mot.
struct TongueCoachView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selected: PhonemeTarget = .rest
    @State private var isScanning = false
    @State private var micLevel: Double = 0
    @StateObject private var audio = AudioCaptureEngine(sensitivityProvider: { 0.6 })

    var body: some View {
        ZStack {
            AmbientBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    header

                    simulatorCard

                    phonemeStrip

                    tipCard

                    if store.profile.tongueScanEnabled {
                        scanCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 70)
                .padding(.bottom, 140)
            }
        }
        .onAppear { Task { await audio.start() } }
        .onDisappear { audio.stop() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Simulateur de langue")
                .font(.largeTitle.bold())
            Text("Regarde comment placer ta langue pour chaque son, puis répète le mot.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var simulatorCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text("/\(selected.symbol)/ — « \(selected.example) »")
                    .font(.headline)
                Spacer()
                Text(selected.id == "rest" ? "Repos" : "Cible")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .glass(.clear, in: .capsule)
            }

            SagittalTongueView(target: selected)
                .frame(height: 240)
                .clipShape(.rect(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.1)))

            LiveWaveform(levels: audio.waveform)
                .frame(height: 44)
        }
        .padding(18)
        .glass(.regular)
    }

    private var phonemeStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(PhonemeTarget.all) { phoneme in
                    Button {
                        Haptics.tap()
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                            selected = phoneme
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(phoneme.id == "rest" ? "◦" : phoneme.symbol)
                                .font(.headline)
                            Text(phoneme.example)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .foregroundStyle(selected.id == phoneme.id ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .background {
                        if selected.id == phoneme.id {
                            Capsule()
                                .fill(Theme.calmGradient.opacity(0.85))
                        } else {
                            Capsule().fill(.white.opacity(0.06))
                        }
                    }
                    .overlay(Capsule().stroke(.white.opacity(0.12)))
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
        }
    }

    private var tipCard: some View {
        Label(selected.tip, systemImage: "lightbulb.fill")
            .font(.subheadline)
            .foregroundStyle(.primary)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glass(.clear)
    }

    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Scan caméra (expérimental)", systemImage: "camera.viewfinder")
                    .font(.headline)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.profile.tongueScanEnabled },
                    set: { store.profile.tongueScanEnabled = $0 }))
                    .labelsHidden()
                    .fixedSize()
            }

            if isScanning {
                TongueScanView()
                    .frame(height: 300)
                    .clipShape(.rect(cornerRadius: 18))
            } else {
                Text("La caméra détecte ta bouche et te montre en miroir pendant que tu répètes « \(selected.example) ». L'image reste sur l'appareil.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                Haptics.press()
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                    isScanning.toggle()
                }
            } label: {
                Label(isScanning ? "Arrêter le scan" : "Activer la caméra",
                      systemImage: isScanning ? "stop.fill" : "video.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .glassProminentButtonStyleIfAvailable()
        }
        .padding(18)
        .glass(.clear)
    }
}
