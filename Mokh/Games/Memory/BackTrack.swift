import SwiftUI

// Back Track - memory. Paradigm: n-back (does this item match the one N steps earlier?).

extension GameInfo {
    static let backTrack = GameInfo(
        id: "backTrack",
        name: String(localized: "Rewind"),
        area: .memory,
        tagline: String(localized: "Match the symbol from N steps back."),
        symbol: "arrow.uturn.backward.circle.fill",
        howTo: [
            HowToStep(symbol: "rectangle.stack.fill", title: String(localized: "A stream of symbols"),
                      text: String(localized: "Symbols arrive one at a time. Just memorise the first few.")),
            HowToStep(symbol: "2.circle.fill", title: String(localized: "Look N steps back"),
                      text: String(localized: "In 2-back, fling the card right if the symbol matches the one two steps earlier. Otherwise fling it left.")),
            HowToStep(symbol: "timer", title: String(localized: "Answer in time"),
                      text: String(localized: "Each symbol waits only so long. Later: more symbols, near misses and a bigger N.")),
        ],
        // ~38 right in 60 s: 21 at 2-back mean L4 (21*5*4*2 = 840) + 17 at 3-back mean L10 (17*5*10*3 = 2550) = 3390
        refScore: 3400,
        makeView: { AnyView(BackTrackView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x8A2C5C), ink: .dual(0x6E2149, 0xF5A9CD),
                     backdrop: { TapeArchiveBackdrop() }, icon: { TapeArchiveIcon() })
    )
}

// MARK: - World: a tape archive

/// A long shelf of blank tape cases and cartridges along the floor, one big reel standing on top of it.
/// Dusty plum and sand only, and nothing in a stimulus colour, so no case, cartridge or reel can pass for a symbol.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct TapeArchiveBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF9F2F5, 0x1A1116), tone(0xEEDDE5, 0x281922)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
            .clipped()
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let board = tone(0xB78DA2, 0x5C3E4E), shade = tone(0xDCC2CE, 0x160D12)
        let pale = tone(0xF6EAEF, 0x49323E), tape = tone(0xA5768D, 0x2B1A23)
        let cases: [Color] = [tone(0xC79FB3, 0x57384A), tone(0xEBDAE2, 0x3F2B36), tone(0xD9C3B0, 0x51423A), tone(0xB58AA0, 0x684357)]
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: 0.006 * u), with: .color(color))
        }

        // Seams of the closed cabinets behind, barely there.
        for i in 1..<8 {
            let x: CGFloat = w * CGFloat(i) / 8
            ctx.fill(Path(CGRect(x: x, y: 0, width: 0.004 * u, height: h)), with: .color(board.opacity(0.13)))
        }

        /// A blank cartridge seen from the front: a square-cut slot with one full and one empty spool, no label.
        func cartridge(_ x: CGFloat, _ base: CGFloat, _ color: Color) {
            let width: CGFloat = 0.17 * u, height: CGFloat = 0.108 * u, y: CGFloat = base - height
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: 0.014 * u), with: .color(color))
            let slot = CGRect(x: x + 0.03 * u, y: y + 0.03 * u, width: 0.11 * u, height: 0.042 * u)
            ctx.fill(Path(roundedRect: slot, cornerRadius: 0.007 * u), with: .color(tape))
            ctx.fill(Reel.disc(CGPoint(x: slot.minX + 0.028 * u, y: slot.midY), 0.017 * u), with: .color(cases[0]))
            ctx.fill(Reel.disc(CGPoint(x: slot.maxX - 0.02 * u, y: slot.midY), 0.008 * u), with: .color(cases[0]))
        }

        // The shelf: a shaded bay between two boards. Runs of equal cases on edge, then a cartridge, over and over.
        let floor: CGFloat = h - 0.03 * u, top: CGFloat = h - 0.23 * u
        ctx.fill(Path(CGRect(x: 0, y: top, width: w, height: h - top)), with: .color(shade))
        let run: [Int] = [0, 1, 3, 0, 2, 3]
        var x: CGFloat = 0.015 * u
        while x < w {
            for k in run {
                box(x, floor - 0.145 * u, 0.034 * u, 0.145 * u, cases[k])
                // The thumb notch of a tape case.
                ctx.fill(Path(roundedRect: CGRect(x: x + 0.009 * u, y: floor - 0.145 * u, width: 0.016 * u, height: 0.03 * u),
                              cornerRadius: 0.008 * u), with: .color(shade))
                x += 0.039 * u
            }
            cartridge(x + 0.012 * u, floor, cases[3])
            x += 0.2 * u
        }
        ctx.fill(Path(CGRect(x: 0, y: floor, width: w, height: h - floor)), with: .color(board))
        ctx.fill(Path(CGRect(x: 0, y: top - 0.022 * u, width: w, height: 0.022 * u)), with: .color(board))

        // Two flat boxes and a cartridge left on top of the shelf.
        let deck: CGFloat = top - 0.022 * u
        box(0.05 * u, deck - 0.042 * u, 0.25 * u, 0.042 * u, cases[0])
        box(0.07 * u, deck - 0.08 * u, 0.22 * u, 0.036 * u, cases[2])
        cartridge(0.085 * u, deck - 0.08 * u, cases[3])

        // The reel, cut by the right edge, with its loose end hanging over the shelf.
        let r: CGFloat = 0.155 * u
        let hub = CGPoint(x: w - 0.12 * u, y: deck - r)
        var tail = Path()
        tail.move(to: CGPoint(x: hub.x - 0.94 * r, y: hub.y))
        tail.addCurve(to: CGPoint(x: hub.x - 0.25 * u, y: h - 0.09 * u),
                      control1: CGPoint(x: hub.x - 0.94 * r, y: hub.y + 0.2 * u), control2: CGPoint(x: hub.x - 0.29 * u, y: deck - 0.06 * u))
        ctx.stroke(tail, with: .color(tone(0xA5768D, 0x7A5267)), style: StrokeStyle(lineWidth: 0.011 * u, lineCap: .round))
        ctx.fill(Reel.disc(hub, r), with: .color(board))
        ctx.fill(Reel.disc(hub, 0.94 * r), with: .color(pale))
        ctx.fill(Reel.holes(hub, r), with: .color(tape))
    }
}

/// The parts of an open tape reel, shared by the backdrop and the icon.
private enum Reel {
    static func disc(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
    }

    /// Three round windows and the spindle hole. Turned a little, so they never line up as a face.
    static func holes(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = disc(c, 0.12 * r)
        for i in 0..<3 {
            let a: CGFloat = 0.35 + CGFloat(i) * 2 * .pi / 3
            p.addPath(disc(CGPoint(x: c.x + 0.55 * r * cos(a), y: c.y + 0.55 * r * sin(a)), 0.27 * r))
        }
        return p
    }
}

/// Tape running back from a small spool onto a big reel, on a plum tile.
private struct TapeArchiveIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xA63E72), Color(rgb: 0x5A1A3C)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            let plum = Color(rgb: 0x5F1D40), sand = Color(rgb: 0xF0C9A4)
            let big = CGPoint(x: 0.42 * s, y: 0.58 * s), small = CGPoint(x: 0.76 * s, y: 0.26 * s)
            // The straight run touches both rims.
            var run = Path()
            run.addLines([CGPoint(x: 0.314 * s, y: 0.335 * s), CGPoint(x: 0.718 * s, y: 0.162 * s)])
            ctx.stroke(run, with: .color(sand), lineWidth: 0.045 * s)
            ctx.fill(Reel.disc(small, 0.13 * s), with: .color(sand))
            ctx.fill(Reel.disc(small, 0.045 * s), with: .color(plum))
            ctx.fill(Reel.disc(big, 0.31 * s), with: .color(sand))
            ctx.fill(Reel.disc(big, 0.27 * s), with: .color(Color(rgb: 0xFFF7FA)))
            ctx.fill(Reel.holes(big, 0.27 * s), with: .color(plum))
        }
    }
}

struct BackTrackLogic {
    struct Item: Equatable {
        let symbol: Int
        let n: Int
        /// nil for the first N items of a stream: nothing to compare yet.
        let isMatch: Bool?
    }

    private(set) var history: [Int] = []
    private(set) var n = 0

    static func back(level: Int) -> Int { level <= 7 ? 2 : level <= 14 ? 3 : 4 }
    /// 4 symbols at the start of each N band, one more per level inside it.
    static func symbolCount(level: Int) -> Int { 4 + (level - 1) % 7 }
    static func usesLures(level: Int) -> Bool { level >= 4 }
    static func deadline(level: Int) -> Double { max(1.5, 3.2 - 0.09 * Double(level)) }

    /// A rise in N starts a new stream; a drop keeps the history, which already reaches N back.
    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Item {
        let n = Self.back(level: level), count = Self.symbolCount(level: level)
        if n > self.n { history = [] }
        self.n = n
        guard history.count >= n else {
            let s = Int.random(in: 0..<count, using: &rng)
            history.append(s)
            return Item(symbol: s, n: n, isMatch: nil)
        }
        let target = history[history.count - n]
        let roll = Double.random(in: 0..<1, using: &rng)
        var symbol: Int
        if roll < 0.33 {
            symbol = target
        } else {
            // Lures: the item N-1 or N+1 back, which feels familiar but is not the answer.
            var lures = [history[history.count - n + 1]]
            if history.count > n { lures.append(history[history.count - n - 1]) }
            lures.removeAll { $0 == target }
            if Self.usesLures(level: level), roll < 0.6, let lure = lures.randomElement(using: &rng) {
                symbol = lure
            } else {
                // target may be >= count after a level drop; the modulo result then differs from it too.
                symbol = (target + Int.random(in: 1..<count, using: &rng)) % count
            }
        }
        history.append(symbol)
        return Item(symbol: symbol, n: n, isMatch: symbol == target)
    }
}

struct BackTrackView: View {
    let session: GameSession

    @State private var logic = BackTrackLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var item: BackTrackLogic.Item?
    @State private var itemID = 0
    @State private var shownN = 0
    @State private var announcing = false
    @State private var answerable = false
    @State private var dealtAt: TimeInterval = 0
    /// Bumped when a fling is ignored, so the card snaps back instead of staying off-screen.
    @State private var resets = 0

    /// The banner and the first N items of a stream are not answerable: no edge labels then.
    private var memorising: Bool { announcing || item?.isMatch == nil }

    var body: some View {
        VStack(spacing: 20) {
            Text("\(shownN)-BACK")
                .font(Theme.title(20))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Theme.gradient(GameInfo.backTrack.tint), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.22), lineWidth: 1))
                .opacity(shownN == 0 ? 0 : 1)
                .contentTransition(.numericText())
                .accessibilityIdentifier("backtrack.n")
            SwipeSurface(labels: memorising ? [:] : [.left: "No match", .right: "Match"],
                         tint: GameInfo.backTrack.ink, isEnabled: answerable, id: [itemID, resets],
                         onSwipe: { answer($0 == .right) }) {
                if announcing {
                    VStack(spacing: 12) {
                        Text("\(shownN)-back")
                            .font(Theme.title(44))
                            .foregroundStyle(GameInfo.backTrack.ink)
                        Text("Match the symbol from \(shownN) steps ago")
                            .font(Theme.body())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(24)
                    .frame(maxWidth: 300)
                    .background { InlayCard() }
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                } else if let item {
                    let hue = Theme.palette[item.symbol % Theme.palette.count]
                    Image(systemName: Theme.shapes[item.symbol % Theme.shapes.count])
                        .font(.system(size: 120))
                        .foregroundStyle(Theme.gradient(hue))
                        .shadow(color: hue.deep.opacity(0.35), radius: 6, y: 4)
                        .frame(width: 190, height: 320)
                        .background { InlayCard() }
                        .id(itemID)
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                }
            }
            .accessibilityIdentifier("swipe.surface")
            Text(prompt)
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(GameInfo.backTrack.tint.opacity(0.4), lineWidth: 1))
                .opacity(prompt.isEmpty ? 0 : 1)
                .frame(height: 32)
        }
        .padding(16)
        .task(id: itemID) { await step() }
    }

    /// The stimulus card: a blank inlay from a tape case, with its folded spine along the top.
    /// One plain band and a crease, so nothing on it competes with the symbol or its colour.
    private struct InlayCard: View {
        var body: some View {
            let s = RoundedRectangle(cornerRadius: 14, style: .continuous)
            s.fill(Theme.card)
                .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
                .overlay(alignment: .top) {
                    GameInfo.backTrack.tint.opacity(0.16).frame(height: 24)
                        .overlay(alignment: .bottom) { GameInfo.backTrack.tint.opacity(0.4).frame(height: 1) }
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14, style: .continuous))
                }
                .overlay(s.strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
        }
    }

    private var prompt: String {
        guard !announcing, let item else { return "" }
        if item.isMatch == nil { return String(localized: "Remember \(min(logic.history.count, item.n)) of \(item.n)") }
        return String(localized: "Same as \(item.n) back?")
    }

    private func step() async {
        let level = session.level
        let next = logic.next(level: level, using: &rng)
        if next.n != shownN {
            // A drop in N keeps the stream (no memorise phase), so its banner is brief.
            let banner = next.n > shownN ? 1.4 : 0.6
            withAnimation(Theme.motion(.snappy(duration: 0.2))) {
                announcing = true
                shownN = next.n
            }
            guard await session.sleep(banner) else { return }
            withAnimation(Theme.motion(.snappy(duration: 0.2))) { announcing = false }
        }
        withAnimation(Theme.motion(.spring(duration: 0.18, bounce: 0.35))) { item = next }
        dealtAt = session.elapsed
        answerable = next.isMatch != nil
        guard await session.sleep(next.isMatch == nil ? 0.9 : BackTrackLogic.deadline(level: level)) else { return }
        if answerable {
            answerable = false
            session.wrong()
        }
        itemID += 1
    }

    private func answer(_ match: Bool) {
        // A second answer straight after a deal was meant for the symbol before it.
        guard answerable, let item, let isMatch = item.isMatch, session.elapsed - dealtAt >= 0.15 else { resets += 1; return }
        answerable = false
        if match == isMatch { session.correct(points: 5 * session.level * item.n) } else { session.wrong() }
        itemID += 1
    }
}
