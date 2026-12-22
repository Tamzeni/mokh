import SwiftUI

/// A game's own visual world: its colour, its backdrop and its icon. Drawn in code, original to Mokh.
/// The backdrop is static on purpose: it is drawn once and never redrawn while a round runs.
struct GameArt {
    /// Fills, buttons and the time bar. White text on `Theme.gradient(tint)` must stay readable.
    let tint: Color
    /// The tint for text and small symbols, at least 4.5:1 on the backdrop in light and dark mode.
    let ink: Color
    /// Fills the whole screen behind a round and the card header on Home (any size, any aspect).
    let backdrop: @MainActor () -> AnyView
    /// A square picture that reads at 40 points and at 124 points. Sized by the caller.
    let icon: @MainActor () -> AnyView

    init(tint: Color, ink: Color,
         @ViewBuilder backdrop: @escaping @MainActor () -> some View,
         @ViewBuilder icon: @escaping @MainActor () -> some View) {
        self.tint = tint
        self.ink = ink
        self.backdrop = { AnyView(backdrop()) }
        self.icon = { AnyView(icon()) }
    }
}

extension Color {
    /// A colour with its own value in light and dark mode, from 0xRRGGBB.
    static func dual(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
    init(rgb: UInt32) { self.init(uiColor: UIColor(rgb: rgb)) }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                  blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
}

extension GameInfo {
    var tint: Color { art?.tint ?? area.color }
    var ink: Color { art?.ink ?? area.ink }

    /// Full-screen backdrop of the game's world.
    @MainActor @ViewBuilder var backdrop: some View {
        if let art {
            art.backdrop().ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
        } else {
            Backdrop(tint: area.color)
        }
    }

    /// The game's picture at a given size.
    @MainActor @ViewBuilder func icon(_ size: CGFloat) -> some View {
        Group {
            if let art {
                art.icon()
            } else {
                Image(systemName: symbol).resizable().scaledToFit().fontWeight(.bold)
                    .foregroundStyle(.white).padding(size * 0.12)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
