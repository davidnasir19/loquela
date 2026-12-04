import SwiftUI
import UIKit

/// Fond de scène animé : blobs de lumière lents qui donnent vie aux reflets
/// du verre posé dessus. Le verre reste dans la couche de contrôles (HIG).
struct AmbientBackground: View {
    var intensity: Double = 1.0

    var body: some View {
        ZStack {
            Theme.sceneBase.ignoresSafeArea()

            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let blobs = blobLayers(size: size, t: t)
                    for blob in blobs {
                        ctx.fill(blob.path, with: .radialGradient(
                            Gradient(colors: [blob.color.opacity(0.55 * intensity), .clear]),
                            center: blob.center, startRadius: 0, endRadius: blob.radius))
                    }
                }
                .blur(radius: 40)
                .ignoresSafeArea()
            }
        }
    }

    private struct Blob {
        let center: CGPoint
        let radius: CGFloat
        let color: Color
        let path: Path
    }

    private func blobLayers(size: CGSize, t: TimeInterval) -> [Blob] {
        func orbit(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ speed: Double, _ phase: Double) -> CGPoint {
            CGPoint(x: cx + CGFloat(sin(t * speed + phase)) * rx,
                    y: cy + CGFloat(cos(t * speed * 0.8 + phase)) * ry)
        }

        let specs: [(Color, CGPoint, CGFloat)] = [
            (Theme.accent,  orbit(size.width * 0.30, size.height * 0.25, 60, 90, 0.13, 0), size.width * 0.55),
            (Theme.accent2, orbit(size.width * 0.75, size.height * 0.45, 80, 60, 0.10, 2.1), size.width * 0.60),
            (Theme.accent3, orbit(size.width * 0.45, size.height * 0.80, 70, 70, 0.08, 4.2), size.width * 0.50),
        ]

        return specs.map { color, center, radius in
            let path = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                              width: radius * 2, height: radius * 2))
            return Blob(center: center, radius: radius, color: color, path: path)
        }
    }
}
