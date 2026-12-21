import SwiftUI

// Twin Check - speed. Paradigm: 1-back matching under time pressure.
// REFERENCE GAME: the other games follow this file's structure
// (GameInfo extension, pure Logic struct, View that only talks to GameSession).

extension GameInfo {
    static let twinCheck = GameInfo(
        id: "twinCheck",
        name: "Twin Check",
        area: .speed,
        tagline: "Is this card the same as the last one?",
        symbol: "rectangle.on.rectangle",
        howTo: [
            HowToStep(symbol: "rectangle.on.rectangle", title: "Watch the cards",
                      text: "Cards appear one after another. Keep the last card in mind."),
            HowToStep(symbol: "hand.draw.fill", title: "Same or different?",
                      text: "Fling the card right if it matches the one just before it in shape and colour. Otherwise fling it left."),
            HowToStep(symbol: "bolt.fill", title: "Be quick",
                      text: "You have 60 seconds. Higher levels add more shapes and colours, and near-twins that differ in only one way."),
        ],
        refScore: 4200,
        makeView: { AnyView(TwinCheckView(session: $0)) }
    )
}

struct TwinCheckLogic {
    struct Card: Equatable {
        var shape: Int
        var color: Int
    }

    private(set) var current: Card?

    static func shapeCount(level: Int) -> Int { min(3 + level / 2, 8) }
    static func colorCount(level: Int) -> Int { level < 4 ? 1 : min(2 + level / 4, 5) }

    /// Produces the next card. `isSame` is nil for the very first card.
    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> (card: Card, isSame: Bool?) {
        let shapes = Self.shapeCount(level: level), colors = Self.colorCount(level: level)
        guard let prev = current else {
            let c = Card(shape: Int.random(in: 0..<shapes, using: &rng), color: Int.random(in: 0..<colors, using: &rng))
            current = c
            return (c, nil)
        }
        if Double.random(in: 0..<1, using: &rng) < 0.45 { return (prev, true) }
        var c = prev
        // From level 6 half of the non-matches are near-twins: only one attribute changes.
        let nearTwin = level >= 6 && colors > 1 && Bool.random(using: &rng)
        let changeShape = !nearTwin || Bool.random(using: &rng)
        let changeColor = colors > 1 && (!nearTwin || !changeShape)
        if changeShape || !changeColor {
            c.shape = (prev.shape + Int.random(in: 1..<shapes, using: &rng)) % shapes
        }
        if changeColor {
            c.color = (prev.color + Int.random(in: 1..<colors, using: &rng)) % colors
        }
        current = c
        return (c, false)
    }
}

struct TwinCheckView: View {
    let session: GameSession
    @State private var logic = TwinCheckLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var card: TwinCheckLogic.Card?
    @State private var isSame: Bool?
    @State private var cardID = 0
    @State private var dealtAt: TimeInterval = 0
    /// Bumped when a fling is ignored, so the card snaps back instead of staying off-screen.
    @State private var resets = 0

    var body: some View {
        VStack(spacing: 16) {
            Text(isSame == nil ? "Remember this card" : "Same as the last card?")
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Area.speed.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.speed.color.opacity(0.25), lineWidth: 1))
            SwipeSurface(labels: isSame == nil ? [:] : [.left: "Different", .right: "Same"],
                         tint: Area.speed.color, isEnabled: isSame != nil, id: [cardID, resets],
                         onSwipe: { answer($0 == .right) }) {
                if let card {
                    let hue = Theme.palette[(card.color + 1) % Theme.palette.count]
                    Image(systemName: Theme.shapes[card.shape])
                        .font(.system(size: 120))
                        .foregroundStyle(Theme.gradient(hue))
                        .shadow(color: hue.deep.opacity(0.35), radius: 6, y: 4)
                        .frame(width: 190, height: 340)
                        .background { Face(tint: Area.speed.color, radius: 28, deco: 150) }
                        .id(cardID)
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                }
            }
            .accessibilityIdentifier("swipe.surface")
        }
        .padding(16)
        .task {
            deal()
            if await session.sleep(1.2) { deal() }
        }
    }

    /// Raised stimulus card: card colour, two faint tint circles in the corners, hairline edge, soft shadow.
    private struct Face: View {
        var tint: Color
        var radius: CGFloat
        var deco: CGFloat
        var body: some View {
            let s = RoundedRectangle(cornerRadius: radius, style: .continuous)
            s.fill(Theme.card)
                .overlay(alignment: .topTrailing) {
                    Circle().fill(tint.opacity(0.08)).frame(width: deco, height: deco).offset(x: deco * 0.35, y: -deco * 0.35)
                }
                .overlay(alignment: .bottomLeading) {
                    Circle().fill(tint.opacity(0.06)).frame(width: deco * 0.6, height: deco * 0.6).offset(x: -deco * 0.2, y: deco * 0.2)
                }
                .clipShape(s)
                .overlay(s.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.10), radius: 12, y: 6)
        }
    }

    private func deal() {
        let n = logic.next(level: session.level, using: &rng)
        withAnimation(.spring(duration: 0.18, bounce: 0.35)) {
            card = n.card
            isSame = n.isSame
            cardID += 1
        }
        dealtAt = session.elapsed
    }

    private func answer(_ same: Bool) {
        // A second answer straight after a deal was meant for the card before it.
        guard let isSame, session.elapsed - dealtAt >= 0.15 else { resets += 1; return }
        if same == isSame { session.correct() } else { session.wrong() }
        deal()
    }
}
