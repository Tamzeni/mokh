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
        makeView: { AnyView(PourOverView(session: $0)) }
    )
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
    /// First-charge colours, one per order's `drink` index. Kept clear of the teal band colour.
    private static let charges: [Color] = [Theme.palette[1], Theme.palette[4], Theme.palette[0]]
    /// The second charge, stacked on top of the first.
    private static let boost = Theme.palette[2]
    private static let band = Area.attention.color

    var body: some View {
        GeometryReader { geo in
            let rects = Self.layout(count: stations.count, in: CGRect(origin: .zero, size: geo.size))
            let calm = reduceMotion
            ZStack {
                TimelineView(.animation(paused: !session.isRunning)) { tl in
                    let t = clock.time(session.elapsed, at: tl.date, running: session.isRunning)
                    let snapshot = stations
                    Canvas { ctx, _ in
                        for (s, r) in zip(snapshot, rects) { Self.draw(s, in: r, at: t, calm: calm, ctx: &ctx) }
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

    private static func draw(_ s: Station, in r: CGRect, at t: Double, calm: Bool, ctx: inout GraphicsContext) {
        let box = r.insetBy(dx: 4, dy: 4)
        ctx.fill(RoundedRectangle(cornerRadius: Theme.corner).path(in: box), with: .color(Theme.card))

        let cellW: CGFloat = min(box.width * 0.5, 100)
        let cellH: CGFloat = min(box.height * 0.5, cellW * 1.8)
        let nodeD: CGFloat = min(cellW * 0.45, 36)
        let gap: CGFloat = 20
        let top: CGFloat = box.midY - (nodeD + gap + cellH + 12) / 2
        let node = CGRect(x: box.midX - nodeD / 2, y: top, width: nodeD, height: nodeD)
        let cell = CGRect(x: box.midX - cellW / 2, y: node.maxY + gap, width: cellW, height: cellH)
        func y(_ level: Double) -> CGFloat { cell.maxY - CGFloat(level) * cell.height }

        // The dock pad each cell sits on.
        ctx.fill(Capsule().path(in: CGRect(x: cell.minX - 8, y: cell.maxY + 4, width: cell.width + 16, height: 6)),
                 with: .color(Color.primary.opacity(0.14)))

        let total = s.level(at: t)
        let charging = s.result == nil && t >= s.stageStart && total < 1 && s.current.isPouring(after: t - s.stageStart)
        let energy = chargeColor(s, stage: s.stage)
        drawNode(in: node, tint: s.result == nil ? energy : Color.primary.opacity(0.3), live: charging, ctx: &ctx)
        let tip = CGPoint(x: node.midX, y: node.maxY)
        if charging {
            let w: CGFloat = s.stage == 0 ? 3 : 4
            // A jagged arc jumps from the emitter to the cell's terminal; it never runs down inside the cell.
            let flip: CGFloat = calm ? 1 : (Int(t * 14) % 2 == 0 ? 1 : -1)
            let span: CGFloat = cell.minY - 6 - tip.y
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

        let tube = tubePath(cell)
        layer.fill(tube, with: .color(Color.primary.opacity(0.07)))
        var inner = layer
        inner.clip(to: tube)
        let firstLine: Double = s.stage == 0 ? total : s.base
        let amp: CGFloat = 0
        if total > 0.002 {
            let surf = y(total)
            let full = liquidPath(cell, top: surf, amp: amp, t: t)
            let lower = s.stage > 0 ? liquidPath(cell, top: y(firstLine), amp: 0, t: t) : full
            inner.fill(lower, with: glow(chargeColor(s, stage: 0), from: y(firstLine), to: cell.maxY))
            if s.stage > 0 {
                var upper = inner
                upper.clip(to: Path(CGRect(x: cell.minX - 4, y: cell.minY - 4, width: cell.width + 8, height: y(firstLine) - cell.minY + 4)))
                upper.fill(full, with: glow(boost, from: surf, to: y(firstLine)))
            }
            // A soft halo where the charge meets the empty part of the cell. A gradient, not a blur.
            let halo = Gradient(colors: [energy.lit.opacity(0.55), energy.opacity(0)])
            inner.fill(Path(ellipseIn: CGRect(x: cell.minX - 6, y: surf - 9, width: cell.width + 12, height: 18)),
                       with: .radialGradient(halo, center: CGPoint(x: cell.midX, y: surf), startRadius: 0, endRadius: cell.width * 0.6))
            inner.stroke(surfacePath(cell, top: surf, amp: amp, t: t), with: .color(Color.white.opacity(0.85)), lineWidth: 2)
        }
        // Dark gaps split the charge into stacked segments, like a power meter.
        var gaps = Path()
        for k in 1...9 {
            let yy = y(Double(k) / 10)
            gaps.move(to: CGPoint(x: cell.minX, y: yy))
            gaps.addLine(to: CGPoint(x: cell.maxX, y: yy))
        }
        inner.stroke(gaps, with: .color(Theme.card), lineWidth: 3)

        if s.result == nil {
            for k in s.stage..<s.order.stages.count {
                let st = s.order.stages[k]
                let active = k == s.stage && t >= s.stageStart - 0.3
                let yHi = y(st.hi), yLo = y(st.lo)
                if active {
                    inner.fill(Path(CGRect(x: cell.minX, y: yHi, width: cell.width, height: yLo - yHi)), with: .color(band.opacity(0.22)))
                    for yy in [yHi, yLo] {
                        var line = Path()
                        line.move(to: CGPoint(x: cell.minX, y: yy))
                        line.addLine(to: CGPoint(x: cell.maxX, y: yy))
                        inner.stroke(line, with: .color(band), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                    }
                }
                var brackets = Path()
                for (x, d) in [(cell.maxX + 6, CGFloat(-5)), (cell.minX - 6, CGFloat(5))] {
                    brackets.move(to: CGPoint(x: x + d, y: yHi))
                    brackets.addLine(to: CGPoint(x: x, y: yHi))
                    brackets.addLine(to: CGPoint(x: x, y: yLo))
                    brackets.addLine(to: CGPoint(x: x + d, y: yLo))
                }
                layer.stroke(brackets, with: .color(band.opacity(active ? 1 : 0.6)),
                             style: StrokeStyle(lineWidth: active ? 3 : 2, lineCap: .round, lineJoin: .round, dash: active ? [] : [3, 3]))
                let dot = Path(ellipseIn: CGRect(x: cell.maxX + 10, y: (yHi + yLo) / 2 - 4.5, width: 9, height: 9))
                layer.fill(dot, with: .color(chargeColor(s, stage: k)))
                layer.stroke(dot, with: .color(Color.primary.opacity(0.5)), lineWidth: 1)
            }
        }

        if s.result == .overflow {
            // Overload: sparks jump off the top of the cell.
            var sparks = Path()
            for d in [CGFloat(-1), 0, 1] {
                let x0: CGFloat = cell.midX + d * cell.width * 0.32
                sparks.move(to: CGPoint(x: x0, y: cell.minY))
                sparks.addLine(to: CGPoint(x: x0 + d * 4 + 4, y: cell.minY - 7))
                sparks.addLine(to: CGPoint(x: x0 + d * 6 - 3, y: cell.minY - 12))
                sparks.addLine(to: CGPoint(x: x0 + d * 9 + 2, y: cell.minY - 20))
            }
            layer.stroke(sparks, with: .color(energy.lit), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        layer.stroke(tube, with: .color(Color.primary.opacity(0.5)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

        if let result = s.result {
            if result == .served && !calm {
                // A ring of light spreads from a sealed cell.
                let k = CGFloat(min(max((t - s.resultAt) / 0.5, 0), 1))
                let ring = cell.insetBy(dx: -4 - 14 * k, dy: -4 - 14 * k)
                layer.stroke(RoundedRectangle(cornerRadius: 20).path(in: ring),
                             with: .color(energy.opacity(0.8 * Double(1 - k))), lineWidth: 2)
            }
            var badge = layer.resolve(Image(systemName: result == .served ? "checkmark.circle.fill" : "xmark.circle.fill"))
            badge.shading = .color(result == .served ? Theme.good : Theme.bad)
            let side = min(34, cellW * 0.4)
            layer.draw(badge, in: CGRect(x: cell.midX - side / 2, y: cell.midY - side / 2, width: side, height: side))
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

    /// A sealed power cell: a closed rounded body with a small terminal cap on top.
    private static func tubePath(_ r: CGRect) -> Path {
        let c: CGFloat = min(r.width * 0.22, 14)
        var p = RoundedRectangle(cornerRadius: c).path(in: r)
        let capW: CGFloat = r.width * 0.34
        p.addPath(RoundedRectangle(cornerRadius: 3).path(in: CGRect(x: r.midX - capW / 2, y: r.minY - 7, width: capW, height: 7)))
        return p
    }

    private static func surfacePath(_ cell: CGRect, top: CGFloat, amp: CGFloat, t: Double) -> Path {
        var p = Path()
        let steps = 12
        for k in 0...steps {
            let x = cell.minX - 2 + (cell.width + 4) * CGFloat(k) / CGFloat(steps)
            let pt = CGPoint(x: x, y: top + amp * sin(CGFloat(k) * 1.1 + CGFloat(t) * 10))
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        return p
    }

    private static func liquidPath(_ cell: CGRect, top: CGFloat, amp: CGFloat, t: Double) -> Path {
        var p = surfacePath(cell, top: top, amp: amp, t: t)
        p.addLine(to: CGPoint(x: cell.maxX + 2, y: cell.maxY + 2))
        p.addLine(to: CGPoint(x: cell.minX - 2, y: cell.maxY + 2))
        p.closeSubpath()
        return p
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
