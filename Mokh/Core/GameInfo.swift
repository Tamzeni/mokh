import SwiftUI

enum Area: String, CaseIterable, Codable, Identifiable {
    case speed, memory, attention, flexibility, problem, math

    var id: String { rawValue }

    var title: String {
        switch self {
        case .speed: "Speed"
        case .memory: "Memory"
        case .attention: "Attention"
        case .flexibility: "Flexibility"
        case .problem: "Problem Solving"
        case .math: "Math"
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
