import SwiftUI

// Tracker - attention. Paradigm: multiple-object tracking.

extension GameInfo {
    static let tracker = GameInfo(
        id: "tracker",
        name: String(localized: "Shell Game"),
        area: .attention,
        tagline: String(localized: "Track the marked dots through the shuffle."),
        symbol: "point.3.connected.trianglepath.dotted",
        howTo: [
            HowToStep(symbol: "circle.circle.fill", title: String(localized: "Mark the targets"),
                      text: String(localized: "Some dots light up for a moment. Those are yours.")),
            HowToStep(symbol: "scope", title: String(localized: "Follow them"),
                      text: String(localized: "Every dot turns the same and the shuffle starts. Keep your eyes on yours.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Find them again"),
                      text: String(localized: "When the dots stop, tap every target. One wrong tap ends the round. Later: more targets, more dots, more speed.")),
        ],
        refScore: 1400, // ~9 trials of ~6.5 s, all correct at levels 1,1,1,2,2,2,3,3,3 (sum 18), k = 2: 18 x 40 x 2
        makeView: { AnyView(TrackerView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x0A5A66), ink: .dual(0x08424D, 0x93E1E4),
                     backdrop: { RockPoolBackdrop() }, icon: { RockPoolIcon() })
    )
}

// MARK: - World: a rock pool

/// A tide pool from straight above: still water, a sand bank along the bottom, weathered rocks in its corners
/// with weed fanning out from under them. Plants and stones only. The loose stones stay on the sand and are flat, uneven
/// ovals, so none of them passes for a round piece of the board.
private struct RockPoolBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xDCECE8, 0x0B1D21), tone(0xA3CDCE, 0x123B42)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        // `side` is 1 on the left and -1 on the right; x runs inward from that edge, y up from the bottom, in units of u.
        func at(_ side: CGFloat, _ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: side > 0 ? x * u : w - x * u, y: h - y * u)
        }

        // The shore in three steps: shallows, wet sand, dry sand.
        func bank(_ grow: CGFloat) -> Path {
            var p = Path()
            p.move(to: at(1, 0, 0))
            p.addLine(to: at(1, 0, 0.56 + grow))
            p.addCurve(to: at(1, 0.34, 0.15 + grow), control1: at(1, 0.13 + grow, 0.5 + grow), control2: at(1, 0.12 + grow, 0.2 + grow))
            p.addCurve(to: at(-1, 0.36, 0.12 + grow), control1: at(1, 0.5, 0.11 + grow), control2: at(-1, 0.5, 0.05 + grow))
            p.addCurve(to: at(-1, 0, 0.68 + grow), control1: at(-1, 0.14 + grow, 0.21 + grow), control2: at(-1, 0.2 + grow, 0.56 + grow))
            p.addLine(to: at(-1, 0, 0))
            p.closeSubpath()
            return p
        }
        ctx.fill(bank(0.07), with: .color(tone(0xBEDDD8, 0x1A4A50)))
        ctx.fill(bank(0.022), with: .color(tone(0xD3C7A8, 0x3A4A44)))
        ctx.fill(bank(0), with: .color(tone(0xEADFC4, 0x4C5449)))

        // The far shore just shows in the top corners, quiet enough to sit behind the score and time.
        for (side, reach) in [(CGFloat(1), CGFloat(0.2)), (-1, 0.27)] {
            for (grow, color) in [(CGFloat(0.06), tone(0xD0E5E0, 0x10292E)), (0, tone(0xE6E3D0, 0x1C3032))] {
                var corner = Path()
                corner.move(to: at(side, 0, h / u))
                corner.addLine(to: at(side, reach * 1.25 + grow, h / u))
                corner.addCurve(to: at(side, 0, h / u - reach - grow),
                                control1: at(side, reach * 0.8 + grow, h / u - 0.55 * reach - grow),
                                control2: at(side, 0.25 * reach + grow, h / u - 0.5 * reach - grow))
                corner.closeSubpath()
                ctx.fill(corner, with: .color(color))
            }
        }

        // Weed fanning out from under the rocks: broad olive ribbons and a forked rust-red kind.
        func ribbon(_ side: CGFloat, _ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat, _ color: Color) {
            // A point `along` the ribbon and `off` to its side, as fractions of its length.
            func bend(_ along: CGFloat, _ off: CGFloat) -> CGPoint { at(side, x + along * dx - off * dy, y + along * dy + off * dx) }
            var leaf = Path()
            leaf.move(to: bend(0, 0))
            leaf.addCurve(to: bend(1, 0), control1: bend(0.35, 0.24), control2: bend(0.65, -0.14))
            leaf.addCurve(to: bend(0, 0), control1: bend(0.6, -0.32), control2: bend(0.3, 0.04))
            ctx.fill(leaf, with: .color(color))
        }
        func sprig(_ side: CGFloat, _ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat, _ color: Color) {
            func bend(_ along: CGFloat, _ off: CGFloat) -> CGPoint { at(side, x + along * dx - off * dy, y + along * dy + off * dx) }
            var twigs = Path()
            twigs.addLines([bend(0, 0), bend(0.45, 0.04), bend(0.72, -0.03), bend(1, 0.05)])
            twigs.addLines([bend(0.45, 0.04), bend(0.68, 0.24), bend(0.92, 0.28)])
            twigs.addLines([bend(0.68, 0.24), bend(0.76, 0.42)])
            twigs.addLines([bend(0.3, 0.03), bend(0.52, -0.2), bend(0.8, -0.25)])
            twigs.addLines([bend(0.52, -0.2), bend(0.6, -0.38)])
            ctx.stroke(twigs, with: .color(color), style: StrokeStyle(lineWidth: 0.018 * u, lineCap: .round, lineJoin: .round))
        }
        let olive = tone(0x86A07A, 0x4F7358), moss = tone(0xA3B78C, 0x3E604C), rust = tone(0xC59A84, 0x7C5A50)
        ribbon(-1, 0.04, 0.36, 0.05, 0.34, moss)
        ribbon(-1, 0.08, 0.36, 0.2, 0.27, olive)
        ribbon(-1, 0.1, 0.32, 0.29, 0.11, moss)
        sprig(-1, 0.2, 0.16, 0.24, 0.1, rust)
        ribbon(1, 0.03, 0.3, 0.07, 0.3, olive)
        sprig(1, 0.1, 0.28, 0.17, 0.17, rust)
        ribbon(1, 0.1, 0.2, 0.26, 0.09, moss)

        // Rocks: a dark foot, the slab, and a paler worn top.
        func rock(_ side: CGFloat, _ corners: [(x: CGFloat, y: CGFloat)]) {
            let mid = (x: corners.map(\.x).reduce(0, +) / CGFloat(corners.count), y: corners.map(\.y).reduce(0, +) / CGFloat(corners.count))
            let steps: [(size: CGFloat, lift: CGFloat, color: Color)] =
                [(1.08, -0.012, tone(0x8E9A92, 0x1B2D2E)), (1, 0, tone(0xA9B2A8, 0x34494A)), (0.68, 0.016, tone(0xBFC6BA, 0x435A59))]
            for step in steps {
                let ring = corners.map { at(side, mid.x + ($0.x - mid.x) * step.size, mid.y + ($0.y - mid.y) * step.size + step.lift) }
                var slab = Path()
                // Round every corner off: curve through the edge midpoints.
                for i in ring.indices {
                    let a = ring[i], b = ring[(i + 1) % ring.count]
                    let half = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                    if i == 0 { slab.move(to: half) } else { slab.addQuadCurve(to: half, control: a) }
                    if i == ring.count - 1 {
                        slab.addQuadCurve(to: CGPoint(x: (b.x + ring[1].x) / 2, y: (b.y + ring[1].y) / 2), control: b)
                    }
                }
                ctx.fill(slab, with: .color(step.color))
            }
        }
        rock(-1, [(-0.1, 0.44), (0.12, 0.42), (0.17, 0.28), (0.07, 0.2), (-0.1, 0.22)])
        rock(-1, [(-0.06, 0.27), (0.17, 0.27), (0.3, 0.13), (0.24, -0.05), (-0.06, -0.05)])
        rock(1, [(-0.08, 0.38), (0.1, 0.36), (0.19, 0.2), (0.12, -0.04), (-0.08, -0.04)])

        // Flat stones on the dry sand, close to the rocks.
        let stones: [(side: CGFloat, x: CGFloat, y: CGFloat, long: CGFloat, tilt: CGFloat, color: Color)] = [
            (1, 0.25, 0.05, 0.085, 0.2, tone(0xC4B59A, 0x66695A)), (1, 0.32, 0.085, 0.045, -0.4, tone(0xA9B2A8, 0x3A4E4D)),
            (1, 0.35, 0.03, 0.055, -0.1, tone(0xD6BBA4, 0x75655A)), (-1, 0.34, 0.035, 0.075, -0.25, tone(0xD6BBA4, 0x75655A)),
            (-1, 0.42, 0.06, 0.04, 0.3, tone(0xA9B2A8, 0x3A4E4D)), (-1, 0.44, 0.02, 0.05, 0.05, tone(0xC4B59A, 0x66695A)),
        ]
        for s in stones {
            let c = at(s.side, s.x, s.y), long: CGFloat = s.long * u
            let place = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: s.tilt)
            ctx.fill(Path(ellipseIn: CGRect(x: -long / 2, y: -long * 0.26, width: long, height: long * 0.52)).applying(place), with: .color(s.color))
        }
    }
}

/// Five pebbles in a pool held by a sandy rim, two of them lit, with a ribbon of weed reaching in.
private struct RockPoolIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.clip(to: tile)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xF2E4C4), Color(rgb: 0xD3BC90)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            var pool = Path()
            pool.move(to: pt(0.1, 0.42))
            pool.addCurve(to: pt(0.56, 0.08), control1: pt(0.1, 0.16), control2: pt(0.32, 0.07))
            pool.addCurve(to: pt(0.92, 0.5), control1: pt(0.82, 0.09), control2: pt(0.93, 0.26))
            pool.addCurve(to: pt(0.46, 0.92), control1: pt(0.91, 0.78), control2: pt(0.72, 0.93))
            pool.addCurve(to: pt(0.1, 0.42), control1: pt(0.2, 0.91), control2: pt(0.1, 0.7))
            ctx.fill(pool, with: .linearGradient(Gradient(colors: [Color(rgb: 0x137888), Color(rgb: 0x063D47)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: s)))
            var weed = Path()
            weed.move(to: pt(0.98, 1))
            weed.addCurve(to: pt(0.8, 0.5), control1: pt(0.72, 0.92), control2: pt(0.9, 0.7))
            weed.addCurve(to: pt(1, 0.84), control1: pt(1, 0.62), control2: pt(0.92, 0.74))
            ctx.fill(weed, with: .color(Color(rgb: 0x7FA25F)))
            func ring(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: (x - r) * s, y: (y - r) * s, width: 2 * r * s, height: 2 * r * s))
            }
            for (x, y) in [(0.66, 0.27), (0.27, 0.56), (0.37, 0.78)] as [(CGFloat, CGFloat)] {
                ctx.fill(ring(x, y, 0.09), with: .color(Color(rgb: 0xB9C4BE)))
            }
            for (x, y) in [(0.38, 0.31), (0.6, 0.6)] as [(CGFloat, CGFloat)] {
                ctx.fill(ring(x, y, 0.09), with: .color(Color(rgb: 0x8FF0EE)))
                ctx.stroke(ring(x, y, 0.145), with: .color(Color(rgb: 0x8FF0EE)), lineWidth: 0.035 * s)
            }
        }
    }
}

struct TrackerLogic {
    struct Dot {
        var start: CGPoint
        var velocity: CGVector
    }

    struct Trial {
        var dots: [Dot]
        var targets: Set<Int>
        /// Seconds of motion; the dots stop at this time.
        var duration: TimeInterval
        var size: CGSize

        func positions(at t: TimeInterval) -> [CGPoint] {
            dots.map { d in
                CGPoint(x: TrackerLogic.bounce(d.start.x + d.velocity.dx * t, within: size.width),
                        y: TrackerLogic.bounce(d.start.y + d.velocity.dy * t, within: size.height))
            }
        }
    }

    static let radius: CGFloat = 16
    /// Minimum centre distance at the start and at the stop, so each dot has its own 48 pt hit target.
    static let minGap: CGFloat = 48

    static func targetCount(level: Int) -> Int { min(2 + (level - 1) / 5, 5) }
    static func dotCount(level: Int) -> Int { min(6 + (level - 1) * 6 / 19, 12) }
    /// Points per second.
    static func speed(level: Int) -> Double { 80 + Double(level - 1) * 8 }
    static func trackTime(level: Int) -> TimeInterval { 3 + Double(level - 1) * 0.1 }
    /// About 8 s of work per trial, so a trial is worth several fast answers in other games.
    static func points(targets: Int, level: Int) -> Int { 40 * targets * level }

    /// Position on a segment of `length` for a dot that bounces off both ends (a triangle wave).
    static func bounce(_ p: CGFloat, within length: CGFloat) -> CGFloat {
        let span = length - 2 * radius
        guard span > 0 else { return length / 2 }
        var m = (p - radius).truncatingRemainder(dividingBy: 2 * span)
        if m < 0 { m += 2 * span }
        return radius + (m <= span ? m : 2 * span - m)
    }

    static func separated(_ ps: [CGPoint]) -> Bool {
        for i in ps.indices {
            for j in ps.indices where j > i {
                if hypot(ps[i].x - ps[j].x, ps[i].y - ps[j].y) < minGap { return false }
            }
        }
        return true
    }

    /// `size` must comfortably fit 12 dots `minGap` apart (the view waits for at least 280 x 280).
    static func make<R: RandomNumberGenerator>(level: Int, size: CGSize, using rng: inout R) -> Trial {
        let n = dotCount(level: level), speed = speed(level: level), base = trackTime(level: level)
        while true {
            var starts: [CGPoint] = []
            var tries = 0
            while starts.count < n && tries < 4000 {
                tries += 1
                let p = CGPoint(x: Double.random(in: radius...(size.width - radius), using: &rng),
                                y: Double.random(in: radius...(size.height - radius), using: &rng))
                if starts.allSatisfy({ hypot($0.x - p.x, $0.y - p.y) >= minGap }) { starts.append(p) }
            }
            guard starts.count == n else { continue }
            var dots: [Dot] = []
            for p in starts {
                let a = Double.random(in: 0..<(2 * .pi), using: &rng)
                dots.append(Dot(start: p, velocity: CGVector(dx: cos(a) * speed, dy: sin(a) * speed)))
            }
            let targets = Set((0..<n).shuffled(using: &rng).prefix(targetCount(level: level)))
            var trial = Trial(dots: dots, targets: targets, duration: base, size: size)
            // Stop at the first moment near the planned time when no two dots overlap.
            for step in 0...40 {
                trial.duration = base + Double(step) * 0.05
                if separated(trial.positions(at: trial.duration)) { return trial }
            }
        }
    }
}

struct TrackerView: View {
    enum Phase { case show, move, answer, result }

    /// Wall-clock time for smooth 60 fps motion that stands still while the round is paused.
    struct MotionClock {
        private var origin = Date()
        private var pausedAt: Date?

        func time(_ now: Date) -> TimeInterval { (pausedAt ?? now).timeIntervalSince(origin) }
        mutating func pause() { if pausedAt == nil { pausedAt = Date() } }
        mutating func resume() {
            guard let p = pausedAt else { return }
            origin += Date().timeIntervalSince(p)
            pausedAt = nil
        }
    }

    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: TrackerLogic.Trial?
    @State private var phase = Phase.show
    @State private var picks: [Int] = []
    @State private var won = false
    @State private var clock = MotionClock()
    @State private var field: CGSize = .zero
    @State private var serial = 0

    var body: some View {
        VStack(spacing: 12) {
            Text(prompt)
                .font(Theme.body())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(GameInfo.tracker.ink)
                .frame(height: 24)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.tracker.ink.opacity(0.3), lineWidth: 1))
            ZStack {
                TimelineView(.animation(paused: phase != .move || !session.isRunning)) { tl in
                    let t = time(at: tl.date)
                    Canvas { ctx, _ in draw(&ctx, at: t) }
                }
                if phase == .answer, let trial { answerButtons(trial) }
            }
            // The pool sits on the static background, so the per-frame canvas never redraws it.
            .background { PoolBasin() }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { field = $0 }
        }
        .padding(16)
        .onChange(of: session.isRunning) { _, running in
            if running { clock.resume() } else { clock.pause() }
        }
        .task(id: serial) { await step() }
    }

    /// The board: clear water inside a sandy rim. The rim lies outside the field, so the pebbles keep all of it.
    /// The marks on the water are thin open lines, nothing round.
    private struct PoolBasin: View {
        var body: some View {
            let water = LinearGradient(colors: [.dual(0xE4F3F1, 0x12363D), .dual(0xC9E4E4, 0x0C272E)], startPoint: .top, endPoint: .bottom)
            Theme.shape.inset(by: -6).fill(Color.dual(0xE2D3B0, 0x56594A))
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                .overlay(Theme.shape.inset(by: -2).fill(Color.dual(0xBFAE88, 0x353D36)))
                .overlay(Theme.shape.fill(water))
                .overlay {
                    Canvas { ctx, size in
                        var ripples = Path()
                        for (x, y, len) in [(0.1, 0.12, 0.26), (0.62, 0.2, 0.3), (0.3, 0.36, 0.22), (0.06, 0.56, 0.24),
                                            (0.66, 0.5, 0.26), (0.36, 0.72, 0.3), (0.72, 0.84, 0.2), (0.1, 0.88, 0.2)] as [(CGFloat, CGFloat, CGFloat)] {
                            let a = CGPoint(x: x * size.width, y: y * size.height), run = len * size.width / 2
                            ripples.move(to: a)
                            ripples.addQuadCurve(to: CGPoint(x: a.x + run, y: a.y), control: CGPoint(x: a.x + run / 2, y: a.y - 9))
                            ripples.addQuadCurve(to: CGPoint(x: a.x + 2 * run, y: a.y), control: CGPoint(x: a.x + run * 1.5, y: a.y + 9))
                        }
                        ctx.stroke(ripples, with: .color(.dual(0xF4FBFA, 0x1B454C)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    }
                }
        }
    }

    private var prompt: String {
        guard let trial else { return " " }
        let k = trial.targets.count
        switch phase {
        case .show: return String(localized: "Lock on to the \(k) lit dots")
        case .move: return String(localized: "Keep tracking")
        case .answer: return String(localized: "Tap the \(k) dots (\(picks.count) of \(k))")
        case .result: return won ? String(localized: "All found") : String(localized: "These were yours")
        }
    }

    private func time(at date: Date) -> TimeInterval {
        guard let trial else { return 0 }
        switch phase {
        case .show: return 0
        case .move: return min(clock.time(date), trial.duration)
        case .answer, .result: return trial.duration
        }
    }

    private func draw(_ ctx: inout GraphicsContext, at t: TimeInterval) {
        guard let trial else { return }
        let ink = GameInfo.tracker.ink
        func shades(_ c: Color) -> Gradient { Gradient(colors: [c.lit, c, c.deep]) }
        // One shading for every unmarked pebble, so nothing can give a target away while they move.
        let stone = shades(.dual(0x80786C, 0x868C88))
        for (i, p) in trial.positions(at: t).enumerated() {
            let isTarget = trial.targets.contains(i), isPicked = phase != .move && picks.contains(i)
            // A picked pebble pops up slightly. Drawing only: the 48 pt hit targets are separate buttons.
            let r = TrackerLogic.radius * (isPicked ? 1.12 : 1)
            let rect = CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)
            var fill = stone
            var ringed = false
            switch phase {
            case .show:
                if isTarget { fill = shades(ink); ringed = true }
            case .move:
                break
            case .answer, .result:
                if isPicked {
                    fill = shades(isTarget ? Theme.good : Theme.bad)
                } else if phase == .result && isTarget {
                    ringed = true
                }
            }
            // A smooth wet pebble: shadow on the pool floor, body lit from the top left, one soft glint.
            // Plain fills, no filters, so 12 of them stay cheap at 60 fps.
            ctx.fill(Path(ellipseIn: rect.offsetBy(dx: 1.5, dy: 3.5)), with: .color(.black.opacity(0.18)))
            ctx.fill(Path(ellipseIn: rect),
                     with: .radialGradient(fill, center: CGPoint(x: p.x - r * 0.35, y: p.y - r * 0.4), startRadius: 0, endRadius: r * 1.6))
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.6, y: p.y - r * 0.7, width: r * 0.7, height: r * 0.36)),
                     with: .color(.white.opacity(0.3)))
            if ringed {
                let halo = Path(ellipseIn: rect.insetBy(dx: -6, dy: -6))
                ctx.stroke(halo, with: .color(ink.opacity(0.25)), lineWidth: 8)
                ctx.stroke(halo, with: .color(ink), lineWidth: 3)
            }
            if isPicked {
                // A tick or a cross, so right and wrong do not rest on green and red alone.
                var mark = Path()
                if isTarget {
                    mark.addLines([CGPoint(x: p.x - 6, y: p.y + 0.5), CGPoint(x: p.x - 1.5, y: p.y + 5), CGPoint(x: p.x + 6.5, y: p.y - 5)])
                } else {
                    mark.addLines([CGPoint(x: p.x - 5, y: p.y - 5), CGPoint(x: p.x + 5, y: p.y + 5)])
                    mark.addLines([CGPoint(x: p.x + 5, y: p.y - 5), CGPoint(x: p.x - 5, y: p.y + 5)])
                }
                ctx.stroke(mark, with: .color(.white), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            }
        }
    }

    private func answerButtons(_ trial: TrackerLogic.Trial) -> some View {
        let ps = trial.positions(at: trial.duration)
        return ForEach(ps.indices, id: \.self) { i in
            Button { pick(i) } label: {
                Color.clear
                    .frame(width: TrackerLogic.minGap, height: TrackerLogic.minGap)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .position(ps[i])
            .accessibilityLabel("Dot \(i + 1)")
            .accessibilityIdentifier(trial.targets.contains(i) ? "tracker.target.\(i)" : "tracker.dot.\(i)")
        }
    }

    private func pick(_ i: Int) {
        guard phase == .answer, let trial, !picks.contains(i) else { return }
        picks.append(i)
        if !trial.targets.contains(i) {
            session.wrong()
            won = false
        } else if picks.count == trial.targets.count {
            session.correct(points: TrackerLogic.points(targets: trial.targets.count, level: session.level))
            won = true
        } else {
            return
        }
        phase = .result
        serial += 1
    }

    private func step() async {
        if phase == .result {
            guard await session.sleep(won ? 0.5 : 1.1) else { return }
        }
        while field.width < 280 || field.height < 280 {
            guard await session.sleep(0.05) else { return }
        }
        let t = TrackerLogic.make(level: session.level, size: field, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            trial = t
            picks = []
            phase = .show
        }
        guard await session.sleep(1.5) else { return }
        clock = MotionClock()
        if !session.isRunning { clock.pause() }
        phase = .move
        guard await session.sleep(t.duration) else { return }
        phase = .answer
    }
}
