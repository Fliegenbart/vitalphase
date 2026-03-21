import AuthenticationServices
import SwiftUI

struct AuthView: View {
    @Bindable var store: VitalPhaseStore

    private let featureColumns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    hero
                    loginCard
                    featuresCard
                    footer
                }
                .padding(20)
            }
            .background(VitalAppBackground().ignoresSafeArea())
            .safeAreaInset(edge: .top) {
                Color.clear.frame(height: 0)
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("VitalPhase")
                    .font(.vitalLabel(11, weight: .bold))
                    .kerning(1.6)
                    .foregroundStyle(Color.vitalPrimary)
                    .textCase(.uppercase)
                Text("Alles Wichtige im Blick.")
                    .font(.vitalDisplay(40, weight: .semibold, relativeTo: .largeTitle))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Text("Erfasse Essen, Symptome und Erinnerungen an einem Ort.")
                    .font(.vitalBody(18, relativeTo: .body))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 340, alignment: .leading)
            }

            HStack(spacing: 10) {
                Label("Heute", systemImage: "sun.max.fill")
                    .font(.vitalBody(14, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Color.vitalPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.vitalPrimary.opacity(0.12), in: Capsule())

                Text("Alles an einem Ort.")
                    .font(.vitalBody(14, relativeTo: .footnote))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var loginCard: some View {
        VitalGlassCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Anmelden")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)

                TextField("E-Mail-Adresse", text: $store.authEmail)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .font(.vitalBody(16, relativeTo: .body))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(Color.vitalSurfaceLow, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.vitalPrimary.opacity(0.08), lineWidth: 1)
                    )

                Button {
                    Task { await store.sendMagicLink() }
                } label: {
                    Label("Anmeldelink senden", systemImage: "arrow.forward")
                }
                .buttonStyle(VitalPrimaryButtonStyle())

                HStack(spacing: 12) {
                    Rectangle()
                        .fill(Color.black.opacity(0.08))
                        .frame(height: 1)
                    Text("oder")
                        .font(.vitalLabel(11, weight: .bold))
                        .kerning(1.2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Rectangle()
                        .fill(Color.black.opacity(0.08))
                        .frame(height: 1)
                }

                AppleSignInActionButton {
                    Task { await store.signInWithApple() }
                }
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
            }
        }
    }

    private var featuresCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Das macht VitalPhase fuer dich")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)

                LazyVGrid(columns: featureColumns, spacing: 12) {
                    AuthFeatureTile(
                        title: "Dein Tagesblick",
                        detail: "Kalorien, Knochen und pflanzliche Quellen auf einen Blick.",
                        systemImage: "chart.pie.fill",
                        tint: .vitalPrimary
                    )
                    AuthFeatureTile(
                        title: "Lebensmittel eintragen",
                        detail: "Finde passende Lebensmittel und speichere Mahlzeiten schnell ab.",
                        systemImage: "fork.knife",
                        tint: .vitalSecondary
                    )
                    AuthFeatureTile(
                        title: "Dein Check-in",
                        detail: "Hitzewallungen, Schlaf und Stimmung in wenigen Sekunden festhalten.",
                        systemImage: "waveform.path.ecg",
                        tint: .vitalWarm
                    )
                    AuthFeatureTile(
                        title: "Mehr Verlauf",
                        detail: "Sieh Muster ueber mehrere Tage und verstehe, was dir gut tut.",
                        systemImage: "sparkles",
                        tint: .vitalPrimaryContainer
                    )
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Mit deinem Konto bleiben deine Eintraege auf allen Geraeten verfuegbar.")
                .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(.primary)
            Text("Mit der Anmeldung akzeptierst du unsere Nutzungsbedingungen und Datenschutzhinweise.")
                .font(.vitalBody(14, relativeTo: .footnote))
                .foregroundStyle(.secondary)
        }
        .padding(.top, 2)
    }
}

private struct AuthFeatureTile: View {
    let title: String
    let detail: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(tint.opacity(0.14))
                Image(systemName: systemImage)
                    .font(.vitalBody(20, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(tint)
            }
            .frame(width: 44, height: 44)

            Text(title)
                .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(.primary)
            Text(detail)
                .font(.vitalLabel(12, relativeTo: .caption))
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, minHeight: 152, alignment: .leading)
        .padding(14)
        .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        )
    }
}

private struct AppleSignInActionButton: UIViewRepresentable {
    let action: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: .signIn, style: .black)
        button.cornerRadius = 16
        button.addTarget(context.coordinator, action: #selector(Coordinator.didTap), for: .touchUpInside)
        return button
    }

    func updateUIView(_ uiView: ASAuthorizationAppleIDButton, context: Context) {}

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
