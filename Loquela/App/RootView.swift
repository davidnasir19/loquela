import SwiftUI

/// Racine : onboarding la première fois, puis onglets.
struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        if store.profile.hasCompletedOnboarding {
            MainTabView()
        } else {
            OnboardingView { name, goal in
                store.completeOnboarding(name: name)
                store.profile.dailyGoalMinutes = goal
                Haptics.success()
            }
        }
    }
}

/// Barre d'onglets personnalisée en Liquid Glass : les pastilles fusionnent
/// dans un `GlassEffectContainer` et la sélection glisse d'un onglet à
/// l'autre (morphing matched-geometry sur iOS 26).
struct MainTabView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case home, scan, coach, tongue, progress
        var id: String { rawValue }

        var title: String {
            switch self {
            case .home: return "Accueil"
            case .scan: return "Scan"
            case .coach: return "Coach"
            case .tongue: return "Langue"
            case .progress: return "Progrès"
            }
        }

        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .scan: return "waveform.badge.magnifyingglass"
            case .coach: return "figure.mind.and.body"
            case .tongue: return "face.smiling"
            case .progress: return "chart.line.uptrend.xyaxis"
            }
        }
    }

    @State private var selection: Tab = .home
    @Namespace private var glassNS

    var body: some View {
        ZStack(alignment: .bottom) {
            NavigationStack {
                Group {
                    switch selection {
                    case .home: HomeView()
                    case .scan: DiagnosticView()
                    case .coach: CoachHomeView()
                    case .tongue: TongueCoachView()
                    case .progress: ProgressHomeView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            tabBar
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private var tabBar: some View {
        HStack(spacing: 6) {
            ForEach(Tab.allCases) { tab in
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                        if selection == tab {
                            Text(tab.title)
                                .font(.caption2.weight(.medium))
                                .transition(.opacity.combined(with: .scale(scale: 0.8)))
                        }
                    }
                    .foregroundStyle(selection == tab ? Color.white : Color.white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if selection == tab {
                            Capsule()
                                .fill(Theme.calmGradient.opacity(0.9))
                                .matchedGeometryEffect(id: "tabSelection", in: glassNS)
                                .shadow(color: Theme.accent2.opacity(0.5), radius: 8)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .glass(.regular, in: .rect(cornerRadius: 30))
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selection)
    }
}
