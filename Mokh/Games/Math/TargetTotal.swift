import SwiftUI

// Target Total - math. Pick tiles from a grid that add up exactly to the target.

extension GameInfo {
    static let targetTotal = GameInfo(
        id: "targetTotal",
        name: String(localized: "Nail It"),
        area: .math,
        tagline: String(localized: "Pick tiles that hit the target exactly."),
        symbol: "target",
        howTo: [
            HowToStep(symbol: "target", title: String(localized: "Hit the target"),
                      text: String(localized: "Tap number tiles, or drag across them in one stroke, to hit the target exactly. Your running total follows your finger.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Change your mind"),
                      text: String(localized: "Tap a picked tile again to drop it, or slide back one tile to undo the last pick. Overshoot and your picks clear, costing a miss.")),
            HowToStep(symbol: "square.grid.3x3.fill", title: String(localized: "Bigger boards"),
                      text: String(localized: "Later targets need three tiles or more, the board grows to 5 × 5, and negative tiles appear. Grab those first.")),
        ],
        // ~18 two-tile targets: 9 at ~2.5 s (L1-3) + 9 at ~3.5 s (L4-6) = 54 s, the first L7 three-tile target (~7 s) misses the bell: 20 x 2 x 3 x (1+...+6) = 2520
        refScore: 2500,
        makeView: { AnyView(TargetTotalView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x643F26), ink: .dual(0x5F3320, 0xF3C79C),
                     backdrop: { ArcheryBackdrop() }, icon: { ArcheryIcon() })
    )
}

// MARK: - World: an archery range at sunset

/// A mown range between two treelines: a wall of straw bales with a painted cloth face, wind pennants, a tub of spare arrows.
/// Sunset by sky colour only. No line ever crosses or touches a painted face, so none of them reads as a gun sight.
private struct ArcheryBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xEADFEE, 0x1A1624), tone(0xFBE6D6, 0x33212D), tone(0xF8D3A4, 0x5E3630)],
                       startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let field: CGFloat = h - 0.27 * u
        let straw = tone(0xEBC878, 0x7D6034), shade = tone(0xD2A755, 0x5F4726), twine = tone(0xAD7F3C, 0x3E2D1A)
        let wood = tone(0xA9795A, 0x2E1D18), cloth = tone(0xFFF7E8, 0xB79C7E), paint = tone(0xB67A5C, 0x5A3426)
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ corner: CGFloat, _ color: Color) {
            let rect = CGRect(x: x, y: y, width: width * u, height: height * u)
            ctx.fill(Path(roundedRect: rect, cornerRadius: corner * u), with: .color(color))
        }
        func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(ellipseIn: CGRect(x: x - r * u, y: y - r * u, width: 2 * r * u, height: 2 * r * u)), with: .color(color))
        }

        // Long flat clouds, kept to the sides.
        let clouds: [(x: CGFloat, y: CGFloat, len: CGFloat)] = [(-0.08 * u, 0.5, 0.36), (0.1 * u, 0.55, 0.3), (w - 0.34 * u, 0.53, 0.42), (w - 0.2 * u, 0.59, 0.3)]
        for c in clouds { box(c.x, h - c.y * u, c.len, 0.018, 0.009, tone(0xF7D3C0, 0x573440)) }

        // Treeline: low in the middle, taller towards both sides.
        var trees = Path(CGRect(x: 0, y: field - 0.03 * u, width: w, height: 0.05 * u))
        let crowns: [(x: CGFloat, r: CGFloat)] = [(0, 0.1), (0.13, 0.075), (0.24, 0.055), (0.34, 0.04), (0.43, 0.03)]
        for c in crowns {
            for x in [c.x * w, w - c.x * w] {
                trees.addEllipse(in: CGRect(x: x - 1.2 * c.r * u, y: field - 0.02 * u - c.r * u, width: 2.4 * c.r * u, height: 2 * c.r * u))
            }
        }
        ctx.fill(trees, with: .color(tone(0xDDB0A0, 0x3A2529)))

        // The field, mown in lanes that run away from the shooting line.
        ctx.fill(Path(CGRect(x: 0, y: field, width: w, height: h - field)), with: .color(tone(0xDDCB93, 0x3B3626)))
        for lane in stride(from: CGFloat(-5), through: 5, by: 2) {
            var strip = Path()
            strip.addLines([CGPoint(x: w / 2 + (lane - 0.5) * 0.07 * w, y: field), CGPoint(x: w / 2 + (lane + 0.5) * 0.07 * w, y: field),
                            CGPoint(x: w / 2 + (lane + 0.5) * 0.2 * w, y: h), CGPoint(x: w / 2 + (lane - 0.5) * 0.2 * w, y: h)])
            ctx.fill(strip, with: .color(tone(0xD3BF83, 0x443E2B)))
        }

        // A wind pennant. Both stream the same way.
        func pennant(_ x: CGFloat, _ foot: CGFloat, _ tall: CGFloat, _ color: Color) {
            let top: CGFloat = h - (foot + tall) * u
            box(x - 0.005 * u, top, 0.01, tall, 0.005, wood)
            var flag = Path()
            flag.move(to: CGPoint(x: x, y: top + 0.01 * u))
            flag.addQuadCurve(to: CGPoint(x: x + 0.17 * u, y: top + 0.055 * u), control: CGPoint(x: x + 0.08 * u, y: top - 0.005 * u))
            flag.addQuadCurve(to: CGPoint(x: x, y: top + 0.075 * u), control: CGPoint(x: x + 0.09 * u, y: top + 0.045 * u))
            ctx.fill(flag, with: .color(color))
        }
        // One bale, tied near both ends; `x`, `y` is its top left corner.
        func bale(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
            box(x, y, width, height, 0.014, shade)
            box(x, y, width, 0.8 * height, 0.014, straw)
            for t in [CGFloat(0.12), 0.88] { box(x + (t * width - 0.004) * u, y, 0.008, height, 0, twine) }
        }

        // A far butt, then the near wall on the right with its painted face.
        bale(0.44 * w, field - 0.015 * u, 0.075, 0.045)
        pennant(w - 0.45 * u, 0.2, 0.25, tone(0xE79A78, 0x8A4B3C))
        for row in 0..<3 {
            bale(w - (row == 1 ? 0.39 : 0.37) * u, h - (0.15 + 0.095 * CGFloat(row)) * u, 0.33, 0.092)
        }
        for (r, color) in [(0.108, wood), (0.102, cloth), (0.074, paint), (0.046, cloth), (0.02, paint)] as [(CGFloat, Color)] {
            disc(w - 0.215 * u, h - 0.2 * u, r, color)
        }

        // Left: a pennant, a two-step stack and a tub of arrows, points down.
        pennant(0.06 * u, 0.14, 0.31, tone(0xD98A6C, 0x96523F))
        bale(-0.03 * u, h - 0.225 * u, 0.2, 0.088)
        bale(-0.06 * u, h - 0.135 * u, 0.34, 0.092)
        let arrows: [(x: CGFloat, top: CGFloat, lean: CGFloat)] = [(0.31, 0.27, -0.02), (0.335, 0.3, 0), (0.36, 0.26, 0.02)]
        for a in arrows {
            let nock = CGPoint(x: (a.x + a.lean) * u, y: h - a.top * u)
            var shaft = Path()
            shaft.addLines([nock, CGPoint(x: a.x * u, y: h - 0.1 * u)])
            var vanes = Path()
            vanes.addLines([(-0.017, 0.004), (0, 0.02), (0.017, 0.004), (0.017, 0.044), (0, 0.064), (-0.017, 0.044)].map { (x: CGFloat, y: CGFloat) in
                CGPoint(x: nock.x + (x - a.lean * y / 0.17) * u, y: nock.y + y * u)
            })
            vanes.closeSubpath()
            ctx.fill(vanes, with: .color(a.lean == 0 ? cloth : paint))
            ctx.stroke(shaft, with: .color(wood), lineWidth: 0.005 * u)
        }
        box(0.285 * u, h - 0.145 * u, 0.1, 0.12, 0.012, wood)
        for y in [CGFloat(0.125), 0.06] { box(0.281 * u, h - y * u, 0.108, 0.012, 0.004, shade) }
    }
}

/// A wall of three straw bales with a painted cloth face and a pennant on top, on a dusk tile.
private struct ArcheryIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ corner: CGFloat, _ color: UInt32) {
                let rect = CGRect(x: x * s, y: y * s, width: w * s, height: h * s)
                ctx.fill(Path(roundedRect: rect, cornerRadius: corner * s), with: .color(Color(rgb: color)))
            }
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x4A2733), Color(rgb: 0xA85F3C)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: s)))
            block(0.27, 0.09, 0.045, 0.3, 0.02, 0xF6DDBB)
            var flag = Path()
            flag.addLines([CGPoint(x: 0.315 * s, y: 0.1 * s), CGPoint(x: 0.72 * s, y: 0.19 * s), CGPoint(x: 0.315 * s, y: 0.28 * s)])
            flag.closeSubpath()
            ctx.fill(flag, with: .color(Color(rgb: 0xFF9D73)))
            // Bales, tied near the ends, clear of the face.
            for (x, y) in [(0.14, 0.7), (0.1, 0.525), (0.14, 0.35)] as [(CGFloat, CGFloat)] {
                block(x, y, 0.76, 0.17, 0.04, 0xC08430)
                block(x, y, 0.76, 0.135, 0.04, 0xF3C766)
                for tie in [CGFloat(0.06), 0.665] { block(x + tie, y, 0.035, 0.17, 0, 0x8F5A22) }
            }
            for (r, color) in [(0.215, 0x643F26), (0.195, 0xFFF8EA), (0.13, 0xA2593A), (0.065, 0xFFF8EA)] as [(CGFloat, UInt32)] {
                block(0.5 - r, 0.61 - r, 2 * r, 2 * r, r, color)
            }
        }
    }
}

struct TargetTotalLogic {
    struct Tile: Identifiable, Equatable {
        let id: Int
        let value: Int
    }

    private(set) var tiles: [Tile] = []
    private(set) var columns = 0
    private(set) var target = 0
    /// Indices of one subset that sums to the target.
    private(set) var solution: [Int] = []
    private var nextID = 0

    static func columns(level: Int) -> Int { level >= 11 ? 5 : 4 }
    static func minTiles(level: Int) -> Int { level >= 7 ? 3 : 2 }
    static func hasNegatives(level: Int) -> Bool { level >= 15 }
    static func maxTile(level: Int) -> Int { level < 4 ? 9 : level < 10 ? 15 : 20 }

    static func points(level: Int, tilesUsed: Int) -> Int { 20 * level * tilesUsed }

    /// A fresh board and target.
    mutating func deal<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        columns = Self.columns(level: level)
        tiles = []
        for _ in 0..<columns * columns { tiles.append(newTile(level: level, using: &rng)) }
        pickTarget(level: level, using: &rng)
    }

    /// Swaps out the used tiles and deals a new target; a new board if the level changed its size.
    mutating func replace<R: RandomNumberGenerator>(_ used: [Int], level: Int, using rng: inout R) {
        guard columns == Self.columns(level: level) else { return deal(level: level, using: &rng) }
        for i in used { tiles[i] = newTile(level: level, using: &rng) }
        pickTarget(level: level, using: &rng)
    }

    private mutating func newTile<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Tile {
        nextID += 1
        // Capped, because solutions mostly use positives and negatives would otherwise pile up.
        let negative = Self.hasNegatives(level: level) && tiles.filter { $0.value < 0 }.count < columns
            && Double.random(in: 0..<1, using: &rng) < 0.25
        let v = negative ? -Int.random(in: 1...9, using: &rng) : Int.random(in: 1...Self.maxTile(level: level), using: &rng)
        return Tile(id: nextID, value: v)
    }

    /// The target is the sum of a real subset, so the board is always solvable.
    private mutating func pickTarget<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        let minT = Self.minTiles(level: level)
        let maxT = minT + (level >= 10 ? 1 : 0)
        var attempt = 0
        while true {
            attempt += 1
            let pick = Array(tiles.indices.shuffled(using: &rng).prefix(Int.random(in: minT...maxT, using: &rng)))
            let sum = pick.reduce(0) { $0 + tiles[$1].value }
            guard sum > 0 else { continue }
            // Prefer targets no smaller group reaches; after many tries accept any (still solvable).
            if attempt < 60 && reachable(sum, withFewerThan: minT) { continue }
            target = sum
            solution = pick.sorted()
            return
        }
    }

    /// True if one tile, or (for min 3) two tiles, already sum to `t`.
    func reachable(_ t: Int, withFewerThan m: Int) -> Bool {
        let v = tiles.map(\.value)
        if v.contains(t) { return true }
        guard m >= 3 else { return false }
        for i in v.indices { for j in v.indices where j > i && v[i] + v[j] == t { return true } }
        return false
    }
}

struct TargetTotalView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var logic = TargetTotalLogic()
    @State private var selected: [Int] = []
    // Stroke state: finger position, tiles added by this stroke in order, the tile last
    // entered, and whether the stroke already hit or passed the target (then it adds nothing more).
    @State private var finger: CGPoint?
    @State private var path: [Int] = []
    @State private var lastHit: Int?
    @State private var locked = false

    private var total: Int { selected.reduce(0) { $0 + logic.tiles[$1].value } }

    var body: some View {
        GeometryReader { geo in
            let cols = max(logic.columns, 1)
            let spacing: CGFloat = 8
            let side = min((geo.size.width - spacing * CGFloat(cols - 1)) / CGFloat(cols),
                           (geo.size.height - 164 - spacing * CGFloat(cols - 1)) / CGFloat(cols))
            let board = side * CGFloat(cols) + spacing * CGFloat(cols - 1)
            VStack(spacing: 44) {
                HStack(spacing: 12) {
                    readout(String(localized: "TARGET"), logic.target, lit: true, id: "targetTotal.target")
                    readout(String(localized: "TOTAL"), total, lit: false, id: "targetTotal.total")
                        .modifier(TargetTotalShake(trigger: session.wrongCount))
                }
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(side), spacing: spacing), count: cols),
                          spacing: spacing) {
                    ForEach(Array(logic.tiles.enumerated()), id: \.element.id) { i, tile in
                        tileView(i, tile, side: side)
                    }
                }
                .frame(width: board, height: board)
                .contentShape(Rectangle())
                .gesture(stroke(cols: cols, side: side, spacing: spacing))
                .overlay(alignment: .topLeading) { bubble(board: board) }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .task { logic.deal(level: session.level, using: &rng) }
    }

    /// TARGET is a painted board with a straw-gold edge, TOTAL a plain card with a straw edge. Padding keeps the pair well inside the 140 pt the board leaves.
    private func readout(_ title: String, _ value: Int, lit: Bool, id: String) -> some View {
        let accent = GameInfo.targetTotal.tint
        return VStack(spacing: 2) {
            Text(title).font(Theme.text(.caption, .bold)).foregroundStyle(lit ? .white : GameInfo.targetTotal.ink)
            Text(ArithOp.text(value))
                .font(Theme.number(44))
                .foregroundStyle(lit ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .contentTransition(.numericText())
                .accessibilityIdentifier(id)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background {
            if lit {
                Theme.shape.fill(Theme.gradient(accent))
                    .overlay(Theme.shape.strokeBorder(Self.gold, lineWidth: 2))
                    .shadow(color: accent.opacity(0.35), radius: 8, y: 4)
            } else {
                Theme.shape.fill(Theme.card)
                    .overlay(Theme.shape.strokeBorder(Self.straw, lineWidth: 2))
                    .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
            }
        }
    }

    private static let straw = Color.dual(0xD2A755, 0x7D6034)
    private static let gold = Color(rgb: 0xFFD98A)

    /// Idle tiles are quiet cards on a straw lip (no shadow: up to 25 of them); picked ones are painted, gain a
    /// thick gold edge and a corner pennant (so colour is never the only cue), and pop; the tile under the finger sinks into its lip. Hit-testing is by board maths, so none of this moves targets.
    private func tileView(_ i: Int, _ tile: TargetTotalLogic.Tile, side: CGFloat) -> some View {
        let on = selected.contains(i)
        let down = finger != nil && lastHit == i
        let pop: CGFloat = on && !Theme.reduceMotion ? 1.07 : 1
        let accent = GameInfo.targetTotal.tint
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Text(ArithOp.text(tile.value))
            .font(Theme.number(side > 76 ? 32 : 26))
            .foregroundStyle(on ? .white : tile.value < 0 ? Theme.bad : .primary)
            .frame(width: side, height: side)
            .background {
                if on {
                    shape.fill(Theme.gradient(accent))
                        .overlay(shape.strokeBorder(Self.gold, lineWidth: 3))
                        .overlay(alignment: .topTrailing) { PickedPennant().fill(Self.gold).frame(width: 13, height: 12).padding(7) }
                        .shadow(color: accent.opacity(0.5), radius: 6, y: 3)
                } else {
                    shape.fill(Theme.card).overlay(shape.strokeBorder(Self.straw.opacity(0.6), lineWidth: 1))
                }
            }
            .offset(y: down ? 3 : 0)
            .background(on ? accent.deep.mix(with: .black, by: 0.2) : Self.straw, in: shape.offset(y: 3))
            .keyframeAnimator(initialValue: CGFloat(1), trigger: on) { view, k in
                view.scaleEffect(k)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(pop, duration: 0.07)
                    CubicKeyframe(1, duration: 0.09)
                }
            }
            .animation(.snappy(duration: 0.1), value: down)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("tile.\(i)")
            .accessibilityAction { tap(i) }
    }

    /// The running total, sliding along the gap above the board with the finger: it never covers a tile.
    @ViewBuilder private func bubble(board: CGFloat) -> some View {
        if let finger, !locked, !selected.isEmpty {
            Text(ArithOp.text(total))
                .font(Theme.number(24))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background {
                    Capsule().fill(Self.gold)
                        .overlay(Capsule().fill(Theme.gradient(GameInfo.targetTotal.tint)).padding(2))
                        .shadow(color: GameInfo.targetTotal.tint.opacity(0.4), radius: 6, y: 3)
                }
                .fixedSize()
                .position(x: min(max(finger.x, 32), board - 32), y: -22)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// One touch. Touch-down acts exactly like a tap; then each tile the finger enters is
    /// added once, and sliding back onto the tile before the last one undoes the last pick.
    /// During the drag only a tile's inner 70% counts, so a diagonal stroke does not clip corners.
    private func stroke(cols: Int, side: CGFloat, spacing: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                let start = finger == nil
                if start { path = []; lastHit = nil; locked = false }
                finger = v.location
                guard !locked,
                      let i = index(at: v.location, cols: cols, side: side, spacing: spacing, inner: start ? 1 : 0.7),
                      i != lastHit else { return }
                lastHit = i
                if start {
                    if let k = selected.firstIndex(of: i) {
                        withAnimation(Theme.motion(.snappy(duration: 0.12))) { _ = selected.remove(at: k) }
                    } else if add(i) { path = [i] } else { locked = true }
                } else if path.count >= 2, path[path.count - 2] == i {
                    let last = path.removeLast()
                    withAnimation(Theme.motion(.snappy(duration: 0.12))) { selected.removeAll { $0 == last } }
                } else if !selected.contains(i) {
                    if add(i) { path.append(i) } else { locked = true }
                }
            }
            .onEnded { _ in
                finger = nil
                path = []
                lastHit = nil
                locked = false
            }
    }

    /// The tile under `p` when `p` lies inside the central `inner` fraction of it.
    private func index(at p: CGPoint, cols: Int, side: CGFloat, spacing: CGFloat, inner: CGFloat) -> Int? {
        let pitch = side + spacing
        guard p.x >= 0, p.y >= 0 else { return nil }
        let c = Int(p.x / pitch), r = Int(p.y / pitch)
        guard c < cols, r < cols else { return nil }
        let half = side * inner / 2
        guard abs(p.x - (CGFloat(c) * pitch + side / 2)) <= half,
              abs(p.y - (CGFloat(r) * pitch + side / 2)) <= half else { return nil }
        let i = r * cols + c
        return logic.tiles.indices.contains(i) ? i : nil
    }

    private func tap(_ i: Int) {
        if let k = selected.firstIndex(of: i) {
            withAnimation(Theme.motion(.snappy(duration: 0.12))) { _ = selected.remove(at: k) }
            return
        }
        add(i)
    }

    /// Adds a tile. Returns false when that reached or passed the target (picks are cleared).
    @discardableResult
    private func add(_ i: Int) -> Bool {
        withAnimation(Theme.motion(.snappy(duration: 0.12))) { selected.append(i) }
        if total > logic.target {
            session.wrong()
            withAnimation(Theme.motion(.snappy(duration: 0.18))) { selected = [] }
            return false
        } else if total == logic.target {
            session.correct(points: TargetTotalLogic.points(level: session.level, tilesUsed: selected.count))
            withAnimation(Theme.motion(.snappy(duration: 0.18))) {
                logic.replace(selected, level: session.level, using: &rng)
                selected = []
            }
            return false
        }
        return true
    }
}

/// A small flag on its pole: marks a picked tile by shape.
private struct PickedPennant: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(CGRect(x: r.minX, y: r.minY, width: 2, height: r.height))
        p.addLines([CGPoint(x: r.minX + 2, y: r.minY), CGPoint(x: r.maxX, y: r.minY + 0.33 * r.height), CGPoint(x: r.minX + 2, y: r.minY + 0.66 * r.height)])
        p.closeSubpath()
        return p
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct TargetTotalShake: ViewModifier {
    let trigger: Int
    func body(content: Content) -> some View {
        // Under Reduce Motion a miss still flashes and buzzes; it just does not shake.
        let still = Theme.reduceMotion
        return content.keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { view, x in
            view.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(-7, duration: 0.04)
                LinearKeyframe(6, duration: 0.05)
                LinearKeyframe(-3, duration: 0.04)
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}
