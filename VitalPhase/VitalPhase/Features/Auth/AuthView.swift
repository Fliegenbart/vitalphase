import AuthenticationServices
import SwiftUI

struct AuthView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.vitalAccent)
                        Text("VitalPhase")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("Native iPhone-Begleitung fuer Menopause, Ernaehrung und taegliche Muster.")
                            .foregroundStyle(.secondary)
                    }

                    VitalCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Anmelden")
                                .font(.headline)
                            TextField("E-Mail fuer Magic Link", text: $store.authEmail)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .autocorrectionDisabled()
                                .padding()
                                .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                            Button {
                                Task { await store.sendMagicLink() }
                            } label: {
                                Label("Mit E-Mail fortfahren", systemImage: "envelope")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.vitalAccent)

                            AppleSignInActionButton {
                                Task { await store.signInWithApple() }
                            }
                            .frame(height: 52)
                        }
                    }

                    VitalCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("V1 Fokus")
                                .font(.headline)
                            Label("Heute-Dashboard mit Kalorien, Knochen-Score und Phyto-Tracking", systemImage: "chart.pie")
                            Label("Essenslog mit lokaler Datenbank und OpenFoodFacts Suche", systemImage: "magnifyingglass")
                            Label("Symptomtracking, Profileinstellungen und taegliche Reminders", systemImage: "bell")
                        }
                        .font(.subheadline)
                    }
                }
                .padding(20)
            }
            .background(Color.vitalBackground.ignoresSafeArea())
        }
    }
}

private struct AppleSignInActionButton: UIViewRepresentable {
    let action: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: .signIn, style: .black)
        button.cornerRadius = 12
        button.addTarget(context.coordinator, action: #selector(Coordinator.didTap), for: .touchUpInside)
        return button
    }

    func updateUIView(_ uiView: ASAuthorizationAppleIDButton, context: Context) {
    }

    final class Coordinator: NSObject {
        private let action: () -> Void

        init(action: @escaping () -> Void) {
            self.action = action
        }

        @objc
        func didTap() {
            action()
        }
    }
}
