import AVFoundation
import Accelerate
import Combine

/// Sorties temps réel du moteur audio, consommées par l'UI (forme d'onde,
/// niveau, détection d'événements de disfluence).
struct AudioFrame {
    /// Niveau RMS normalisé 0-1.
    let rms: Double
    /// dBFS (utile pour vérifier la qualité du micro).
    let dbfs: Double
    /// Zéro-crossing normalisé — proxy de la fréquence (hauteur perçue).
    let zeroCrossingRate: Double
}

/// Capture micro continue via AVAudioEngine + analyse RMS avec vDSP.
/// Multiplateforme : AVAudioSession côté iOS, session par défaut côté macOS.
/// Protocol pour pouvoir injecter un mock dans les aperçus.
protocol AudioCaptureEngineProtocol: ObservableObject {
    var level: Double { get }
    var dbfs: Double { get }
    var waveform: [Double] { get }
    var isRunning: Bool { get }
    var permissionDenied: Bool { get }
    func start() async
    func stop()
}

final class AudioCaptureEngine: AudioCaptureEngineProtocol {
    @Published var level: Double = 0
    @Published var dbfs: Double = -100
    @Published var waveform: [Double] = Array(repeating: 0, count: 64)
    @Published var isRunning = false
    @Published var permissionDenied = false

    private let engine = AVAudioEngine()
    private let historyCount = 64
    private let sensitivity: () -> Double

    init(sensitivityProvider: @escaping () -> Double = { 0.6 }) {
        sensitivity = sensitivityProvider
    }

    func start() async {
        guard !isRunning else { return }
        let granted = await requestMicPermission()
        guard granted else {
            await MainActor.run { permissionDenied = true }
            return
        }

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
        try? session.setActive(true)
        #endif

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }

        engine.prepare()
        do {
            try engine.start()
            await MainActor.run { isRunning = true }
        } catch {
            await MainActor.run { isRunning = false }
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
    }

    private func requestMicPermission() async -> Bool {
        #if os(iOS)
        return await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            AVAudioApplication.requestRecordPermission { ok in cont.resume(returning: ok) }
        }
        #else
        return await AVCaptureDevice.requestAccess(for: .audio)
        #endif
    }

    private func process(buffer: AVAudioPCMBuffer) {
        guard let channel = buffer.floatChannelData?[0] else { return }
        let n = Int(buffer.frameLength)
        guard n > 0 else { return }

        var rms: Float = 0
        let ptr = UnsafePointer(channel)
        vDSP_rmsqv(ptr, 1, &rms, vDSP_Length(n))

        var normalized = Double(rms) * 8.0 * (0.4 + sensitivity())
        normalized = min(1, normalized)
        let db = 20 * log10(max(Double(rms), 1e-8))

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.level = normalized
            self.dbfs = db
            self.waveform.append(normalized)
            if self.waveform.count > self.historyCount {
                self.waveform.removeFirst(self.waveform.count - self.historyCount)
            }
        }
    }
}

/// Mock pour les aperçus SwiftUI et la démo sans micro.
final class MockAudioEngine: AudioCaptureEngineProtocol {
    @Published var level: Double = 0
    @Published var dbfs: Double = -40
    @Published var waveform: [Double] = Array(repeating: 0, count: 64)
    @Published var isRunning = false
    @Published var permissionDenied = false
    private var timer: Timer?

    func start() async {
        isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let t = Date().timeIntervalSinceReferenceDate
                let v = (sin(t * 6) * 0.5 + 0.5) * (0.4 + 0.6 * abs(sin(t * 0.7)))
                self.level = v
                self.dbfs = -60 + 50 * v
                self.waveform.append(v)
                if self.waveform.count > 64 { self.waveform.removeFirst() }
            }
        }
    }

    func stop() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }
}
