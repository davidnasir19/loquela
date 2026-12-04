import SwiftUI

/// Écran d'entrée : le logo « verre liquide » se forme — une goutte de voix
/// monte, ondule, puis se stabilise en halo autour du nom de l'app.
struct SplashView: View {
    @State private var dropProgress: Double = 0
    @State private var wavePhase: Double = 0
    @State private var titleOpacity: Double = 0
    @State private var glowScale: Double = 0.4

    var body: some View {
        ZStack {
            AmbientBackground(intensity: 1.4)

            VStack(spacing: 28) {
                ZStack {
                    Circle()
                        .fill(Theme.heroGradient)
                        .frame(width: 180, height: 180)
                        .blur(radius: 40)
                        .opacity(0.7 * dropProgress)
                        .scaleEffect(glowScale)

                    VoiceBlob(progress: dropProgress, phase: wavePhase)
                        .fill(Theme.heroGradient)
                        .frame(width: 120, height: 120)
                        .shadow(color: Theme.accent.opacity(0.6), radius: 24)

                    WaveformBars(amplitude: dropProgress, phase: wavePhase)
                        .frame(width: 70, height: 60)
                }
                .onAppear {
                    withAnimation(.easeOut(duration: 1.0)) { dropProgress = 1 }
                    withAnimation(.spring(response: 1.2, dampingFraction: 0.5).delay(0.3)) {
                        glowScale = 1
                    }
                    withAnimation(.easeInOut(duration: 1.4).delay(0.2)) {
                        titleOpacity = 1
                    }
                }

                VStack(spacing: 6) {
                    Text("Loquela")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.heroGradient)
                    Text("Ta voix, libérée")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .opacity(titleOpacity)
                .offset(y: titleOpacity == 1 ? 0 : 14)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                wavePhase = 1
            }
        }
    }
}

/// Blob organique : contour animé par harmoniques sinusoïdales.
struct VoiceBlob: Shape {
    var progress: Double
    var phase: Double

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let baseRadius = min(rect.width, rect.height) / 2 * progress
        var path = Path()
        var first = true
        for angle in stride(from: 0.0, through: 360.0, by: 6.0) {
            let rad = angle * .pi / 180
            let wobble = sin(3 * rad + phase * 6) * 0.06 + sin(5 * rad - phase * 4) * 0.04
            let r = baseRadius * (1 + wobble)
            let p = CGPoint(x: center.x + cos(rad) * r, y: center.y + sin(rad) * r)
            if first {
                path.move(to: p)
                first = false
            } else {
                path.addLine(to: p)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// Petites barres d'onde animées au centre du blob.
struct WaveformBars: View {
    var amplitude: Double
    var phase: Double

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<5, id: \.self) { i in
                Capsule()
                    .fill(.white.opacity(0.95))
                    .frame(width: 5, height: max(6, barHeight(index: i)))
                    .animation(.easeInOut(duration: 0.5 + Double(i) * 0.07).repeatForever(autoreverses: true),
                               value: phase)
            }
        }
    }

    private func barHeight(index: Int) -> CGFloat {
        let base: [CGFloat] = [0.5, 0.85, 1.0, 0.85, 0.5]
        return base[index] * 60 * amplitude
    }
}
