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

/// Aperçu caméra + détection des contours de la bouche via Vision.
/// Aucune image ne quitte l'appareil.
struct TongueScanView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black

        let session = AVCaptureSession()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            let label = UILabel()
            label.text = "Caméra indisponible"
            label.textColor = .white
            label.textAlignment = .center
            label.frame = CGRect(x: 0, y: 0, width: 300, height: 40)
            label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(label)
            return view
        }

        session.addInput(input)
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        preview.name = "preview"
        view.layer.addSublayer(preview)

        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(context.coordinator, queue: DispatchQueue(label: "tongue.scan"))
        if session.canAddOutput(output) { session.addOutput(output) }

        context.coordinator.previewLayer = preview
        DispatchQueue.global(qos: .userInitiated).async { session.startRunning() }
        context.coordinator.session = session

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if let preview = uiView.layer.sublayers?.first(where: { $0.name == "preview" }) {
            preview.frame = uiView.bounds
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.session?.stopRunning()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
        var session: AVCaptureSession?
        var previewLayer: AVCaptureVideoPreviewLayer?

        func captureOutput(_ output: AVCaptureVideoDataOutput,
                           didOutput sampleBuffer: CMSampleBuffer,
                           from connection: AVCaptureConnection) {
            guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

            let request = VNDetectFaceLandmarksRequest { [weak self] req, _ in
                guard let self,
                      let faces = req.results as? [VNFaceObservation],
                      let face = faces.first,
                      let landmarks = face.landmarks,
                      let outer = landmarks.outerLips else { return }

                DispatchQueue.main.async {
                    self.drawMouthOverlay(outer, boundingBox: face.boundingBox)
                }
            }
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .leftMirrored)
            try? handler.perform([request])
        }

        private func drawMouthOverlay(_ region: VNFaceLandmarkRegion2D, boundingBox: CGRect) {
            previewLayer?.sublayers?
                .filter { $0.name == "mouth" }
                .forEach { $0.removeFromSuperlayer() }

            guard let preview = previewLayer else { return }
            let size = preview.bounds.size

            let path = UIBezierPath()
            let points = region.normalizedPoints
            for (i, p) in points.enumerated() {
                let rectX = boundingBox.origin.x * size.width
                let rectY = (1 - boundingBox.origin.y - boundingBox.height) * size.height
                let rectW = boundingBox.width * size.width
                let rectH = boundingBox.height * size.height
                let x = rectX + CGFloat(p.x) * rectW
                let y = rectY + (1 - CGFloat(p.y)) * rectH
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            path.close()

            let layer = CAShapeLayer()
            layer.name = "mouth"
            layer.path = path.cgPath
            layer.strokeColor = UIColor.systemCyan.cgColor
            layer.fillColor = UIColor.clear.cgColor
            layer.lineWidth = 2
            preview.addSublayer(layer)
        }
    }
}
