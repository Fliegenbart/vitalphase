import SwiftUI

extension Color {
    static let vitalCanvas = Color(red: 250.0 / 255.0, green: 249.0 / 255.0, blue: 245.0 / 255.0)
    static let vitalCanvasAlt = Color(red: 244.0 / 255.0, green: 244.0 / 255.0, blue: 240.0 / 255.0)
    static let vitalSurface = Color.white
    static let vitalSurfaceLow = Color(red: 239.0 / 255.0, green: 238.0 / 255.0, blue: 234.0 / 255.0)
    static let vitalSurfaceHigh = Color(red: 233.0 / 255.0, green: 232.0 / 255.0, blue: 228.0 / 255.0)
    static let vitalSurfaceHighest = Color(red: 227.0 / 255.0, green: 226.0 / 255.0, blue: 223.0 / 255.0)
    static let vitalPrimary = Color(red: 71.0 / 255.0, green: 101.0 / 255.0, blue: 77.0 / 255.0)
    static let vitalPrimaryContainer = Color(red: 138.0 / 255.0, green: 171.0 / 255.0, blue: 142.0 / 255.0)
    static let vitalSecondary = Color(red: 86.0 / 255.0, green: 99.0 / 255.0, blue: 66.0 / 255.0)
    static let vitalSecondaryContainer = Color(red: 215.0 / 255.0, green: 229.0 / 255.0, blue: 187.0 / 255.0)
    static let vitalWarm = Color(red: 192.0 / 255.0, green: 78.0 / 255.0, blue: 72.0 / 255.0)
    static let vitalSage = vitalSecondary
    static let vitalAccent = vitalPrimary
    static let vitalGold = vitalPrimaryContainer
    static let vitalBackground = vitalCanvas
}

enum VitalFontFamily {
    static let body = "Inter-Regular"
    static let display = "PublicSans-Thin"
}

extension Font {
    static func vitalBody(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        Font.custom(VitalFontFamily.body, size: size, relativeTo: textStyle).weight(weight)
    }

    static func vitalDisplay(_ size: CGFloat, weight: Font.Weight = .semibold, relativeTo textStyle: Font.TextStyle = .title2) -> Font {
        Font.custom(VitalFontFamily.display, size: size, relativeTo: textStyle).weight(weight)
    }

    static func vitalLabel(_ size: CGFloat, weight: Font.Weight = .semibold, relativeTo textStyle: Font.TextStyle = .caption) -> Font {
        Font.custom(VitalFontFamily.body, size: size, relativeTo: textStyle).weight(weight)
    }
}

struct VitalAppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.vitalCanvas, Color.vitalCanvasAlt],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.vitalPrimary.opacity(0.08))
                .frame(width: 320, height: 320)
                .blur(radius: 70)
                .offset(x: -140, y: -240)

            Circle()
                .fill(Color.vitalPrimaryContainer.opacity(0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: 150, y: -40)

            Circle()
                .fill(Color.vitalSecondaryContainer.opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 80)
                .offset(x: 110, y: 480)
        }
    }
}

struct VitalCard<Content: View>: View {
    var backgroundColor: Color = .vitalSurface
    var cornerRadius: CGFloat = 24
    var padding: CGFloat = 18
    var strokeOpacity: Double = 0.04
    var shadowOpacity: Double = 0.04
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.black.opacity(strokeOpacity), lineWidth: 1)
            )
            .shadow(color: onSurfaceShadow.opacity(shadowOpacity), radius: 16, y: 6)
    }

    private var onSurfaceShadow: Color {
        Color(red: 5.0 / 255.0, green: 52.0 / 255.0, blue: 92.0 / 255.0)
    }
}

struct VitalGlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 24
    var padding: CGFloat = 18
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.16))
                    .blendMode(.overlay)
            )
    }
}

struct VitalSectionHeader: View {
    let eyebrow: String
    let title: String
    let detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(.vitalLabel(11, weight: .bold))
                .kerning(1.2)
                .foregroundStyle(Color.vitalSecondary.opacity(0.8))
            Text(title)
                .font(.vitalDisplay(24, weight: .semibold, relativeTo: .title2))
                .foregroundStyle(.primary)
            if let detail {
                Text(detail)
                    .font(.vitalBody(15, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct VitalSelectorPill: View {
    let title: String
    let symbol: String?
    let subtitle: String?
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
            }
            VStack(alignment: .leading, spacing: subtitle == nil ? 0 : 2) {
                Text(title)
                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                if let subtitle {
                    Text(subtitle)
                        .font(.vitalLabel(12, relativeTo: .caption))
                        .foregroundStyle(isSelected ? Color.vitalPrimary.opacity(0.8) : .secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(isSelected ? Color.vitalPrimary : .primary)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSelected ? Color.vitalPrimary.opacity(0.12) : Color.vitalSurfaceLow, in: Capsule())
        .overlay(
            Capsule(style: .continuous)
                .stroke(isSelected ? Color.vitalPrimary.opacity(0.18) : Color.black.opacity(0.03), lineWidth: 1)
        )
        .animation(.snappy(duration: 0.25), value: isSelected)
    }
}

struct VitalPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [Color.vitalPrimary, Color.vitalPrimaryContainer],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .shadow(color: Color.vitalPrimary.opacity(configuration.isPressed ? 0.10 : 0.14), radius: 14, y: 6)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct VitalSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Color.vitalPrimary)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(Color.vitalSurfaceLow, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.vitalPrimary.opacity(0.12), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct ProgressRing: View {
    let value: Double
    let maximum: Double
    let lineWidth: CGFloat
    let tint: Color
    let label: String

    var progress: Double {
        guard maximum > 0 else { return 0 }
        return min(max(value / maximum, 0), 1)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.vitalSurfaceHigh, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    LinearGradient(
                        colors: [tint, tint.opacity(0.72)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(Int(value.rounded()))")
                    .font(.vitalDisplay(24, weight: .bold, relativeTo: .title2))
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.vitalLabel(11, relativeTo: .caption))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 118, height: 118)
        .animation(.easeOut(duration: 0.35), value: progress)
    }
}

struct NutrientBar: View {
    let title: String
    let symbol: String
    let value: Double
    let maximum: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: symbol)
                    .font(.vitalLabel(11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(value.rounded())) / \(Int(maximum.rounded()))")
                    .font(.vitalLabel(11, weight: .bold))
                    .foregroundStyle(.primary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.vitalSurfaceHigh)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [tint, tint.opacity(0.72)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: proxy.size.width * min(maximum == 0 ? 0 : value / maximum, 1))
                }
            }
            .frame(height: 8)
        }
        .animation(.easeOut(duration: 0.35), value: value)
    }
}

struct MessageBanner: View {
    let text: String
    let tint: Color
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(tint)
                .frame(width: 10, height: 10)
            Text(text)
                .font(.vitalBody(14, relativeTo: .footnote))
                .foregroundStyle(.primary)
            Spacer()
            Button("OK", action: dismiss)
                .font(.vitalBody(14, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Color.vitalPrimary)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
