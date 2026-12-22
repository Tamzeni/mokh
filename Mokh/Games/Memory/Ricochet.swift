import SwiftUI

// Ricochet - memory. Paradigm: visuospatial working memory with mental path tracing
// (remember a layout of angled walls, then predict where a rolling ball leaves the board).

extension GameInfo {
    static let ricochet = GameInfo(
        id: "ricochet",
        name: String(localized: "Blind Bounce"),
        area: .memory,
        tagline: String(localized: "Learn the walls. Call where the ball exits."),
        symbol: "arrow.turn.down.right",
        howTo: [
            HowToStep(symbol: "square.grid.3x3", title: String(localized: "Learn the walls"),
                      text: String(localized: "Short angled walls flash up on the board, then hide.")),
            HowToStep(symbol: "arrow.turn.down.right", title: String(localized: "Follow the ball"),
                      text: String(localized: "A ball rolls in from the arrow. It runs straight and turns a corner every time it bounces off a wall.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Tap the exit"),
                      text: String(localized: "Tap the edge spot where the ball rolls out. Later: more walls, bigger boards and a shorter look.")),
        ],
        // ~11 trials of ~5.3 s, 3 per level, measured mean walls hit 1.23/2.13/2.27/2.20 at L1-L4:
        // 12*(3*1*1.23 + 3*2*2.13 + 3*3*2.27 + 2*4*2.20) = 12*54.5 = 654, minus a miss
        refScore: 610,
        makeView: { AnyView(RicochetView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x1C479A), ink: .dual(0x17356F, 0xA9CBFF),
                     backdrop: { GlasshouseBackdrop() }, icon: { GlasshouseIcon() })
    )
}

// MARK: - World: a glasshouse at night

/// The round-shouldered end wall of a glasshouse with the moon outside, and a potting bench along the bottom.
/// The frame is only uprights, level bars and wide curves: a straight slanted line would read as a wall to remember.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct GlasshouseBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xE6EEF9, 0x0A1530), tone(0xCFDDF0, 0x10244A)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let bar = tone(0xB9CBE3, 0x243E6B), bench = tone(0x9DB4D3, 0x2C4877), clay = tone(0xC9B3AE, 0x4A4159)
        let leafy = tone(0x93B5BE, 0x1D4A5C), shade = tone(0x7FA3B2, 0x163A4C)

        // The round-shouldered end wall, and the night seen through its glass.
        let transom: CGFloat = 0.33 * u
        func arch(_ inset: CGFloat) -> Path {
            Path(roundedRect: CGRect(x: inset * u, y: inset * u, width: w - 2 * inset * u, height: h + u), cornerRadius: (0.33 - inset) * u)
        }
        var glass = ctx
        glass.clip(to: arch(0.03))
        glass.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                   with: .linearGradient(Gradient(colors: [tone(0xF1F6FD, 0x0D1D40), tone(0xDCE8F6, 0x17325F)]),
                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        let moon = CGPoint(x: w - 0.14 * u, y: 0.43 * u), pale = tone(0xFFFFFF, 0x8FAEDD)
        glass.fill(Path(ellipseIn: CGRect(x: moon.x - 0.3 * u, y: moon.y - 0.3 * u, width: 0.6 * u, height: 0.6 * u)),
                   with: .radialGradient(Gradient(colors: [pale.opacity(0.45), pale.opacity(0)]), center: moon, startRadius: 0, endRadius: 0.3 * u))
        glass.fill(Path(ellipseIn: CGRect(x: moon.x - 0.075 * u, y: moon.y - 0.075 * u, width: 0.15 * u, height: 0.15 * u)),
                   with: .color(tone(0xFFFDF3, 0xBFD2F0)))
        let hills: [(x: CGFloat, rise: CGFloat, color: Color)] = [(0.2, 0.34, tone(0xCBDAED, 0x132A52)), (0.85, 0.27, tone(0xBFD1E7, 0x112547))]
        for hill in hills {
            glass.fill(Path(ellipseIn: CGRect(x: hill.x * w - 0.6 * w, y: h - hill.rise * u, width: 1.2 * w, height: 0.6 * u)), with: .color(hill.color))
        }

        // Glazing: two level bars, with uprights below the first so nothing crosses the score.
        var glazing = Path()
        var x: CGFloat = 0.1 * u
        while x < w / 2 {
            for side in [w / 2 - x, w / 2 + x] {
                glazing.addLines([CGPoint(x: side, y: transom), CGPoint(x: side, y: h)])
            }
            x += 0.2 * u
        }
        for y in [transom, h - 0.32 * u] {
            glazing.addLines([CGPoint(x: 0, y: y), CGPoint(x: w, y: y)])
        }
        glass.stroke(glazing, with: .color(bar), lineWidth: 0.007 * u)
        ctx.stroke(arch(0.03), with: .color(bar), lineWidth: 0.018 * u)

        // The bench, on square legs.
        let shelf: CGFloat = h - 0.075 * u
        ctx.fill(Path(CGRect(x: 0, y: shelf, width: w, height: 0.075 * u)), with: .color(tone(0xB4C8E1, 0x14294F)))
        ctx.fill(Path(CGRect(x: 0, y: shelf, width: w, height: 0.02 * u)), with: .color(bench))
        for x in [0.12 * u, w / 2 - 0.015 * u, w - 0.15 * u] {
            ctx.fill(Path(CGRect(x: x, y: shelf, width: 0.03 * u, height: 0.075 * u)), with: .color(bench))
        }

        // Pots on the bench: x from the nearest side, pot width, then leaves as tip, sideways bend and width.
        let broad: [(tip: CGPoint, bend: CGFloat, width: CGFloat)] = [
            (CGPoint(x: -0.13, y: 0.13), 0.05, 0.05), (CGPoint(x: 0.15, y: 0.1), -0.05, 0.05), (CGPoint(x: -0.07, y: 0.25), 0.03, 0.055),
            (CGPoint(x: 0.1, y: 0.22), -0.03, 0.055), (CGPoint(x: 0.01, y: 0.33), 0.01, 0.06)]
        let arching: [(tip: CGPoint, bend: CGFloat, width: CGFloat)] = [
            (CGPoint(x: -0.2, y: 0.05), 0.13, 0.025), (CGPoint(x: 0.17, y: 0.06), -0.13, 0.025), (CGPoint(x: -0.17, y: 0.19), 0.1, 0.028),
            (CGPoint(x: 0.14, y: 0.2), -0.1, 0.028), (CGPoint(x: -0.05, y: 0.31), 0.04, 0.03)]
        let sprout: [(tip: CGPoint, bend: CGFloat, width: CGFloat)] = [
            (CGPoint(x: -0.035, y: 0.05), 0.015, 0.022), (CGPoint(x: 0.035, y: 0.055), -0.015, 0.022)]
        let plants = [(x: 0.13 * u, pot: CGFloat(0.12), leaves: broad), (x: w - 0.15 * u, pot: 0.11, leaves: arching),
                      (x: w / 2 - 0.1 * u, pot: 0.06, leaves: sprout), (x: w / 2 + 0.1 * u, pot: 0.06, leaves: sprout)]
        for plant in plants {
            let pot: CGFloat = plant.pot
            let place = CGAffineTransform(a: u, b: 0, c: 0, d: -u, tx: plant.x, ty: shelf - 0.8 * pot * u)
            for (i, leaf) in plant.leaves.enumerated() {
                ctx.fill(blade(to: leaf.tip, bend: leaf.bend, width: leaf.width).applying(place), with: .color(i % 2 == 0 ? shade : leafy))
            }
            var body = Path(roundedRect: CGRect(x: -0.5 * pot, y: -0.2 * pot, width: pot, height: 0.24 * pot), cornerRadius: 0.05 * pot)
            body.addLines([CGPoint(x: -0.42 * pot, y: -0.2 * pot), CGPoint(x: 0.42 * pot, y: -0.2 * pot),
                           CGPoint(x: 0.32 * pot, y: -0.8 * pot), CGPoint(x: -0.32 * pot, y: -0.8 * pot)])
            body.closeSubpath()
            ctx.fill(body.applying(place), with: .color(clay))
        }

        // A bell jar over the seedling on the left.
        let jar = CGRect(x: w / 2 - 0.16 * u, y: shelf - 0.15 * u, width: 0.12 * u, height: 0.15 * u)
        var bell = Path()
        bell.move(to: CGPoint(x: jar.minX, y: jar.maxY))
        bell.addCurve(to: CGPoint(x: jar.maxX, y: jar.maxY), control1: CGPoint(x: jar.minX, y: jar.minY - 0.05 * u),
                      control2: CGPoint(x: jar.maxX, y: jar.minY - 0.05 * u))
        bell.closeSubpath()
        ctx.fill(bell, with: .color(pale.opacity(0.22)))
        ctx.stroke(bell, with: .color(bench), lineWidth: 0.005 * u)
    }

    /// A curved leaf from the origin to `tip`.
    private func blade(to tip: CGPoint, bend: CGFloat, width: CGFloat) -> Path {
        let length: CGFloat = max(hypot(tip.x, tip.y), 0.001)
        let nx: CGFloat = tip.y / length, ny: CGFloat = -tip.x / length
        func control(_ off: CGFloat) -> CGPoint { CGPoint(x: tip.x / 2 + nx * off, y: tip.y / 2 + ny * off) }
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: tip, control: control(-bend - width))
        p.addQuadCurve(to: .zero, control: control(-bend + width))
        return p
    }
}

/// A round-roofed glasshouse lit from inside, with one plant in it and the moon behind, on a midnight tile.
private struct GlasshouseIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let scale = CGAffineTransform(scaleX: s, y: s)
            let night = Color(rgb: 0x0E2453)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x2A5DB8), Color(rgb: 0x0C1F4B)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            ctx.fill(Path(ellipseIn: CGRect(x: 0.64, y: 0.1, width: 0.24, height: 0.24).applying(scale)), with: .color(Color(rgb: 0xDCE9FF)))

            func house(_ half: CGFloat) -> Path {
                var p = Path()
                p.move(to: CGPoint(x: 0.5 - half, y: 0.8))
                p.addLine(to: CGPoint(x: 0.5 - half, y: 0.54))
                p.addCurve(to: CGPoint(x: 0.5 + half, y: 0.54), control1: CGPoint(x: 0.5 - half, y: 0.12), control2: CGPoint(x: 0.5 + half, y: 0.12))
                p.addLine(to: CGPoint(x: 0.5 + half, y: 0.8))
                return p.applying(scale)
            }
            ctx.fill(house(0.35), with: .linearGradient(Gradient(colors: [Color(rgb: 0xFFF3C9), Color(rgb: 0xFFC768)]),
                                                        startPoint: CGPoint(x: 0, y: 0.22 * s), endPoint: CGPoint(x: 0, y: 0.8 * s)))
            var plant = Path()
            for side in [CGFloat(-1), 1] {
                plant.move(to: CGPoint(x: 0.5, y: 0.72))
                plant.addQuadCurve(to: CGPoint(x: 0.5 + side * 0.2, y: 0.45), control: CGPoint(x: 0.5 + side * 0.03, y: 0.47))
                plant.addQuadCurve(to: CGPoint(x: 0.5, y: 0.72), control: CGPoint(x: 0.5 + side * 0.22, y: 0.68))
            }
            ctx.fill(plant.applying(scale), with: .color(Color(rgb: 0x1F6A6B)))
            ctx.fill(Path(CGRect(x: 0.48, y: 0.64, width: 0.04, height: 0.16)).applying(scale), with: .color(Color(rgb: 0x1F6A6B)))
            ctx.stroke(house(0.35), with: .color(night), lineWidth: 0.05 * s)
            ctx.stroke(house(0.24), with: .color(night.opacity(0.75)), lineWidth: 0.025 * s)
            ctx.fill(Path(roundedRect: CGRect(x: 0.09, y: 0.78, width: 0.82, height: 0.08), cornerRadius: 0.03).applying(scale),
                     with: .color(Color(rgb: 0xDCE9FF)))
        }
    }
}

struct RicochetLogic {
    enum Wall: Equatable { case slash, backslash }

    struct Trial: Equatable {
        let level: Int
        let size: Int
        /// Cell index (row * size + col) to wall.
        let walls: [Int: Wall]
        /// Ports: top 0..<n (by column), right n..<2n (by row), bottom 2n..<3n, left 3n..<4n.
        let entry: Int
        let path: [Int]
        /// Wall cells struck, in order (a two-sided wall can be struck twice).
        let hits: [Int]
        let exit: Int
        let memorise: Double
        let showsEntryEarly: Bool

        var wallsHit: Int { Set(hits).count }
    }

    static func size(level: Int) -> Int { level <= 3 ? 4 : level <= 8 ? 5 : level <= 14 ? 6 : 7 }
    static func wallCount(level: Int) -> Int { min(3 + (level - 1) / 2, 10) }
    static func minHits(level: Int) -> Int { level >= 8 ? 3 : level >= 2 ? 2 : 1 }
    static func memorise(level: Int) -> Double { max(1.2, 2.5 - 0.08 * Double(level - 1)) }
    static func showsEntryEarly(level: Int) -> Bool { level < 8 }
    static func points(_ t: Trial) -> Int { 12 * t.level * max(1, t.wallsHit) }

    /// The first cell a ball from port `p` enters and its direction (y grows downwards).
    static func start(port p: Int, size n: Int) -> (row: Int, col: Int, dx: Int, dy: Int) {
        let i = p % n
        switch p / n {
        case 0: return (0, i, 0, 1)
        case 1: return (i, n - 1, -1, 0)
        case 2: return (n - 1, i, 0, -1)
        default: return (i, 0, 1, 0)
        }
    }

    static func trace(size n: Int, walls: [Int: Wall], entry: Int) -> (path: [Int], hits: [Int], exit: Int) {
        var (r, c, dx, dy) = start(port: entry, size: n)
        var path: [Int] = [], hits: [Int] = []
        // Each (cell, direction) state occurs at most once, so 4 n^2 steps always suffice.
        for _ in 0..<(4 * n * n + 4) {
            let cell = r * n + c
            path.append(cell)
            if let w = walls[cell] {
                hits.append(cell)
                (dx, dy) = w == .slash ? (-dy, -dx) : (dy, dx)
            }
            r += dy
            c += dx
            if r < 0 { return (path, hits, c) }
            if c >= n { return (path, hits, n + r) }
            if r >= n { return (path, hits, 2 * n + c) }
            if c < 0 { return (path, hits, 3 * n + r) }
        }
        return (path, hits, entry)
    }

    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let n = size(level: level), k = wallCount(level: level)
        for _ in 0..<200 {
            var walls: [Int: Wall] = [:]
            for cell in (0..<n * n).shuffled(using: &rng).prefix(k) {
                walls[cell] = Bool.random(using: &rng) ? .slash : .backslash
            }
            let t = make(level: level, walls: walls, entry: Int.random(in: 0..<4 * n, using: &rng))
            if t.wallsHit >= minHits(level: level) { return t }
        }
        return fallback(level: level, using: &rng)
    }

    /// A staircase of "\" walls from the top-left that the ball from the left of row 0 must strike.
    static func fallback<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let n = size(level: level), need = minHits(level: level)
        var walls: [Int: Wall] = [:]
        for j in 0..<need { walls[(j + 1) / 2 * n + j / 2] = .backslash }
        let free = (0..<n * n).filter { walls[$0] == nil }.shuffled(using: &rng)
        for cell in free.prefix(wallCount(level: level) - need) {
            walls[cell] = Bool.random(using: &rng) ? .slash : .backslash
        }
        return make(level: level, walls: walls, entry: 3 * n)
    }

    private static func make(level: Int, walls: [Int: Wall], entry: Int) -> Trial {
        let n = size(level: level)
        let r = trace(size: n, walls: walls, entry: entry)
        return Trial(level: level, size: n, walls: walls, entry: entry, path: r.path, hits: r.hits,
                     exit: r.exit, memorise: memorise(level: level), showsEntryEarly: showsEntryEarly(level: level))
    }

    /// Seconds the reveal roll takes: constant speed, clamped to 0.7-1.1 s.
    static func rollTime(_ t: Trial) -> Double { min(1.1, max(0.7, 0.08 * Double(t.path.count + 1))) }
}

struct RicochetView: View {
    let session: GameSession
    enum Stage { case memorise, predict, reveal }

    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: RicochetLogic.Trial?
    @State private var stage = Stage.memorise
    @State private var picked: Int?
    @State private var roll: CGFloat = 0
    @State private var round = 0
    @State private var rest = 0.0

    /// The ball and its trail are lamp amber: the only warm thing on the board, so neither blends into the blue walls.
    private let ballColor = Color.dual(0xC05A00, 0xFFBE55)
    /// Entry port: the same amber, dark enough for its white arrow in both modes.
    private let entryColor = Color(rgb: 0xB85600)
    private let frameColor = Color.dual(0xF6F9FE, 0x243F6E)
    private let barColor = Color.dual(0x9DB2CE, 0x3D5C90)
    private let wallColor = Color.dual(0x0F2453, 0xF2F7FF)
    /// Depth of the port ring. With 7 columns on a 385 pt board each port is (385 - 68) / 7 = 45 pt
    /// along the edge; its hit area reaches 44 pt deep by overlapping the board's outer cells.
    private let ring: CGFloat = 34
    private let hit: CGFloat = 44

    var body: some View {
        VStack(spacing: 12) {
            Text(prompt)
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.ricochet.ink.opacity(0.4), lineWidth: 1))
                .frame(height: 32)
            GeometryReader { geo in
                if let trial {
                    board(trial, side: min(geo.size.width, geo.size.height))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 16)
        .task(id: round) { await play() }
    }

    private var prompt: String {
        switch stage {
        case .memorise: return String(localized: "Learn the walls")
        case .predict: return String(localized: "Where does the ball roll out?")
        case .reveal: return picked == trial?.exit ? String(localized: "Spot on") : String(localized: "It rolled out here")
        }
    }

    // MARK: Board

    private func board(_ t: RicochetLogic.Trial, side: CGFloat) -> some View {
        let n = t.size
        let c = min((side - 2 * ring) / CGFloat(n), 72)
        let grid = CGFloat(n) * c
        let total = 2 * ring + grid
        let center = { (cell: Int) in CGPoint(x: ring + (CGFloat(cell % n) + 0.5) * c, y: ring + (CGFloat(cell / n) + 0.5) * c) }
        let route = [portCenter(t.entry, n: n, c: c)] + t.path.map(center) + [portCenter(t.exit, n: n, c: c)]
        let ball = c * 0.36
        return ZStack {
            sash(n: n, c: c, total: total)
            Path { p in
                let h = c * 0.32
                for (cell, w) in t.walls {
                    let o = center(cell)
                    p.move(to: CGPoint(x: o.x - h, y: w == .slash ? o.y + h : o.y - h))
                    p.addLine(to: CGPoint(x: o.x + h, y: w == .slash ? o.y - h : o.y + h))
                }
            }
            // Walls as solid bars in the strongest contrast on the board. Only this path ever draws them.
            .stroke(wallColor, style: StrokeStyle(lineWidth: max(6, c * 0.15), lineCap: .round))
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1.5)
            .opacity(stage == .predict ? 0 : 1)
            // The trail: a wide faint stroke for a glow, a thinner gradient core on top.
            // `.trim` (not trimmedPath) so the trail animates with `roll`.
            let trail = Path { p in p.addLines(route) }
            trail.trim(from: 0, to: roll)
                .stroke(ballColor.opacity(0.12), style: StrokeStyle(lineWidth: ball * 0.9, lineCap: .round, lineJoin: .round))
            trail.trim(from: 0, to: roll)
                .stroke(Theme.gradient(ballColor).opacity(0.55), style: StrokeStyle(lineWidth: ball * 0.35, lineCap: .round, lineJoin: .round))
            Circle()
                .fill(RadialGradient(colors: [ballColor.lit, ballColor.deep], center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: 0, endRadius: ball * 0.7))
                .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 1))
                .shadow(color: ballColor.opacity(0.5), radius: 4, y: 2)
                .frame(width: ball, height: ball)
                .modifier(RollAlong(route: route, progress: roll))
                .opacity(stage == .reveal ? 1 : 0)
            ForEach(0..<4 * n, id: \.self) { p in port(p, t, c: c, total: total) }
        }
        .frame(width: total, height: total)
    }

    /// The board seen from above: one glass pane per cell in a painted sash. Every pane is the same, and all lines
    /// are level or upright, so the empty board says nothing about where the walls were.
    private func sash(n: Int, c: CGFloat, total: CGFloat) -> some View {
        let s = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return ZStack {
            s.fill(frameColor)
                .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
                .overlay(s.strokeBorder(barColor, lineWidth: 1.5))
            Rectangle().fill(barColor).padding(ring - 2)
            Path { p in
                for cell in 0..<n * n {
                    let pane = CGRect(x: ring + CGFloat(cell % n) * c, y: ring + CGFloat(cell / n) * c, width: c, height: c)
                    p.addRoundedRect(in: pane.insetBy(dx: 1, dy: 1), cornerSize: CGSize(width: 3, height: 3))
                }
            }
            .fill(LinearGradient(colors: [.dual(0xEDF4FD, 0x1A3159), .dual(0xD6E4F5, 0x112242)], startPoint: .top, endPoint: .bottom))
        }
    }

    private func portCenter(_ p: Int, n: Int, c: CGFloat) -> CGPoint {
        let along = ring + (CGFloat(p % n) + 0.5) * c, far = ring * 1.5 + CGFloat(n) * c
        switch p / n {
        case 0: return CGPoint(x: along, y: ring / 2)
        case 1: return CGPoint(x: far, y: along)
        case 2: return CGPoint(x: along, y: far)
        default: return CGPoint(x: ring / 2, y: along)
        }
    }

    private func port(_ p: Int, _ t: RicochetLogic.Trial, c: CGFloat, total: CGFloat) -> some View {
        let n = t.size, side = p / n
        let along = ring + (CGFloat(p % n) + 0.5) * c
        let vertical = side == 0 || side == 2
        // The button spans `hit` pt from the outer edge; the drawn port sits in the outer `ring` pt.
        let shift = (hit - ring) / 2
        let (x, y, ox, oy): (CGFloat, CGFloat, CGFloat, CGFloat) = switch side {
        case 0: (along, hit / 2, 0, -shift)
        case 1: (total - hit / 2, along, shift, 0)
        case 2: (along, total - hit / 2, 0, shift)
        default: (hit / 2, along, -shift, 0)
        }
        let style = portStyle(p, t)
        let mark = min(c, ring) * 0.78
        let s = RoundedRectangle(cornerRadius: mark * 0.3, style: .continuous)
        let shakes = stage == .reveal && p == picked && p != t.exit && !Theme.reduceMotion
        return Button { tap(p) } label: {
            ZStack {
                Color.clear
                Group {
                    if let symbol = style.symbol {
                        // A lit port: gradient face on a darker lip.
                        s.fill(Theme.gradient(style.fill))
                            .overlay(s.strokeBorder(.white.opacity(0.25), lineWidth: 1))
                            .background(s.fill(style.fill.deep.mix(with: .black, by: 0.2)).offset(y: 2))
                            .overlay {
                                Image(systemName: symbol)
                                    .font(.system(size: mark * 0.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
                            }
                    } else {
                        // An idle port: a closed louvre vent, the same on every side.
                        s.fill(Color.dual(0xD3E0F1, 0x15294D))
                            .overlay(Louvres().stroke(barColor, style: StrokeStyle(lineWidth: 2, lineCap: .round)))
                            .overlay(s.strokeBorder(Color.dual(0x6F88AC, 0x7391C4), lineWidth: 1))
                    }
                }
                .frame(width: mark, height: mark)
                .keyframeAnimator(initialValue: 0.0, trigger: picked) { v, x in
                    v.offset(x: shakes ? x : 0)
                } keyframes: { _ in
                    KeyframeTrack {
                        LinearKeyframe(5, duration: 0.04)
                        LinearKeyframe(-5, duration: 0.06)
                        LinearKeyframe(3, duration: 0.04)
                        LinearKeyframe(0, duration: 0.04)
                    }
                }
                .offset(x: ox, y: oy)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Sink())
        .frame(width: vertical ? c : hit, height: vertical ? hit : c)
        .position(x: x, y: y)
        .accessibilityIdentifier("port.\(p)")
        .accessibilityLabel(portLabel(side: side, spot: p % n + 1))
    }

    private func portLabel(side: Int, spot: Int) -> String {
        switch side {
        case 0: return String(localized: "Top edge, spot \(spot)")
        case 1: return String(localized: "Right edge, spot \(spot)")
        case 2: return String(localized: "Bottom edge, spot \(spot)")
        default: return String(localized: "Left edge, spot \(spot)")
        }
    }

    private struct Louvres: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            for f in [CGFloat(0.3), 0.5, 0.7] {
                p.move(to: CGPoint(x: rect.minX + 0.24 * rect.width, y: rect.minY + f * rect.height))
                p.addLine(to: CGPoint(x: rect.maxX - 0.24 * rect.width, y: rect.minY + f * rect.height))
            }
            return p
        }
    }

    private func portStyle(_ p: Int, _ t: RicochetLogic.Trial) -> (fill: Color, symbol: String?) {
        if stage == .reveal {
            if p == t.exit { return (Theme.good, "checkmark") }
            if p == picked { return (Theme.bad, "xmark") }
        }
        if p == t.entry && (stage != .memorise || t.showsEntryEarly) {
            return (entryColor, ["arrow.down", "arrow.left", "arrow.up", "arrow.right"][p / t.size])
        }
        return (.clear, nil)
    }

    /// Ports sink 2 pt while touched.
    private struct Sink: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .offset(y: configuration.isPressed ? 2 : 0)
                .animation(.snappy(duration: 0.1), value: configuration.isPressed)
        }
    }

    // MARK: Flow

    private func play() async {
        if round > 0 {
            guard await session.sleep(rest) else { return }
        }
        let t = RicochetLogic.trial(level: session.level, using: &rng)
        roll = 0
        withAnimation(Theme.motion(.snappy(duration: 0.2))) {
            trial = t
            picked = nil
            stage = .memorise
        }
        guard await session.sleep(t.memorise) else { return }
        withAnimation(Theme.motion(.snappy(duration: 0.15))) { stage = .predict }
    }

    private func tap(_ p: Int) {
        guard stage == .predict, let t = trial else { return }
        let ok = p == t.exit
        if ok { session.correct(points: RicochetLogic.points(t)) } else { session.wrong() }
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            picked = p
            stage = .reveal
        }
        let time = RicochetLogic.rollTime(t)
        // Linear on purpose: the ball rolls at a constant speed.
        withAnimation(.linear(duration: time)) { roll = 1 }
        rest = max(ok ? 0.9 : 1.3, time + (ok ? 0.2 : 0.5))
        round += 1
    }
}

/// Places a view at `progress` (0-1) of the way along a polyline, by length.
private struct RollAlong: ViewModifier, Animatable {
    let route: [CGPoint]
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.position(point)
    }

    private var point: CGPoint {
        guard var prev = route.first else { return .zero }
        let lengths = zip(route, route.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        var left = progress * lengths.reduce(0, +)
        for (next, len) in zip(route.dropFirst(), lengths) {
            if left <= len, len > 0 {
                let f = left / len
                return CGPoint(x: prev.x + (next.x - prev.x) * f, y: prev.y + (next.y - prev.y) * f)
            }
            left -= len
            prev = next
        }
        return prev
    }
}
