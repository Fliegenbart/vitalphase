import SwiftUI

struct RootView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        ZStack(alignment: .top) {
            Color.vitalBackground.ignoresSafeArea()

            if store.session == nil {
                AuthView(store: store)
            } else {
                MainTabView(store: store)
            }

            if let errorMessage = store.errorMessage {
                MessageBanner(text: errorMessage, tint: .red) {
                    store.dismissMessages()
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            } else if let statusMessage = store.statusMessage {
                MessageBanner(text: statusMessage, tint: .green) {
                    store.dismissMessages()
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
        }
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
                .tabItem { Label("Tracking", systemImage: "waveform.path.ecg") }
                .tag(AppTab.tracking)

            ProfileView(store: store)
                .tabItem { Label("Profil", systemImage: "person") }
                .tag(AppTab.profile)
        }
        .tint(.vitalAccent)
    }
}
