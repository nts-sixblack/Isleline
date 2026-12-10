import SwiftUI

enum Ink {
    static let background = Color(red: 0.047, green: 0.071, blue: 0.086)
    static let panelTop = Color(red: 0.076, green: 0.119, blue: 0.130)
    static let surface = Color(red: 0.101, green: 0.150, blue: 0.169)
    static let edge = Color.white.opacity(0.105)
    static let primary = Color(red: 0.94, green: 0.97, blue: 0.97)
    static let secondary = Color(red: 0.66, green: 0.74, blue: 0.77)
    static let mint = Color(red: 0.60, green: 0.95, blue: 0.81)
    static let lilac = Color(red: 0.79, green: 0.75, blue: 1)
    static let amber = Color(red: 1, green: 0.83, blue: 0.59)
}

extension IslandPage {
    var tint: Color {
        switch self {
        case .today: Ink.mint
        case .audio: Ink.lilac
        case .focus: Ink.amber
        case .shelf: Ink.mint
        }
    }
}

struct IsleMark: View {
    var size: CGFloat = 34

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.29)
            .fill(LinearGradient(colors: [Ink.mint, Color(red: 0.30, green: 0.75, blue: 0.67)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Image("StatusGlyph")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.65, height: size * 0.58)
                    .foregroundStyle(Ink.background)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct IconButton: View {
    let symbol: String
    let label: String
    var size: CGFloat = 30
    var color: Color = Ink.secondary
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .semibold))
                .frame(width: size, height: size)
                .foregroundStyle(color)
        }
        .buttonStyle(TileButtonStyle())
        .help(label)
        .accessibilityLabel(Text(label))
    }
}

struct TileButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.white.opacity(configuration.isPressed ? 0.19 : filled ? 0.08 : 0.035),
                        in: RoundedRectangle(cornerRadius: 9))
            .contentShape(RoundedRectangle(cornerRadius: 9))
    }
}

struct ActionButton: View {
    let title: String
    let symbol: String
    var tint: Color = Ink.mint
    var prominent = false
    var action: () -> Void
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(height: 31)
                .foregroundStyle(prominent ? Ink.background : tint)
                .background(prominent ? tint : tint.opacity(0.11), in: RoundedRectangle(cornerRadius: 9))
                .opacity(enabled ? 1 : 0.48)
        }
        .buttonStyle(TileButtonStyle())
    }
}

struct Card<Content: View>: View {
    var tint: Color = Ink.mint
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 15)
                    .fill(LinearGradient(colors: [tint.opacity(0.089), Color.white.opacity(0.027)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .background(Ink.background.opacity(0.40), in: RoundedRectangle(cornerRadius: 15))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 15).strokeBorder(Ink.edge, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

struct MetricHeader: View {
    let symbol: String
    let title: String
    var tint: Color = Ink.mint

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(tint)
            .lineLimit(1)
    }
}

struct Meter: View {
    let fraction: Double
    var tint: Color = Ink.mint

    var body: some View {
        GeometryReader { layout in
            Capsule().fill(.white.opacity(0.09))
                .overlay(alignment: .leading) {
                    Capsule().fill(tint)
                        .frame(width: layout.size.width * min(1, max(0, fraction)))
                }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}
