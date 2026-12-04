import SwiftUI

/// Coupe sagittale animée de la bouche : palais, dents, langue.
/// La langue est une courbe dont les points de contrôle (apex, dorsum,
/// racine) se déplacent en douceur vers la position cible du phonème.
/// Les positions viennent de `PhonemeTarget` (v1 heuristique orthophonique ;
/// remplacable plus tard par des poses captées via Vision + contour langue).
struct SagittalTongueView: View {
    var target: PhonemeTarget
    var isMirrorOfUser = false

    @State private var rendered: PhonemeTarget = .rest
    @State private var tongueWobble: Double = 0

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    drawScene(ctx: &ctx, size: size, t: t)
                }
            }
        }
        .onAppear { animate(to: target) }
        .onChange(of: target) { _, newTarget in animate(to: newTarget) }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                tongueWobble = 1
            }
        }
    }

    private func animate(to newTarget: PhonemeTarget) {
        withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
            rendered = newTarget
        }
    }

    // MARK: - Dessin

    private func drawScene(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height

        // Palette du phonème courant
        let tint = rendered.tint

        // Fond buccal
        let cavity = Path(CGRect(x: w * 0.1, y: h * 0.25, width: w * 0.8, height: h * 0.6))
        ctx.fill(cavity, with: .color(.black.opacity(0.35)))

        // Palais (arc supérieur)
        var palate = Path()
        palate.move(to: CGPoint(x: w * 0.12, y: h * 0.62))
        palate.addCurve(
            to: CGPoint(x: w * 0.85, y: h * 0.55),
            control1: CGPoint(x: w * 0.25, y: h * 0.16),
            control2: CGPoint(x: w * 0.66, y: h * 0.14))
        ctx.stroke(palate, with: .color(.white.opacity(0.55)), style: StrokeStyle(lineWidth: 5, lineCap: .round))

        // Dents (avant = gauche)
        let teethRect = CGRect(x: w * 0.08, y: h * 0.5, width: w * 0.05, height: h * 0.16)
        ctx.fill(Path(roundedRect: teethRect, cornerRadius: 4), with: .color(.white.opacity(0.9)))

        // Pharynx (paroi droite)
        ctx.stroke(Path(CGRect(x: w * 0.88, y: h * 0.3, width: 2, height: h * 0.45)),
                   with: .color(.white.opacity(0.35)), lineWidth: 4)

        // Voile du palais (velum) : s'abaisse pour les nasales
        let velumDrop = (1 - rendered.velum) * h * 0.22
        var velum = Path()
        velum.move(to: CGPoint(x: w * 0.72, y: h * 0.42))
        velum.addQuadCurve(
            to: CGPoint(x: w * 0.86, y: h * 0.44 + velumDrop),
            control: CGPoint(x: w * 0.80, y: h * 0.30 + velumDrop * 0.5))
        ctx.stroke(velum, with: .color(tint.opacity(0.8)), style: StrokeStyle(lineWidth: 5, lineCap: .round))

        // Langue : courbe passant par racine → dorsum → apex avec micro-mouvement
        let jitter = isMirrorOfUser ? sin(t * 5) * 0.012 + tongueWobble * 0.0 : 0
        let apex = point(rendered.apex, size: size, jitter: jitter)
        let dorsum = point(rendered.dorsum, size: size, jitter: jitter * 0.5)
        let root = point(rendered.root, size: size, jitter: jitter * 0.3)

        var tongue = Path()
        tongue.move(to: CGPoint(x: w * 0.10, y: h * 0.80))
        tongue.addCurve(
            to: apex,
            control1: CGPoint(x: root.x - w * 0.06, y: root.y + h * 0.16),
            control2: CGPoint(x: dorsum.x - w * 0.04, y: dorsum.y + h * 0.14))
        tongue.addLine(to: CGPoint(x: apex.x, y: h * 0.82))
        tongue.addLine(to: CGPoint(x: w * 0.10, y: h * 0.86))
        tongue.closeSubpath()

        ctx.fill(tongue, with: .linearGradient(
            Gradient(colors: [tint.opacity(0.95), tint.opacity(0.45)]),
            startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h)))
        ctx.stroke(tongue, with: .color(.white.opacity(0.5)), lineWidth: 2)

        // Marqueurs des points clés
        drawMarker(ctx: &ctx, at: apex, label: "pointe", color: tint)
        drawMarker(ctx: &ctx, at: dorsum, label: "dos", color: tint.opacity(0.7))
        drawMarker(ctx: &ctx, at: root, label: "racine", color: tint.opacity(0.5))
    }

    private func point(_ normalized: CGPoint, size: CGSize, jitter: Double) -> CGPoint {
        CGPoint(x: size.width * (normalized.x + CGFloat(jitter)),
                y: size.height * normalized.y)
    }

    private func drawMarker(ctx: inout GraphicsContext, at p: CGPoint, label: String, color: Color) {
        let dot = Path(ellipseIn: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10))
        ctx.fill(dot, with: .color(.white))
        ctx.fill(dot, with: .color(color))
        ctx.draw(Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white.opacity(0.9)),
                 at: CGPoint(x: p.x, y: p.y - 14))
    }
}

#Preview {
    SagittalTongueView(target: PhonemeTarget.all[1])
        .frame(height: 260)
        .padding()
        .background(Color.black)
}
