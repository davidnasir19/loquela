import SwiftUI

/// Anneau de score animé, utilisé pour la sévérité et les objectifs.
struct ScoreRing: View {
    let value: Double          // 0...100
    var lineWidth: CGFloat = 14
    var size: CGFloat = 140

    @State private var animated: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.08), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: animated / 100)
                .stroke(
                    AngularGradient(colors: [Color.severity(value).opacity(0.5), Color.severity(value)],
                                    center: .center, startAngle: .degrees(-90), endAngle: .degrees(270)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: Color.severity(value).opacity(0.6), radius: 8)

            VStack(spacing: 2) {
                Text("\(Int(animated))")
                    .font(.system(size: size * 0.28, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .monospacedDigit()
                Text("score")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.spring(response: 1.2, dampingFraction: 0.85)) {
                animated = value
            }
        }
        .onChange(of: value) { _, newValue in
            withAnimation(.spring(response: 1.0, dampingFraction: 0.85)) {
                animated = newValue
            }
        }
    }
}
