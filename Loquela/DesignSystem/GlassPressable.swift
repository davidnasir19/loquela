import SwiftUI

/// Bouton « verre pressable » : réagit comme le verre système
/// (scale au toucher + haptique + `.interactive()` sur iOS 26).
struct GlassPressable<Label: View>: View {
    var tint: Color? = nil
    var kind: GlassKind = .regular
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    @State private var pressed = false

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            label()
                .scaleEffect(pressed ? 0.94 : 1)
                .animation(.spring(response: 0.28, dampingFraction: 0.55), value: pressed)
        }
        .buttonStyle(.plain)
        .onLongPressGesture(minimumDuration: .infinity, pressing: { pressing in
            withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) { pressed = pressing }
        }, perform: {})
        .modifier(GlassInteractive(kind: kind, tint: tint))
    }
}

private struct GlassInteractive: ViewModifier {
    let kind: GlassKind
    let tint: Color?

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            switch (kind, tint) {
            case (.regular, nil):
                content.glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
            case (.clear, nil):
                content.glassEffect(.clear.interactive(), in: .rect(cornerRadius: 24))
            case (_, .some(let tint)):
                content.glassEffect(.regular.tint(tint).interactive(), in: .rect(cornerRadius: 24))
            }
        } else {
            content.glass(kind, in: .rect(cornerRadius: 24))
        }
    }
}
