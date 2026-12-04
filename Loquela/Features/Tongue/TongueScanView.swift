import SwiftUI
import AVFoundation
import Vision

/// Aperçu caméra + détection des contours de la bouche via Vision.
/// Multiplateforme : UIViewRepresentable (iOS) / NSViewRepresentable (macOS).
/// Aucune image ne quitte l'appareil.
#if os(iOS)
struct TongueScanView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        installCaptureiOS(into: view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if let preview = uiView.layer.sublayers?.first(where: { $0.name == "preview" }) {
            preview.frame = uiView.bounds
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: TongueScanCoordinator) {
        coordinator.session?.stopRunning()
    }

    func makeCoordinator() -> TongueScanCoordinator { TongueScanCoordinator() }

    private func installCaptureiOS(into view: UIView) {
        let session = AVCaptureSession()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }

        session.addInput(input)
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        preview.name = "preview"
        view.layer.addSublayer(preview)
        startOutput(session: session, preview: preview)
    }
}
#else
struct TongueScanView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        installCaptureMac(into: view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let preview = nsView.layer?.sublayers?.first(where: { $0.name == "preview" }) {
            preview.frame = nsView.bounds
        }
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: TongueScanCoordinator) {
        coordinator.session?.stopRunning()
    }

    func makeCoordinator() -> TongueScanCoordinator { TongueScanCoordinator() }

    private func installCaptureMac(into view: NSView) {
        let session = AVCaptureSession()
        session.sessionPreset = .high

        let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(for: .video)
        guard let device, let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }

        session.addInput(input)
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.layer?.bounds ?? .zero
        preview.name = "preview"
        view.layer?.addSublayer(preview)
        startOutput(session: session, preview: preview)
    }
}
#endif

// MARK: - Sortie vidéo + détection Vision (partagées iOS/macOS)

private func startOutput(session: AVCaptureSession, preview: AVCaptureVideoPreviewLayer) {
    let output = AVCaptureVideoDataOutput()
    output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
    output.setSampleBufferDelegate(TongueScanCoordinator.shared, queue: DispatchQueue(label: "tongue.scan"))
    if session.canAddOutput(output) { session.addOutput(output) }

    TongueScanCoordinator.shared.previewLayer = preview
    TongueScanCoordinator.shared.session = session
    DispatchQueue.global(qos: .userInitiated).async { session.startRunning() }
}

final class TongueScanCoordinator: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    static let shared = TongueScanCoordinator()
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
        #if os(iOS)
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .leftMirrored)
        #else
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer)
        #endif
        try? handler.perform([request])
    }

    private func drawMouthOverlay(_ region: VNFaceLandmarkRegion2D, boundingBox: CGRect) {
        previewLayer?.sublayers?
            .filter { $0.name == "mouth" }
            .forEach { $0.removeFromSuperlayer() }

        guard let preview = previewLayer else { return }
        let size = preview.bounds.size

        let path = CGMutablePath()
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
        path.closeSubpath()

        let layer = CAShapeLayer()
        layer.name = "mouth"
        layer.path = path
        layer.strokeColor = CGColor(red: 0.36, green: 0.78, blue: 1.0, alpha: 1)
        layer.fillColor = CGColor(red: 0, green: 0, blue: 0, alpha: 0)
        layer.lineWidth = 2
        preview.addSublayer(layer)
    }
}
