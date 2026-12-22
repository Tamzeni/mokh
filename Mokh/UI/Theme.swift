import SwiftUI
import CoreText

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
    static let paletteNames = [String(localized: "RED"), String(localized: "BLUE"), String(localized: "YELLOW"),
                               String(localized: "GREEN"), String(localized: "PURPLE"), String(localized: "ORANGE")]
    /// Stable names of the same colours for accessibility identifiers: never localized.
    static let paletteIDs = ["red", "blue", "yellow", "green", "purple", "orange"]

    /// SF Symbols used as neutral stimuli shapes.
    static let shapes = ["circle.fill", "square.fill", "triangle.fill", "diamond.fill",
                         "star.fill", "hexagon.fill", "heart.fill", "pentagon.fill",
                         "seal.fill", "capsule.fill", "cross.fill", "moon.fill"]

    /// The app typeface (Rubik, SIL OFL 1.1, bundled in Mokh/Fonts). If it fails to load, text falls back to the system font.
    static let fontName = "Rubik"

    /// Registers the bundled font and applies it to the UIKit-drawn bars and segmented controls.
    static func installFont() {
        guard let url = Bundle.main.url(forResource: fontName, withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        UINavigationBar.appearance().titleTextAttributes = [.font: uiFont(17, weight: 600)]
        UITabBarItem.appearance().setTitleTextAttributes([.font: uiFont(10, weight: 500)], for: .normal)
        UISegmentedControl.appearance().setTitleTextAttributes([.font: uiFont(13, weight: 600)], for: .normal)
    }

    /// Rubik at an exact weight (its variable `wght` axis), for UIKit appearance settings.
    static func uiFont(_ size: CGFloat, weight: CGFloat) -> UIFont {
        guard !UIFont.fontNames(forFamilyName: fontName).isEmpty else { return .systemFont(ofSize: size) }
        let wght = 2_003_265_652 // 'wght'
        let d = UIFontDescriptor(fontAttributes: [.family: fontName,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wght: weight]])
        return UIFont(descriptor: d, size: size)
    }

    // Fixed sizes: games lay out their boards around these.
    static func title(_ size: CGFloat = 28) -> Font { .custom(fontName, fixedSize: size).weight(.bold) }
    static func body(_ size: CGFloat = 17) -> Font { .custom(fontName, fixedSize: size).weight(.medium) }
    static func number(_ size: CGFloat = 34) -> Font { .custom(fontName, fixedSize: size).weight(.heavy).monospacedDigit() }

    /// Text that scales with the user's Dynamic Type setting. Used outside the game boards.
    static func text(_ style: Font.TextStyle, _ weight: Font.Weight = .regular) -> Font {
        let size: CGFloat = switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        default: 11
        }
        return .custom(fontName, size: size, relativeTo: style).weight(weight)
    }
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

    /// The system Reduce Motion setting, read at call time so game code outside a view body can use it.
    @MainActor static var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    /// The system Differentiate Without Color setting: no answer may then hang on a colour alone.
    @MainActor static var colorSafe: Bool { UIAccessibility.shouldDifferentiateWithoutColor || Launch.colorMarks }

    /// A decorative animation, or nil under Reduce Motion so the change lands at once.
    /// Never wrap motion the player has to follow (a falling block, a rolling ball, a moving target).
    @MainActor static func motion(_ animation: Animation) -> Animation? {
        reduceMotion ? nil : animation
    }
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
