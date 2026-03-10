import SwiftUI

extension Color {
    static let vitalAccent = Color(red: 180 / 255, green: 83 / 255, blue: 9 / 255)
    static let vitalGold = Color(red: 217 / 255, green: 119 / 255, blue: 6 / 255)
    static let vitalWarm = Color(red: 220 / 255, green: 38 / 255, blue: 38 / 255)
    static let vitalSage = Color(red: 77 / 255, green: 124 / 255, blue: 15 / 255)
    static let vitalBackground = Color(red: 255 / 255, green: 253 / 255, blue: 247 / 255)
    static let vitalSurface = Color.white
}

struct VitalCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, y: 3)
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
                .stroke(Color.black.opacity(0.06), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            Circle()
                .trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(Int(value.rounded()))")
                    .font(.title2.bold())
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 118, height: 118)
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
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(value.rounded())) / \(Int(maximum.rounded()))")
                    .font(.caption.bold())
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.06))
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * min(maximum == 0 ? 0 : value / maximum, 1))
                }
            }
            .frame(height: 8)
        }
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
                .font(.footnote)
                .foregroundStyle(.primary)
            Spacer()
            Button("OK", action: dismiss)
                .font(.footnote.bold())
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
