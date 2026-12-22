import SwiftUI

// Fill Line (id pourOver) - attention. Divided attention: several energy cells charge at once from
// glowing emitter nodes; cut each charge while its level sits inside the marked band.

extension GameInfo {
    static let pourOver = GameInfo(
        id: "pourOver",
        name: String(localized: "Fill Line"),
        area: .attention,
        tagline: String(localized: "Cut every charge right on the line."),
        symbol: "bolt.batteryblock.fill",
        howTo: [
            HowToStep(symbol: "bolt.batteryblock.fill", title: String(localized: "Cells are charging"),
                      text: String(localized: "Every cell charges at its own pace. The brackets beside it mark where the charge should stop.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Tap to cut"),
                      text: String(localized: "Tap a cell while the glow sits inside its brackets. Too low, too high or overloaded is a miss.")),
            HowToStep(symbol: "bolt.horizontal.fill", title: String(localized: "Juggle them all"),
                      text: String(localized: "More cells join as you climb. Some take a second charge on top of the first, and some feeds flicker on and off.")),
        ],
        // ~33 orders: levels 1-6 three each (630) + levels 7-10 three each at ~1.33 stages (1360) + 2 at 11 (290) = ~2280, less a few misses
        refScore: 2000,
        makeView: { AnyView(PourOverView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x00865C), ink: .dual(0x064A31, 0x8CEFC0),
                     backdrop: { ChargingStationBackdrop() }, icon: { ChargingStationIcon() })
    )
}

// MARK: - World: a charging station in the desert

/// Flat-topped mesas on the horizon, a power line on two pylons, solar panels in one corner and charging posts
/// in the other. Sized by the short side and pinned to the edges, so the middle stays plain sky.
private struct ChargingStationBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xE3F6EC, 0x0B1914), tone(0xF8F0DF, 0x1C221B)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let horizon: CGFloat = h - 0.27 * u
        let far = tone(0xEFE0CB, 0x28291F), near = tone(0xE4CCAE, 0x373226), strata = tone(0xD6B792, 0x4A4030)
        let steel = tone(0xA3BFB2, 0x43625A), wire = tone(0xB9D0C4, 0x34503F)
        let mint = tone(0x8AD3B0, 0x2B684D), panel = tone(0x8FC4AF, 0x234A3A), pale = tone(0xF4FBF7, 0x10271E)
        func quad(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> Path {
            var p = Path()
            p.addLines([a, b, c, d])
            p.closeSubpath()
            return p
        }

        // Mesas: a flat top, steep sides and two level bands of darker rock.
        func mesa(_ x: CGFloat, _ top: CGFloat, _ tall: CGFloat, _ rock: Color, _ band: Color) {
            func half(_ up: CGFloat) -> CGFloat { (top / 2 + 0.32 * (tall - up)) * u }
            func slab(_ low: CGFloat, _ high: CGFloat) -> Path {
                quad(CGPoint(x: x - half(low), y: horizon - low * u), CGPoint(x: x - half(high), y: horizon - high * u),
                     CGPoint(x: x + half(high), y: horizon - high * u), CGPoint(x: x + half(low), y: horizon - low * u))
            }
            ctx.fill(slab(0, tall), with: .color(rock))
            ctx.fill(slab(0.76 * tall, 0.86 * tall), with: .color(band))
            ctx.fill(slab(0.44 * tall, 0.5 * tall), with: .color(band))
        }
        mesa(0.5 * w, 0.3, 0.07, far, far)
        mesa(0.36 * u, 0.2, 0.12, far, near)
        mesa(w - 0.4 * u, 0.12, 0.15, far, near)
        mesa(0.05 * u, 0.26, 0.2, near, strata)
        mesa(w - 0.06 * u, 0.24, 0.17, near, strata)

        // Pylons: a tapering lattice with two arms. The right one is farther away. `arms` are the wire ends.
        func pylon(_ x: CGFloat, _ foot: CGFloat, _ tall: CGFloat) -> [CGPoint] {
            let base: CGFloat = h - foot * u, k: CGFloat = tall * u
            func side(_ up: CGFloat) -> CGFloat { (0.13 - 0.11 * up) * k }
            var frame = Path()
            for d in [CGFloat(-1), 1] {
                frame.addLines([CGPoint(x: x + d * side(0), y: base), CGPoint(x: x + d * side(1), y: base - k)])
                var zigzag: [CGPoint] = []
                for (i, up) in [CGFloat(0), 0.24, 0.44, 0.6, 0.74, 0.88].enumerated() {
                    zigzag.append(CGPoint(x: x + (i % 2 == 0 ? d : -d) * side(up), y: base - up * k))
                }
                frame.addLines(zigzag)
            }
            var ends: [CGPoint] = []
            for (up, reach) in [(CGFloat(0.92), CGFloat(0.17)), (0.74, 0.23)] {
                let y: CGFloat = base - up * k
                frame.addLines([CGPoint(x: x - reach * k, y: y), CGPoint(x: x, y: y - 0.05 * k), CGPoint(x: x + reach * k, y: y)])
                frame.addLines([CGPoint(x: x - reach * k, y: y), CGPoint(x: x + reach * k, y: y)])
                for d in [CGFloat(-1), 1] {
                    let end = CGPoint(x: x + d * reach * k, y: y + 0.06 * k)
                    frame.addLines([CGPoint(x: end.x, y: y), end])
                    ends.append(end)
                }
            }
            ctx.stroke(frame, with: .color(steel), style: StrokeStyle(lineWidth: 0.014 * k, lineCap: .round, lineJoin: .round))
            return ends
        }
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .color(tone(0xF3E6CE, 0x292A20)))
        let left = pylon(0.17 * u, 0.2, 0.5), right = pylon(w - 0.2 * u, 0.24, 0.34)
        var wires = Path()
        func hang(_ a: CGPoint, _ b: CGPoint, _ sag: CGFloat) {
            wires.move(to: a)
            wires.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 + sag * u))
        }
        for i in left.indices {
            hang(left[i], right[i], 0.12)
            hang(CGPoint(x: 0, y: left[i].y + 0.01 * u), left[i], 0.01)
            hang(right[i], CGPoint(x: w, y: right[i].y + 0.01 * u), 0.01)
        }
        ctx.stroke(wires, with: .color(wire), lineWidth: 0.004 * u)

        // The nearer sand, a low swell from edge to edge.
        var sand = Path()
        sand.move(to: CGPoint(x: 0, y: h - 0.14 * u))
        sand.addQuadCurve(to: CGPoint(x: w, y: h - 0.14 * u), control: CGPoint(x: w / 2, y: h - 0.06 * u))
        sand.addLine(to: CGPoint(x: w, y: h))
        sand.addLine(to: CGPoint(x: 0, y: h))
        ctx.fill(sand, with: .color(tone(0xEAD7B6, 0x36352A)))

        // Two solar panels tilted to the sky, bottom left.
        for x in [0.04 * u, 0.24 * u] {
            let low: CGFloat = h - 0.055 * u, high: CGFloat = h - 0.15 * u, wide: CGFloat = 0.15 * u, lean: CGFloat = 0.035 * u
            ctx.fill(Path(CGRect(x: x + 0.085 * u, y: h - 0.09 * u, width: 0.014 * u, height: 0.07 * u)), with: .color(steel))
            ctx.fill(quad(CGPoint(x: x, y: low), CGPoint(x: x + lean, y: high), CGPoint(x: x + lean + wide, y: high), CGPoint(x: x + wide, y: low)),
                     with: .color(panel))
            var seams = Path()
            for k in 1..<4 {
                let dx: CGFloat = wide * CGFloat(k) / 4
                seams.addLines([CGPoint(x: x + dx, y: low), CGPoint(x: x + lean + dx, y: high)])
            }
            seams.addLines([CGPoint(x: x + lean / 2, y: (low + high) / 2), CGPoint(x: x + lean / 2 + wide, y: (low + high) / 2)])
            ctx.stroke(seams, with: .color(pale), lineWidth: 0.004 * u)
        }

        // Two slim charging posts, bottom right: a bolt on the face, a light on top and a cable looped to the ground.
        let bolt: [(x: CGFloat, y: CGFloat)] = [(0.006, -0.034), (-0.015, 0.004), (-0.002, 0.004), (-0.006, 0.034), (0.015, -0.006), (0.002, -0.006)]
        for x in [w - 0.27 * u, w - 0.1 * u] {
            let post = CGRect(x: x - 0.027 * u, y: h - 0.23 * u, width: 0.054 * u, height: 0.2 * u)
            var cable = Path()
            cable.move(to: CGPoint(x: post.minX, y: post.minY + 0.13 * u))
            cable.addCurve(to: CGPoint(x: post.minX - 0.055 * u, y: h - 0.025 * u),
                           control1: CGPoint(x: post.minX - 0.05 * u, y: post.minY + 0.12 * u),
                           control2: CGPoint(x: post.minX + 0.005 * u, y: h - 0.02 * u))
            ctx.stroke(cable, with: .color(steel), style: StrokeStyle(lineWidth: 0.008 * u, lineCap: .round))
            ctx.fill(Path(roundedRect: post, cornerRadius: 0.027 * u), with: .color(mint))
            ctx.fill(Path(CGRect(x: x - 0.036 * u, y: post.maxY - 0.02 * u, width: 0.072 * u, height: 0.022 * u)), with: .color(steel))
            var mark = Path()
            mark.addLines(bolt.map { CGPoint(x: x + $0.x * u, y: post.minY + (0.085 + $0.y) * u) })
            mark.closeSubpath()
            mark.addEllipse(in: CGRect(x: x - 0.007 * u, y: post.minY + 0.02 * u, width: 0.014 * u, height: 0.014 * u))
            ctx.fill(mark, with: .color(pale))
        }
    }
}

/// An upright cell charged in blocks, its top block sitting exactly between two brackets.
private struct ChargingStationIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: UInt32) {
                ctx.fill(Path(roundedRect: CGRect(x: x * s, y: y * s, width: w * s, height: h * s), cornerRadius: r * s, style: .continuous),
                         with: .color(Color(rgb: color)))
            }
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x2DBE86), Color(rgb: 0x086243)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            block(0.41, 0.09, 0.18, 0.1, 0.03, 0xF2FFF8)
            block(0.29, 0.15, 0.42, 0.75, 0.09, 0xF2FFF8)
            block(0.345, 0.205, 0.31, 0.64, 0.045, 0x0A3F2D)
            block(0.375, 0.69, 0.25, 0.125, 0.02, 0x4FD39B)
            block(0.375, 0.535, 0.25, 0.125, 0.02, 0x4FD39B)
            block(0.375, 0.38, 0.25, 0.125, 0.02, 0xFFD74A)
            for (post, arm) in [(CGFloat(0.1), CGFloat(0.1)), (0.84, 0.75)] {
                block(post, 0.3, 0.06, 0.285, 0.03, 0xFFD74A)
                block(arm, 0.3, 0.15, 0.06, 0.03, 0xFFD74A)
                block(arm, 0.525, 0.15, 0.06, 0.03, 0xFFD74A)
            }
        }
    }
}

struct PourOverLogic {
    enum Outcome: Equatable { case served, tooEarly, overflow }

    /// Pour for `on` seconds, pause for `off`, repeat; `phase` shifts where in the cycle the pour starts.
    struct Pulse: Equatable {
        let on: Double
        let off: Double
        let phase: Double
        var period: Double { on + off }

        func poured(until u: Double) -> Double {
            let n = (u / period).rounded(.down)
            return n * on + min(u - n * period, on)
        }

        func isOn(at t: Double) -> Bool { (t + phase).truncatingRemainder(dividingBy: period) < on }
    }

    /// One liquid going into a cup. Levels are fractions of the cup height: 0 is the bottom, 1 the rim.
    struct Stage: Equatable {
        let lo: Double
        let hi: Double
        /// Cup heights per second while pouring.
        let speed: Double
        let pulse: Pulse?

        func pourTime(after t: Double) -> Double {
            guard t > 0 else { return 0 }
            guard let p = pulse else { return t }
            return p.poured(until: t + p.phase) - p.poured(until: p.phase)
        }

        func level(from base: Double, after t: Double) -> Double { base + speed * pourTime(after: t) }

        func isPouring(after t: Double) -> Bool { t >= 0 && (pulse?.isOn(at: t) ?? true) }

        /// Earliest time after the stage starts at which the level reaches `x`.
        func time(toReach x: Double, from base: Double) -> Double {
            let need = (x - base) / speed
            guard need > 0 else { return 0 }
            guard let p = pulse else { return need }
            let target = need + p.poured(until: p.phase)
            var n = (target / p.on).rounded(.down)
            var rem = target - n * p.on
            // Tolerance: a level reached exactly as a pulse ends must not round into the next pulse.
            if rem <= 1e-9 { n -= 1; rem = p.on }
            return n * p.period + rem - p.phase
        }

        /// How long the level stays inside the band, for a start below the band.
        func secondsInBand(from base: Double) -> Double {
            time(toReach: hi, from: base) - time(toReach: lo, from: base)
        }
    }

    struct Order: Equatable {
        let level: Int
        let stages: [Stage]
        let drink: Int
    }

    /// Fairness floor: every band stays open at least this long, at any level.
    static let minWindow = 0.35
    /// Highest band edge, so there is always room to overflow above it.
    static let bandTop = 0.85
    static let milkGap = 0.12
    static let milkDelay = 0.3
    /// Minimum gap between two cups' first band entries.
    static let entrySeparation = 0.4
    static let drinkCount = 3

    private static func clamped(_ level: Int) -> Int { min(max(level, 1), 20) }
    private static func ramp(_ level: Int) -> Double { Double(clamped(level) - 1) / 19 }

    static func cupCount(level: Int) -> Int {
        switch clamped(level) {
        case ...3: 2
        case ...8: 3
        case ...14: 4
        default: 5
        }
    }

    static func bandWidth(level: Int) -> Double { 0.18 - 0.11 * ramp(level) }
    static func maxSpeed(level: Int) -> Double { bandWidth(level: level) / minWindow }
    /// Base fill speed in cup heights per second, before jitter and the fairness cap.
    static func speed(level: Int) -> Double { 0.14 + 0.05 * ramp(level) }
    static func twoStageChance(level: Int) -> Double { level < 7 ? 0 : 0.3 + 0.02 * Double(clamped(level) - 7) }
    static func pulseChance(level: Int) -> Double { level < 12 ? 0 : 0.4 }
    static func points(level: Int, stages: Int) -> Int { 10 * level * stages }

    static func judge(_ x: Double, in stage: Stage) -> Outcome {
        x < stage.lo ? .tooEarly : x > stage.hi ? .overflow : .served
    }

    static func makeOrder<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Order {
        let bw = bandWidth(level: level)
        func r(_ range: ClosedRange<Double>) -> Double { Double.random(in: range, using: &rng) }
        func stage(lo: Double) -> Stage {
            let speed = min(Self.speed(level: level) * r(0.88...1), maxSpeed(level: level))
            var pulse: Pulse?
            if r(0...1) < pulseChance(level: level) {
                let on = r(0.45...1.0), off = r(0.25...0.6)
                pulse = Pulse(on: on, off: off, phase: r(0...(on + off)))
            }
            return Stage(lo: lo, hi: lo + bw, speed: speed, pulse: pulse)
        }
        let stages: [Stage]
        if r(0...1) < twoStageChance(level: level) {
            let first = stage(lo: r(0.18...min(0.40, bandTop - 2 * bw - milkGap)))
            stages = [first, stage(lo: r((first.hi + milkGap)...(bandTop - bw)))]
        } else {
            stages = [stage(lo: r(0.25...(bandTop - bw)))]
        }
        return Order(level: clamped(level), stages: stages, drink: Int.random(in: 0..<drinkCount, using: &rng))
    }

    /// When a new order starts pouring: no earlier than `earliest`, and with its first band entry
    /// at least `entrySeparation` from every other cup's next band entry (absolute game times).
    static func startTime(for order: Order, earliest: Double, avoiding entries: [Double]) -> Double {
        let lead = order.stages[0].time(toReach: order.stages[0].lo, from: 0)
        var start = earliest
        // Each shift moves the entry past one clash for good, so this ends after at most entries.count steps.
        while let clash = entries.first(where: { abs(start + lead - $0) < entrySeparation }) {
            start = clash + entrySeparation - lead + 1e-6
        }
        return start
    }
}

struct PourOverView: View {
    struct Station {
        var order: PourOverLogic.Order
        var stage = 0
        var stageStart: Double
        /// Level when the current stage began: the first charge's line during the second charge.
        var base = 0.0
        var result: PourOverLogic.Outcome?
        var final = 0.0
        var resultAt = 0.0

        var current: PourOverLogic.Stage { order.stages[stage] }

        func level(at t: Double) -> Double {
            result != nil ? final : min(current.level(from: base, after: t - stageStart), 1)
        }

        func nextEntry() -> Double { stageStart + current.time(toReach: current.lo, from: base) }
    }

    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var stations: [Station] = []
    @State private var touching: Set<Int> = []
    @State private var clock = PourClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let clearDelay = 0.6
    /// First-charge colours, one per order's `drink` index. Kept clear of the mint band colour.
    private static let charges: [Color] = [Theme.palette[1], Theme.palette[4], Theme.palette[0]]
    /// The second charge, stacked on top of the first.
    private static let boost = Theme.palette[2]
    private static let band = GameInfo.pourOver.ink

    var body: some View {
        GeometryReader { geo in
            let rects = Self.layout(count: stations.count, in: CGRect(origin: .zero, size: geo.size))
            // Built here, once per change of the board, so a frame only strokes and fills finished paths.
            let bays = rects.map { Bay($0) }
            let calm = reduceMotion
            ZStack {
                BayFrames(rects: rects).equatable()
                TimelineView(.animation(paused: !session.isRunning)) { tl in
                    let t = clock.time(session.elapsed, at: tl.date, running: session.isRunning)
                    let snapshot = stations
                    Canvas { ctx, _ in
                        for (s, bay) in zip(snapshot, bays) { Self.draw(s, in: bay, at: t, calm: calm, ctx: &ctx) }
                    }
                }
                ForEach(rects.indices, id: \.self) { i in
                    let r = rects[i]
                    Color.clear
                        .frame(width: r.width, height: r.height)
                        .contentShape(Rectangle())
                        // Acts on touch down, so the level judged is the one under the finger.
                        .gesture(DragGesture(minimumDistance: 0)
                            .onChanged { _ in if touching.insert(i).inserted { stop(i) } }
                            .onEnded { _ in touching.remove(i) })
                        .accessibilityElement()
                        .accessibilityLabel("Cell \(i + 1)")
                        .accessibilityHint("Cuts the charge")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { stop(i) }
                        .accessibilityIdentifier("cup.\(i)")
                        .position(x: r.midX, y: r.midY)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .task { await run() }
    }

    // MARK: Game flow

    private func run() async {
        repeat {
            let t = session.elapsed
            for i in stations.indices where stations[i].result == nil {
                let s = stations[i]
                let rimAt = s.stageStart + s.current.time(toReach: 1, from: s.base)
                if t >= rimAt { finish(i, .overflow, level: 1, at: rimAt) }
            }
            let target = PourOverLogic.cupCount(level: session.level)
            while stations.count > target, let last = stations.last, last.result != nil,
                  t >= last.resultAt + Self.clearDelay {
                stations.removeLast()
            }
            for i in stations.indices where stations[i].result != nil && t >= stations[i].resultAt + Self.clearDelay {
                stations[i] = deal(at: t, replacing: i)
            }
            if stations.count < target { stations.append(deal(at: t, replacing: nil)) }
        } while await session.sleep(0.03)
    }

    private func deal(at t: Double, replacing index: Int?) -> Station {
        let order = PourOverLogic.makeOrder(level: session.level, using: &rng)
        let entries = stations.indices
            .filter { $0 != index && stations[$0].result == nil }
            .map { stations[$0].nextEntry() }
        let earliest = t + Double.random(in: 0.3...0.9, using: &rng)
        return Station(order: order, stageStart: PourOverLogic.startTime(for: order, earliest: earliest, avoiding: entries))
    }

    private func stop(_ i: Int) {
        guard session.isRunning, stations.indices.contains(i), stations[i].result == nil else { return }
        let t = clock.time(session.elapsed, at: .now, running: true)
        var s = stations[i]
        guard t >= s.stageStart else { return }
        let x = s.level(at: t)
        let outcome = PourOverLogic.judge(x, in: s.current)
        if outcome == .served, s.stage + 1 < s.order.stages.count {
            s.stage += 1
            s.base = x
            s.stageStart = t + PourOverLogic.milkDelay
            stations[i] = s
            return
        }
        finish(i, outcome, level: x, at: t)
    }

    private func finish(_ i: Int, _ outcome: PourOverLogic.Outcome, level x: Double, at t: Double) {
        stations[i].result = outcome
        stations[i].final = x
        stations[i].resultAt = t
        if outcome == .served {
            let o = stations[i].order
            session.correct(points: PourOverLogic.points(level: o.level, stages: o.stages.count))
        } else {
            session.wrong()
        }
    }

    // MARK: Layout and drawing

    /// One row up to 3 cells, then two rows (top row gets the extra cell).
    static func layout(count: Int, in area: CGRect) -> [CGRect] {
        guard count > 0 else { return [] }
        let rows = count <= 3 ? [count] : [(count + 1) / 2, count / 2]
        let h = area.height / CGFloat(rows.count)
        return rows.enumerated().flatMap { row, n in
            let w = area.width / CGFloat(n)
            return (0..<n).map { CGRect(x: area.minX + w * CGFloat($0), y: area.minY + h * CGFloat(row), width: w, height: h) }
        }
    }

    private static func chargeColor(_ s: Station, stage: Int) -> Color {
        stage == 0 ? charges[s.order.drink % charges.count] : boost
    }

    /// Lit at the top of a charge, deep at its bottom.
    private static func glow(_ c: Color, from top: CGFloat, to bottom: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: [c.lit, c.deep]), startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: bottom))
    }

    /// Where things sit in one bay, and the shapes of its cell that never change.
    struct Bay {
        let box: CGRect
        let node: CGRect
        let cell: CGRect
        /// A sealed power cell: a closed rounded body with a stepped terminal on top.
        let tube: Path
        /// Splits the charge into stacked blocks, like a power meter.
        let gaps: Path
        /// Slanted stripes over the whole cell; only the part charged past the brackets is ever shown.
        let stripes: Path

        init(_ r: CGRect) {
            box = r.insetBy(dx: 4, dy: 4)
            let cellW: CGFloat = min(box.width * 0.5, 160)
            let cellH: CGFloat = min(box.height * 0.52, cellW * 2.9)
            let nodeD: CGFloat = min(cellW * 0.45, 52)
            let gap: CGFloat = 26
            let top: CGFloat = box.midY - (nodeD + gap + cellH) / 2
            node = CGRect(x: box.midX - nodeD / 2, y: top, width: nodeD, height: nodeD)
            let c = CGRect(x: box.midX - cellW / 2, y: node.maxY + gap, width: cellW, height: cellH)
            cell = c

            var body = RoundedRectangle(cornerRadius: min(cellW * 0.16, 12)).path(in: c)
            body.addRect(CGRect(x: c.midX - cellW * 0.28, y: c.minY - 4, width: cellW * 0.56, height: 4))
            body.addRect(CGRect(x: c.midX - cellW * 0.15, y: c.minY - 9, width: cellW * 0.3, height: 5))
            tube = body
            var cuts = Path()
            for k in 1...9 {
                let y: CGFloat = c.maxY - c.height * CGFloat(k) / 10
                cuts.addLines([CGPoint(x: c.minX, y: y), CGPoint(x: c.maxX, y: y)])
            }
            gaps = cuts
            var slants = Path()
            for y in stride(from: c.minY, to: c.maxY + cellW, by: 10) {
                slants.addLines([CGPoint(x: c.minX, y: y), CGPoint(x: c.maxX, y: y - cellW)])
            }
            stripes = slants
        }
    }

    /// The fixed part of every bay: card, hanging line with insulators, ground and dock. Its own view, compared
    /// by its rects, so it is drawn when the number of cells changes and never during a charge.
    private struct BayFrames: View, Equatable {
        let rects: [CGRect]

        var body: some View {
            Canvas { ctx, _ in
                for r in rects {
                    let bay = Bay(r), box = bay.box, cell = bay.cell, node = bay.node
                    let card = RoundedRectangle(cornerRadius: Theme.corner).path(in: box)
                    let metal = Color.primary.opacity(0.22)
                    ctx.fill(card, with: .color(Theme.card))
                    let ground: CGFloat = cell.maxY + 11
                    var inside = ctx
                    inside.clip(to: card)
                    inside.fill(Path(CGRect(x: box.minX, y: ground, width: box.width, height: box.maxY - ground)),
                                with: .color(GameInfo.pourOver.tint.opacity(0.12)))
                    ctx.stroke(card, with: .color(GameInfo.pourOver.tint.opacity(0.35)), lineWidth: 1)

                    // The line comes down from the top of the card through three insulators.
                    ctx.fill(Path(CGRect(x: node.midX - 1.5, y: box.minY, width: 3, height: node.minY - box.minY)), with: .color(metal))
                    for k in 0..<3 {
                        let wide: CGFloat = node.width * (0.85 - 0.17 * CGFloat(k)), y: CGFloat = node.minY - 7 - 6 * CGFloat(k)
                        ctx.fill(Capsule().path(in: CGRect(x: node.midX - wide / 2, y: y, width: wide, height: 4)), with: .color(metal))
                    }
                    // The dock each cell stands on.
                    ctx.fill(RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: cell.minX - 8, y: cell.maxY + 4, width: cell.width + 16, height: 7)),
                             with: .color(metal))
                }
            }
        }
    }

    private static func draw(_ s: Station, in bay: Bay, at t: Double, calm: Bool, ctx: inout GraphicsContext) {
        let box = bay.box, node = bay.node, cell = bay.cell, tube = bay.tube
        func y(_ level: Double) -> CGFloat { cell.maxY - CGFloat(level) * cell.height }

        let total = s.level(at: t)
        let charging = s.result == nil && t >= s.stageStart && total < 1 && s.current.isPouring(after: t - s.stageStart)
        let energy = chargeColor(s, stage: s.stage)
        if let result = s.result {
            // The verdict takes the emitter's place, so the cell below still shows where the charge stopped.
            var badge = ctx.resolve(Image(systemName: result == .served ? "checkmark.circle.fill" : "xmark.circle.fill"))
            badge.shading = .color(result == .served ? Theme.good : Theme.bad)
            ctx.draw(badge, in: node.insetBy(dx: -2, dy: -2))
        } else {
            drawNode(in: node, tint: energy, live: charging, ctx: &ctx)
        }
        let tip = CGPoint(x: node.midX, y: node.maxY)
        if charging {
            let w: CGFloat = s.stage == 0 ? 3 : 4
            // A jagged arc jumps from the emitter to the cell's terminal; it never runs down inside the cell.
            let flip: CGFloat = calm ? 1 : (Int(t * 14) % 2 == 0 ? 1 : -1)
            let span: CGFloat = cell.minY - 10 - tip.y
            var arc = Path()
            arc.move(to: tip)
            arc.addLine(to: CGPoint(x: tip.x + 5 * flip, y: tip.y + span * 0.35))
            arc.addLine(to: CGPoint(x: tip.x - 4 * flip, y: tip.y + span * 0.65))
            arc.addLine(to: CGPoint(x: tip.x, y: tip.y + span))
            ctx.stroke(arc, with: .color(energy.opacity(0.3)), style: StrokeStyle(lineWidth: w * 3, lineCap: .round, lineJoin: .round))
            ctx.stroke(arc, with: .color(energy.lit), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
        } else if s.result == nil, t >= s.stageStart - 0.3 {
            ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 3, y: tip.y + 1, width: 6, height: 6)), with: .color(energy))
        }

        // The cell slides in before its charge and away after its result; the emitter stays put.
        var p = 0.0, dir: CGFloat = 1
        if s.result != nil {
            p = min(max((t - s.resultAt - 0.25) / 0.35, 0), 1)
        } else if s.stage == 0, t < s.stageStart {
            p = min(max((s.stageStart - t) / 0.3, 0), 1)
            dir = -1
        }
        guard p < 1 else { return }
        var layer = ctx
        layer.translateBy(x: dir * CGFloat(p) * box.width * 0.5, y: 0)
        layer.opacity = 1 - p

        layer.fill(tube, with: .color(Color.primary.opacity(0.07)))
        var inner = layer
        inner.clip(to: tube)
        /// The full width of the cell between two levels.
        func slab(_ low: Double, _ high: Double) -> Path {
            Path(CGRect(x: cell.minX, y: y(high), width: cell.width, height: y(low) - y(high)))
        }
        let goal = s.current
        let armed = s.result != nil || t >= s.stageStart - 0.3
        let onTarget = armed && total >= goal.lo && total <= goal.hi
        if armed { inner.fill(slab(goal.lo, goal.hi), with: .color(band.opacity(0.2))) }
        let surf = y(total)
        if total > 0.002 {
            let firstLine: Double = s.stage == 0 ? total : s.base
            inner.fill(slab(0, firstLine), with: glow(chargeColor(s, stage: 0), from: y(firstLine), to: cell.maxY))
            if s.stage > 0 { inner.fill(slab(firstLine, total), with: glow(boost, from: surf, to: y(firstLine))) }
            // A soft halo where the charge meets the empty part of the cell. A gradient, not a blur.
            let halo = Gradient(colors: [energy.lit.opacity(0.55), energy.opacity(0)])
            inner.fill(Path(ellipseIn: CGRect(x: cell.minX - 6, y: surf - 9, width: cell.width + 12, height: 18)),
                       with: .radialGradient(halo, center: CGPoint(x: cell.midX, y: surf), startRadius: 0, endRadius: cell.width * 0.6))
        }
        inner.stroke(bay.gaps, with: .color(Theme.card), lineWidth: 3)
        if total > goal.hi {
            // Everything past the brackets turns striped: too high is a pattern, not only a position.
            var over = inner
            over.clip(to: slab(goal.hi, total))
            over.stroke(bay.stripes, with: .color(Color.black.opacity(0.6)), lineWidth: 4)
        }
        if armed {
            // The band's two edges: a dark or light dash on a card-coloured line, readable on any charge colour.
            var edges = Path()
            for yy in [y(goal.hi), y(goal.lo)] { edges.addLines([CGPoint(x: cell.minX, y: yy), CGPoint(x: cell.maxX, y: yy)]) }
            inner.stroke(edges, with: .color(Theme.card), lineWidth: 4)
            inner.stroke(edges, with: .color(band), style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
        }
        if total > 0.002 {
            var line = Path()
            line.addLines([CGPoint(x: cell.minX, y: surf), CGPoint(x: cell.maxX, y: surf)])
            inner.stroke(line, with: .color(Color.black.opacity(0.55)), lineWidth: 4)
            inner.stroke(line, with: .color(Color.white), lineWidth: 2)
        }
        layer.stroke(tube, with: .color(Color.primary.opacity(0.5)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

        // Brackets: the current one is solid, and its posts grow heavy while the level is inside. A later one is dashed.
        // After the result the current one stays, to show how near the charge was.
        let last: Int = s.result == nil ? s.order.stages.count - 1 : s.stage
        for k in s.stage...last {
            let st = s.order.stages[k]
            let active = k == s.stage && armed
            let yHi = y(st.hi), yLo = y(st.lo)
            var brackets = Path()
            for (x, d) in [(cell.maxX + 10, CGFloat(-6)), (cell.minX - 10, CGFloat(6))] {
                brackets.addLines([CGPoint(x: x + d, y: yHi), CGPoint(x: x, y: yHi), CGPoint(x: x, y: yLo), CGPoint(x: x + d, y: yLo)])
            }
            layer.stroke(brackets, with: .color(band.opacity(active ? 1 : 0.6)),
                         style: StrokeStyle(lineWidth: !active ? 2 : onTarget ? 4.5 : 2.5, lineCap: .round, lineJoin: .round, dash: active ? [] : [3, 3]))
            let dot = Path(ellipseIn: CGRect(x: cell.maxX + 14, y: (yHi + yLo) / 2 - 4.5, width: 9, height: 9))
            layer.fill(dot, with: .color(chargeColor(s, stage: k)))
            layer.stroke(dot, with: .color(Color.primary.opacity(0.5)), lineWidth: 1)
        }
        // Two pointers ride the level on the outside of the cell and slot into the brackets.
        var pointers = Path()
        for (x, d) in [(cell.maxX + 2, CGFloat(5)), (cell.minX - 2, CGFloat(-5))] {
            pointers.addLines([CGPoint(x: x, y: surf), CGPoint(x: x + d, y: surf - 4), CGPoint(x: x + d, y: surf + 4)])
            pointers.closeSubpath()
        }
        layer.fill(pointers, with: .color(Color.primary))

        switch s.result {
        case .served:
            // A ring of light spreads from a sealed cell; under Reduce Motion it stands still.
            let k: CGFloat = calm ? 0.4 : CGFloat(min(max((t - s.resultAt) / 0.5, 0), 1))
            let ring = cell.insetBy(dx: -4 - 14 * k, dy: -4 - 14 * k)
            layer.stroke(RoundedRectangle(cornerRadius: 20).path(in: ring), with: .color(band.opacity(0.9 * Double(1 - k))), lineWidth: 3)
        case .tooEarly:
            // Short of the band: an arrow up from the level to the edge it missed.
            let edge: CGFloat = y(goal.lo) + 3
            var miss = Path()
            miss.addLines([CGPoint(x: cell.midX, y: max(surf - 2, edge)), CGPoint(x: cell.midX, y: edge)])
            miss.addLines([CGPoint(x: cell.midX - 7, y: edge + 7), CGPoint(x: cell.midX, y: edge), CGPoint(x: cell.midX + 7, y: edge + 7)])
            layer.stroke(miss, with: .color(Theme.card), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            layer.stroke(miss, with: .color(Color.primary), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        case .overflow:
            // Overload: sparks jump off the shoulders of the cell.
            var sparks = Path()
            for d in [CGFloat(-1), 1] {
                let x0: CGFloat = cell.midX + d * cell.width * 0.36, y0: CGFloat = cell.minY - 4
                sparks.addLines([CGPoint(x: x0, y: y0), CGPoint(x: x0 + d * 4 + 4, y: y0 - 6),
                                 CGPoint(x: x0 + d * 6 - 3, y: y0 - 10), CGPoint(x: x0 + d * 9 + 2, y: y0 - 17)])
            }
            layer.stroke(sparks, with: .color(Color.primary), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            layer.stroke(sparks, with: .color(energy.lit), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        case nil:
            break
        }
    }

    /// The emitter above each cell: an orb in a ring, with a halo while it feeds the cell.
    private static func drawNode(in r: CGRect, tint: Color, live: Bool, ctx: inout GraphicsContext) {
        let center = CGPoint(x: r.midX, y: r.midY)
        if live {
            let halo = r.insetBy(dx: -r.width * 0.35, dy: -r.height * 0.35)
            let fade = Gradient(colors: [tint.opacity(0.45), tint.opacity(0)])
            ctx.fill(Path(ellipseIn: halo), with: .radialGradient(fade, center: center, startRadius: r.width * 0.3, endRadius: halo.width / 2))
        }
        let orb = Path(ellipseIn: r)
        let light = CGPoint(x: r.midX - r.width * 0.15, y: r.midY - r.height * 0.15)
        ctx.fill(orb, with: .color(Color.primary.opacity(0.08)))
        ctx.fill(orb, with: .radialGradient(Gradient(colors: [tint.lit, tint.deep]), center: light, startRadius: 0, endRadius: r.width * 0.7))
        ctx.stroke(orb, with: .color(Color.primary.opacity(0.45)), lineWidth: 1.5)
        ctx.stroke(Path(ellipseIn: r.insetBy(dx: r.width * 0.28, dy: r.height * 0.28)), with: .color(Color.white.opacity(0.7)), lineWidth: 1.5)
    }
}

/// session.elapsed ticks about 30 times a second; this extrapolates between ticks for display-rate
/// motion and never runs backwards. Mutated during rendering on purpose: it is not observed.
private final class PourClock {
    private var base = -1.0
    private var baseDate = Date.distantPast
    private var last = 0.0

    func time(_ elapsed: TimeInterval, at now: Date, running: Bool) -> TimeInterval {
        if elapsed != base {
            base = elapsed
            baseDate = now
        }
        let t = running ? base + min(now.timeIntervalSince(baseDate), 0.04) : base
        last = max(last, t)
        return last
    }
}
