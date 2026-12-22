import SwiftUI

// Twin Check - speed. Paradigm: 1-back matching under time pressure.
// REFERENCE GAME: the other games follow this file's structure
// (GameInfo extension, pure Logic struct, View that only talks to GameSession).

extension GameInfo {
    static let twinCheck = GameInfo(
        id: "twinCheck",
        name: String(localized: "Same Again"),
        area: .speed,
        tagline: String(localized: "Same card as last time? Fling it."),
        symbol: "rectangle.on.rectangle",
        howTo: [
            HowToStep(symbol: "rectangle.on.rectangle", title: String(localized: "Watch the cards"),
                      text: String(localized: "Cards arrive one after another. Keep the last one in mind.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Same or different?"),
                      text: String(localized: "Fling right if it matches the card just before it in shape and colour. Otherwise fling left.")),
            HowToStep(symbol: "bolt.fill", title: String(localized: "Be quick"),
                      text: String(localized: "You have 60 seconds. Later: more shapes and colours, and near-twins that differ in just one way.")),
        ],
        refScore: 4200,
        makeView: { AnyView(TwinCheckView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0xC2491D), ink: .dual(0x963610, 0xFFA680),
                     backdrop: { PrintShopBackdrop() }, icon: { PrintShopIcon() })
    )
}

// MARK: - World: a print shop

/// Proofs drying on a line above, a paper reel feeding a two-roller press below, calm wall between.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct PrintShopBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF9F0E8, 0x1D1512), tone(0xF2E0D2, 0x2A1C16)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let sheet = tone(0xFFFCF9, 0x35251D), frame = tone(0xE6CBB8, 0x3A271E)
        let steel = tone(0xD9B59D, 0x4C3428), inked = tone(0xDE936F, 0x723820)
        func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(color))
        }

        // Drying line with two proofs near each end.
        var cord = Path()
        cord.move(to: CGPoint(x: 0, y: 0.13 * u))
        cord.addQuadCurve(to: CGPoint(x: w, y: 0.13 * u), control: CGPoint(x: w / 2, y: 0.21 * u))
        ctx.stroke(cord, with: .color(steel), lineWidth: 0.006 * u)
        let proofs: [(x: CGFloat, tilt: CGFloat)] = [(0.11 * u, 0.05), (0.31 * u, -0.03), (w - 0.31 * u, 0.04), (w - 0.11 * u, -0.05)]
        for proof in proofs {
            let t: CGFloat = proof.x / w
            let hang = CGAffineTransform(translationX: proof.x, y: 0.13 * u + 0.16 * u * t * (1 - t)).rotated(by: proof.tilt)
            ctx.fill(Path(CGRect(x: -0.075 * u, y: 0, width: 0.15 * u, height: 0.2 * u)).applying(hang), with: .color(sheet))
            for (row, width) in [CGFloat(0.1), 0.1, 0.06].enumerated() {
                let line = CGRect(x: -0.05 * u, y: (0.05 + 0.04 * CGFloat(row)) * u, width: width * u, height: 0.014 * u)
                ctx.fill(Path(line).applying(hang), with: .color(steel))
            }
            ctx.fill(Path(CGRect(x: -0.008 * u, y: -0.015 * u, width: 0.016 * u, height: 0.04 * u)).applying(hang), with: .color(inked))
        }

        // Registration marks in the side margins, below the answer labels.
        for x in [0.07 * u, w - 0.07 * u] {
            let y: CGFloat = h - 0.46 * u, r: CGFloat = 0.013 * u, arm: CGFloat = 0.036 * u
            var mark = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
            mark.addLines([CGPoint(x: x - arm, y: y), CGPoint(x: x + arm, y: y)])
            mark.addLines([CGPoint(x: x, y: y - arm), CGPoint(x: x, y: y + arm)])
            ctx.stroke(mark, with: .color(steel), lineWidth: 0.004 * u)
        }

        // Bench, press frame on the right, reel stand on the left.
        ctx.fill(Path(CGRect(x: 0, y: h - 0.04 * u, width: w, height: 0.04 * u)), with: .color(steel))
        let press = CGRect(x: w - 0.32 * u, y: h - 0.36 * u, width: 0.26 * u, height: 0.32 * u)
        ctx.fill(Path(roundedRect: press, cornerRadius: 0.03 * u), with: .color(frame))
        var stand = Path()
        stand.addLines([CGPoint(x: 0.17 * u, y: h - 0.19 * u), CGPoint(x: 0.27 * u, y: h - 0.04 * u), CGPoint(x: 0.07 * u, y: h - 0.04 * u)])
        stand.closeSubpath()
        ctx.fill(stand, with: .color(steel))

        // Paper: off the top of the reel, through the rollers, out to the right.
        let nip = CGPoint(x: w - 0.19 * u, y: h - 0.195 * u)
        var web = Path()
        web.move(to: CGPoint(x: 0.17 * u, y: h - 0.31 * u))
        web.addCurve(to: nip, control1: CGPoint(x: 0.4 * w, y: h - 0.31 * u), control2: CGPoint(x: 0.55 * w, y: nip.y))
        web.addLine(to: CGPoint(x: w, y: nip.y))
        disc(0.17 * u, h - 0.19 * u, 0.128 * u, steel)
        disc(0.17 * u, h - 0.19 * u, 0.12 * u, sheet)
        disc(0.17 * u, h - 0.19 * u, 0.045 * u, frame)
        disc(0.17 * u, h - 0.19 * u, 0.018 * u, inked)
        disc(nip.x, nip.y - 0.075 * u, 0.07 * u, inked)
        disc(nip.x, nip.y + 0.075 * u, 0.07 * u, steel)
        disc(nip.x, nip.y - 0.075 * u, 0.018 * u, frame)
        disc(nip.x, nip.y + 0.075 * u, 0.018 * u, frame)
        ctx.stroke(web, with: .color(steel), lineWidth: 0.016 * u)
        ctx.stroke(web, with: .color(sheet), lineWidth: 0.01 * u)
    }
}

/// Two copies of the same poster, one on top of the other, on a brick-orange tile.
private struct PrintShopIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xD9622F), Color(rgb: 0x9C3711)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            let page = CGRect(x: -0.23 * s, y: -0.29 * s, width: 0.46 * s, height: 0.58 * s)
            let proofs: [(x: CGFloat, y: CGFloat, tilt: CGFloat, paper: UInt32)] = [(0.38, 0.45, -0.2, 0xF6CDB6), (0.59, 0.54, 0.1, 0xFFFFFF)]
            for proof in proofs {
                let place = CGAffineTransform(translationX: proof.x * s, y: proof.y * s).rotated(by: proof.tilt)
                ctx.fill(Path(roundedRect: page, cornerRadius: 0.05 * s).applying(place), with: .color(Color(rgb: proof.paper)))
                var print = Path(ellipseIn: CGRect(x: -0.12 * s, y: -0.18 * s, width: 0.24 * s, height: 0.24 * s))
                print.addRect(CGRect(x: -0.14 * s, y: 0.12 * s, width: 0.28 * s, height: 0.07 * s))
                ctx.fill(print.applying(place), with: .color(Color(rgb: 0xB13F14)))
            }
        }
    }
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
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(GameInfo.twinCheck.tint.opacity(0.4), lineWidth: 1))
            SwipeSurface(labels: isSame == nil ? [:] : [.left: "Different", .right: "Same"],
                         tint: GameInfo.twinCheck.ink, isEnabled: isSame != nil, id: [cardID, resets],
                         onSwipe: { answer($0 == .right) }) {
                if let card {
                    let hue = Theme.palette[(card.color + 1) % Theme.palette.count]
                    Image(systemName: Theme.shapes[card.shape])
                        .font(.system(size: 120))
                        .foregroundStyle(Theme.gradient(hue))
                        .shadow(color: hue.deep.opacity(0.35), radius: 6, y: 4)
                        .frame(width: 190, height: 340)
                        .background { ProofSheet() }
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

    /// The stimulus card: a trimmed sheet of paper with grey crop marks in its corners.
    /// Grey lines only, so nothing on the sheet competes with the printed shape or its colour.
    private struct ProofSheet: View {
        var body: some View {
            let s = RoundedRectangle(cornerRadius: 14, style: .continuous)
            s.fill(Theme.card)
                .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
                .overlay(CropMarks().stroke(Color.primary.opacity(0.22), lineWidth: 1.5))
                .overlay(s.strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
        }
    }

    private struct CropMarks: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            for (x, dx) in [(rect.minX + 22, CGFloat(-1)), (rect.maxX - 22, 1)] {
                for (y, dy) in [(rect.minY + 22, CGFloat(-1)), (rect.maxY - 22, 1)] {
                    p.move(to: CGPoint(x: x + 3 * dx, y: y))
                    p.addLine(to: CGPoint(x: x + 14 * dx, y: y))
                    p.move(to: CGPoint(x: x, y: y + 3 * dy))
                    p.addLine(to: CGPoint(x: x, y: y + 14 * dy))
                }
            }
            return p
        }
    }

    private func deal() {
        let n = logic.next(level: session.level, using: &rng)
        withAnimation(Theme.motion(.spring(duration: 0.18, bounce: 0.35))) {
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
