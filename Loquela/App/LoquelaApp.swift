import SwiftUI

@main
struct LoquelaApp: App {
    @StateObject private var store = AppStore()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environmentObject(store)

                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .preferredColorScheme(.dark)
            #if os(macOS)
            .frame(width: 420, height: 800)
            #endif
            .task {
                try? await Task.sleep(nanoseconds: 2_400_000_000)
                withAnimation(.spring(response: 0.7, dampingFraction: 0.9)) {
                    showSplash = false
                }
            }
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}
