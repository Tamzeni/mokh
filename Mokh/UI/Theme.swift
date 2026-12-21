import SwiftUI

/// Shared look. Games use these instead of inventing their own styles.
enum Theme {
    static let corner: CGFloat = 18
    static let good = Color(red: 0.18, green: 0.72, blue: 0.45)
    static let bad = Color(red: 0.92, green: 0.30, blue: 0.30)
    static let card = Color(.secondarySystemGroupedBackground)
    static let background = Color(.systemGroupedBackground)

    /// Distinct colours for stimuli (colour-blind friendlier set). Index with `% count`.
    static let palette: [Color] = [
        Color(red: 0.90, green: 0.30, blue: 0.38), // red
        Color(red: 0.20, green: 0.60, blue: 0.90), // blue
        Color(red: 0.96, green: 0.72, blue: 0.13), // yellow
        Color(red: 0.18, green: 0.72, blue: 0.45), // green
        Color(red: 0.62, green: 0.38, blue: 0.88), // purple
        Color(red: 0.96, green: 0.55, blue: 0.13), // orange
    ]
    static let paletteNames = ["RED", "BLUE", "YELLOW", "GREEN", "PURPLE", "ORANGE"]

    /// SF Symbols used as neutral stimuli shapes.
    static let shapes = ["circle.fill", "square.fill", "triangle.fill", "diamond.fill",
                         "star.fill", "hexagon.fill", "heart.fill", "pentagon.fill",
                         "seal.fill", "capsule.fill", "cross.fill", "moon.fill"]

    static func title(_ size: CGFloat = 28) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func body(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func number(_ size: CGFloat = 34) -> Font { .system(size: size, weight: .heavy, design: .rounded).monospacedDigit() }
}

extension Color {
    /// Lighter and darker steps of a colour, for gradients and depth.
    var lit: Color { mix(with: .white, by: 0.24) }
    var deep: Color { mix(with: .black, by: 0.18) }
}

extension Theme {
    /// Top-left light to bottom-right dark: the standard fill for anything that should look solid.
    static func gradient(_ c: Color) -> LinearGradient {
        LinearGradient(colors: [c.lit, c.deep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var shape: RoundedRectangle { RoundedRectangle(cornerRadius: corner, style: .continuous) }
}

/// Screen background: the plain grouped colour with two soft washes of the tint.
/// Radial gradients, not blurs, so it costs nothing while a game runs at 60 fps.
struct Backdrop: View {
    var tint: Color = .accentColor
    var body: some View {
        ZStack {
            Theme.background
            RadialGradient(colors: [tint.opacity(0.26), .clear], center: .topLeading, startRadius: 0, endRadius: 440)
            RadialGradient(colors: [tint.lit.opacity(0.18), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 520)
        }
        .ignoresSafeArea()
    }
}

/// Big answer button used by most games: a gradient face on a darker lip that it presses into.
struct ChoiceButtonStyle: ButtonStyle {
    var tint: Color = .accentColor
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .font(Theme.title(22))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Theme.gradient(tint), in: Theme.shape)
            .overlay(Theme.shape.strokeBorder(.white.opacity(0.22), lineWidth: 1))
            .offset(y: down ? 4 : 0)
            .background(tint.deep.mix(with: .black, by: 0.2), in: Theme.shape.offset(y: 4))
            .padding(.bottom, 4)
            .shadow(color: tint.opacity(down ? 0.1 : 0.3), radius: down ? 2 : 8, y: down ? 1 : 5)
            .animation(.snappy(duration: 0.1), value: down)
    }
}

/// Rounded card background with a hairline edge and a soft drop shadow.
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            // The shadow sits on the background shape only: on the whole card it made the
            // text and charts inside render offscreen on every scroll frame.
            .background(Theme.shape.fill(Theme.card).shadow(color: .black.opacity(0.07), radius: 10, y: 4))
            .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
}
