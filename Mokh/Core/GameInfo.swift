import SwiftUI

enum Area: String, CaseIterable, Codable, Identifiable {
    case speed, memory, attention, flexibility, problem, math

    var id: String { rawValue }

    var title: String {
        switch self {
        case .speed: String(localized: "Speed", comment: "Training area")
        case .memory: String(localized: "Memory", comment: "Training area")
        case .attention: String(localized: "Attention", comment: "Training area")
        case .flexibility: String(localized: "Flexibility", comment: "Training area")
        case .problem: String(localized: "Problem Solving", comment: "Training area")
        case .math: String(localized: "Math", comment: "Training area")
        }
    }

    var symbol: String {
        switch self {
        case .speed: "bolt.fill"
        case .memory: "square.grid.3x3.fill"
        case .attention: "scope"
        case .flexibility: "arrow.triangle.branch"
        case .problem: "puzzlepiece.fill"
        case .math: "plus.forwardslash.minus"
        }
    }

    var color: Color {
        switch self {
        case .speed: Color(red: 0.96, green: 0.55, blue: 0.13)
        case .memory: Color(red: 0.36, green: 0.42, blue: 0.93)
        case .attention: Color(red: 0.12, green: 0.68, blue: 0.62)
        case .flexibility: Color(red: 0.80, green: 0.33, blue: 0.75)
        case .problem: Color(red: 0.20, green: 0.60, blue: 0.90)
        case .math: Color(red: 0.90, green: 0.30, blue: 0.38)
        }
    }

    /// The area colour for text and small symbols: a darker step in light mode and a lighter one
    /// in dark mode, each at least 4.5:1 on the card and grouped backgrounds. Fills keep `color`.
    var ink: Color {
        switch self {
        case .speed: Self.ink(light: (0.56, 0.31, 0.06), dark: (0.98, 0.66, 0.41))
        case .memory: Self.ink(light: (0.26, 0.31, 0.70), dark: (0.50, 0.57, 0.96))
        case .attention: Self.ink(light: (0.06, 0.41, 0.37), dark: (0.42, 0.76, 0.71))
        case .flexibility: Self.ink(light: (0.56, 0.22, 0.52), dark: (0.86, 0.50, 0.81))
        case .problem: Self.ink(light: (0.11, 0.38, 0.58), dark: (0.43, 0.70, 0.93))
        case .math: Self.ink(light: (0.62, 0.20, 0.25), dark: (0.95, 0.49, 0.52))
        }
    }

    private static func ink(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        let ui = UIColor { (traits: UITraitCollection) -> UIColor in
            let c: (CGFloat, CGFloat, CGFloat) = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        }
        return Color(uiColor: ui)
    }
}

struct HowToStep: Hashable {
    let symbol: String
    let title: String
    let text: String
}

/// Static description of one game. Each game file adds itself as
/// `extension GameInfo { static let myGame = GameInfo(...) }` and is listed in `Catalog.all`.
struct GameInfo: Identifiable {
    let id: String
    let name: String
    let area: Area
    let tagline: String
    let symbol: String
    let howTo: [HowToStep]
    /// Round length in seconds.
    var duration: TimeInterval = 60
    /// Raw score of a strong round; a score equal to it maps to an index of about 632 (see Stats).
    let refScore: Double
    let makeView: @MainActor (GameSession) -> AnyView
    /// The game's own colours, backdrop and icon.
    var art: GameArt? = nil
}

extension GameInfo: Hashable {
    static func == (a: GameInfo, b: GameInfo) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// Seeded generator so game logic can be tested deterministically.
struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
