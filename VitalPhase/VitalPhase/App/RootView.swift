import SwiftUI

struct RootView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        ZStack(alignment: .top) {
            VitalAppBackground()
                .ignoresSafeArea()

            if store.session == nil {
                AuthView(store: store)
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
            } else {
                MainTabView(store: store)
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
            }

            if let errorMessage = store.errorMessage {
                MessageBanner(text: errorMessage, tint: .red) {
                    store.dismissMessages()
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            } else if let statusMessage = store.statusMessage {
                MessageBanner(text: statusMessage, tint: .green) {
                    store.dismissMessages()
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.28), value: store.session != nil)
        .animation(.snappy(duration: 0.22), value: store.errorMessage != nil || store.statusMessage != nil)
        .task {
            await store.bootstrap()
        }
        .onOpenURL { url in
            Task {
                await store.handleIncomingURL(url)
            }
        }
        .sheet(isPresented: $store.paywallPresented) {
            PremiumView(store: store)
        }
        .tint(.vitalPrimary)
    }
}

private struct MainTabView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        TabView(selection: $store.selectedTab) {
            DashboardView(store: store)
                .tabItem { Label("Heute", systemImage: "house") }
                .tag(AppTab.today)

            FoodLogView(store: store)
                .tabItem { Label("Essen", systemImage: "fork.knife") }
                .tag(AppTab.food)

            TrackingView(store: store)
                .tabItem { Label("Verlauf", systemImage: "waveform.path.ecg") }
                .tag(AppTab.tracking)

            ProfileView(store: store)
                .tabItem { Label("Profil", systemImage: "person") }
                .tag(AppTab.profile)
        }
        .tint(.vitalAccent)
    }
}
