import SwiftUI
import UIKit

extension Color {
    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    /// Strava-family orange, the single brand accent.
    static let hairpinOrange = Color(red: 252 / 255, green: 82 / 255, blue: 0)
    static let hairpinOrangeDeep = Color(red: 217 / 255, green: 62 / 255, blue: 0)

    static let appBackground = Color(
        light: UIColor(red: 0.969, green: 0.965, blue: 0.957, alpha: 1),
        dark: UIColor(red: 0.059, green: 0.063, blue: 0.075, alpha: 1))
    static let cardBackground = Color(
        light: .white,
        dark: UIColor(red: 0.102, green: 0.110, blue: 0.125, alpha: 1))
    static let ink = Color(
        light: UIColor(red: 0.126, green: 0.114, blue: 0.102, alpha: 1),
        dark: UIColor(red: 0.949, green: 0.945, blue: 0.937, alpha: 1))
    static let inkMuted = Color(
        light: UIColor(red: 0.431, green: 0.412, blue: 0.388, alpha: 1),
        dark: UIColor(red: 0.604, green: 0.588, blue: 0.561, alpha: 1))
    static let hairline = Color(
        light: UIColor(red: 0.910, green: 0.898, blue: 0.882, alpha: 1),
        dark: UIColor(red: 0.165, green: 0.173, blue: 0.192, alpha: 1))
}

extension LinearGradient {
    static let blaze = LinearGradient(
        colors: [Color.hairpinOrange, Color.hairpinOrangeDeep],
        startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// The brand glyph: a hairpin switchback road, drawn as a single stroked path.
/// Stroke it with `.stroke(style:)` using a fat lineWidth relative to the frame.
struct KarvaGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let inset = w * 0.18
        let left = rect.minX + inset
        let right = rect.maxX - inset
        let bottom = rect.maxY - h * 0.08
        let turnCenterY = rect.minY + h * 0.30
        let radius = (right - left) / 2
        p.move(to: CGPoint(x: left, y: bottom))
        p.addLine(to: CGPoint(x: left, y: turnCenterY))
        p.addArc(
            center: CGPoint(x: left + radius, y: turnCenterY),
            radius: radius,
            startAngle: .degrees(180),
            endAngle: .degrees(0),
            clockwise: false)
        p.addLine(to: CGPoint(x: right, y: bottom))
        return p
    }
}

/// Small brand lockup used in headers and share cards.
struct KarvaWordmark: View {
    var color: Color = .hairpinOrange
    var size: CGFloat = 16

    var body: some View {
        HStack(spacing: size * 0.45) {
            KarvaGlyph()
                .stroke(color, style: StrokeStyle(lineWidth: size * 0.28, lineCap: .round, lineJoin: .round))
                .frame(width: size, height: size)
            Text("KARVA")
                .font(.system(size: size * 0.82, weight: .heavy))
                .kerning(size * 0.16)
                .foregroundStyle(color)
        }
        .accessibilityLabel("Karva")
    }
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
}

/// A gentle scale-down on press for primary buttons, matching iOS's springy feel.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}
