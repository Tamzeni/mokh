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
        // ~11 trials of ~5.3 s, 3 per level, measured mean walls hit 1.12/1.10/1.23/2.09 at L1-L4:
        // 12*(3*1*1.12 + 3*2*1.10 + 3*3*1.23 + 2*4*2.09) = 12*37.7 = 453, minus a miss
        refScore: 420,
        makeView: { AnyView(RicochetView(session: $0)) }
    )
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
    static func wallCount(level: Int) -> Int { min(2 + (level - 1) / 2, 10) }
    static func minHits(level: Int) -> Int { level >= 9 ? 3 : level >= 4 ? 2 : 1 }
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

    private let ballColor = Area.memory.color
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
                .background(Area.memory.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.memory.color.opacity(0.25), lineWidth: 1))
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
        case .memorise: return "Learn the walls"
        case .predict: return "Where does the ball roll out?"
        case .reveal: return picked == trial?.exit ? "Spot on" : "It rolled out here"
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
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.card)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                .frame(width: grid, height: grid)
                .position(x: total / 2, y: total / 2)
            Path { p in
                for i in 1..<n {
                    let o = ring + CGFloat(i) * c
                    p.move(to: CGPoint(x: o, y: ring)); p.addLine(to: CGPoint(x: o, y: ring + grid))
                    p.move(to: CGPoint(x: ring, y: o)); p.addLine(to: CGPoint(x: ring + grid, y: o))
                }
            }
            .stroke(Color.secondary.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
            Path { p in
                let h = c * 0.32
                for (cell, w) in t.walls {
                    let o = center(cell)
                    p.move(to: CGPoint(x: o.x - h, y: w == .slash ? o.y + h : o.y - h))
                    p.addLine(to: CGPoint(x: o.x + h, y: w == .slash ? o.y - h : o.y + h))
                }
            }
            // Walls as solid bars: lit to dark along their length, with a small drop shadow.
            .stroke(LinearGradient(colors: [Color.primary.opacity(0.62), Color.primary.opacity(0.85)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: max(5, c * 0.13), lineCap: .round))
            .shadow(color: .black.opacity(0.2), radius: 2, y: 1.5)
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
                        // An idle port: a shallow well.
                        s.fill(Color.primary.opacity(0.08))
                            .overlay(s.strokeBorder(Color.primary.opacity(0.10), lineWidth: 1))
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
        .accessibilityLabel(["Top", "Right", "Bottom", "Left"][side] + " edge, spot \(p % n + 1)")
    }

    private func portStyle(_ p: Int, _ t: RicochetLogic.Trial) -> (fill: Color, symbol: String?) {
        if stage == .reveal {
            if p == t.exit { return (Theme.good, "checkmark") }
            if p == picked { return (Theme.bad, "xmark") }
        }
        if p == t.entry && (stage != .memorise || t.showsEntryEarly) {
            return (ballColor, ["arrow.down", "arrow.left", "arrow.up", "arrow.right"][p / t.size])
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
