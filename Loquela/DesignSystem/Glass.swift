import SwiftUI

/// Compatibilité Liquid Glass : sur iOS 26+ on utilise le vrai matériau
/// (`glassEffect`), sinon un repli en `Material` iOS 15+.
/// Source des API : liquidglassdesign.com/blog/swiftui-liquid-glass
extension View {
    @ViewBuilder
    func glass(_ glassKind: GlassKind = .regular) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            switch glassKind {
            case .regular: self.glassEffect(.regular, in: .rect(cornerRadius: 24))
            case .clear:   self.glassEffect(.clear, in: .rect(cornerRadius: 24))
            }
        } else {
            self.background(fallbackMaterial(glassKind), in: .rect(cornerRadius: 24))
        }
    }

    @ViewBuilder
    func glass<S: Shape>(_ glassKind: GlassKind, in shape: S) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            switch glassKind {
            case .regular: self.glassEffect(.regular, in: shape)
            case .clear:   self.glassEffect(.clear, in: shape)
            }
        } else {
            self.background(fallbackMaterial(glassKind), in: shape)
        }
    }

    private func fallbackMaterial(_ kind: GlassKind) -> Material {
        switch kind {
        case .regular: return .regularMaterial
        case .clear:   return .ultraThinMaterial
        }
    }

    @ViewBuilder
    func glassButtonStyleIfAvailable() -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    func glassProminentButtonStyleIfAvailable() -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }
}

enum GlassKind {
    case regular
    case clear
}
