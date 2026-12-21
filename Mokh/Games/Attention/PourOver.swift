import SwiftUI

// Pour Over - attention. Divided attention: several cups fill at once; stop each inside its marked band.

extension GameInfo {
    static let pourOver = GameInfo(
        id: "pourOver",
        name: "Pour Over",
        area: .attention,
        tagline: "Stop every cup on the line.",
        symbol: "cup.and.saucer.fill",
        howTo: [
            HowToStep(symbol: "cup.and.saucer.fill", title: "Cups are filling",
                      text: "Each cup fills at its own pace. The brackets beside a cup mark where its order should stop."),
            HowToStep(symbol: "hand.tap.fill", title: "Tap to stop",
                      text: "Tap a cup while the level is inside the brackets. Stopping too low or too high is a miss, and so is a cup that overflows."),
            HowToStep(symbol: "drop.fill", title: "Keep an eye on all of them",
                      text: "More cups join as you improve. Some orders get milk on top after the coffee, and some pours stop and start."),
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
        /// Level when the current stage began: the coffee line during the milk stage.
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

    private static let clearDelay = 0.6
    private static let drinks: [Color] = [
        Color(red: 0.42, green: 0.25, blue: 0.13),
        Color(red: 0.56, green: 0.34, blue: 0.17),
        Color(red: 0.62, green: 0.27, blue: 0.20),
    ]
    private static let milk = Color(red: 0.97, green: 0.91, blue: 0.80)
    private static let crema = Color(red: 0.86, green: 0.64, blue: 0.40)
    private static let milkSurface = Color(red: 0.80, green: 0.66, blue: 0.48)
    private static let wood = Color(red: 0.60, green: 0.43, blue: 0.28).opacity(0.55)
    private static let band = Area.attention.color

    var body: some View {
        GeometryReader { geo in
            let rects = Self.layout(count: stations.count, in: CGRect(origin: .zero, size: geo.size))
            ZStack {
                TimelineView(.animation(paused: !session.isRunning)) { tl in
                    let t = clock.time(session.elapsed, at: tl.date, running: session.isRunning)
                    let snapshot = stations
                    Canvas { ctx, _ in
                        for (s, r) in zip(snapshot, rects) { Self.draw(s, in: r, at: t, ctx: &ctx) }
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
                        .accessibilityLabel("Cup \(i + 1)")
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

    /// One row up to 3 cups, then two rows (top row gets the extra cup).
    static func layout(count: Int, in area: CGRect) -> [CGRect] {
        guard count > 0 else { return [] }
        let rows = count <= 3 ? [count] : [(count + 1) / 2, count / 2]
        let h = area.height / CGFloat(rows.count)
        return rows.enumerated().flatMap { row, n in
            let w = area.width / CGFloat(n)
            return (0..<n).map { CGRect(x: area.minX + w * CGFloat($0), y: area.minY + h * CGFloat(row), width: w, height: h) }
        }
    }

    private static func liquidColor(_ s: Station, stage: Int) -> Color {
        stage == 0 ? drinks[s.order.drink % drinks.count] : milk
    }

    private static func draw(_ s: Station, in r: CGRect, at t: Double, ctx: inout GraphicsContext) {
        let box = r.insetBy(dx: 4, dy: 4)
        ctx.fill(RoundedRectangle(cornerRadius: Theme.corner).path(in: box), with: .color(Theme.card))

        let cupW = min(box.width * 0.58, 120)
        let cupH = min(box.height * 0.5, cupW * 1.5)
        let dripH = min(cupW * 0.55, 56)
        let gap: CGFloat = 22
        let top = box.midY - (dripH + gap + cupH + 12) / 2
        let drip = CGRect(x: box.midX - cupW / 2, y: top, width: cupW, height: dripH)
        let cup = CGRect(x: box.midX - cupW / 2, y: drip.maxY + gap, width: cupW, height: cupH)
        func y(_ level: Double) -> CGFloat { cup.maxY - CGFloat(level) * cup.height }

        ctx.fill(RoundedRectangle(cornerRadius: 4).path(in: CGRect(x: box.minX + 10, y: cup.maxY + 3, width: box.width - 20, height: 8)),
                 with: .color(wood))

        let total = s.level(at: t)
        let pouring = s.result == nil && t >= s.stageStart && total < 1 && s.current.isPouring(after: t - s.stageStart)
        let liquid = liquidColor(s, stage: s.stage)
        drawDripper(in: drip, tint: s.result == nil ? liquid : Color.primary.opacity(0.3), ctx: &ctx)
        let tip = CGPoint(x: drip.midX, y: drip.maxY)
        if pouring {
            let w: CGFloat = s.stage == 0 ? 3 : 4
            ctx.fill(Path(CGRect(x: tip.x - w / 2, y: tip.y, width: w, height: max(0, y(total) - tip.y))), with: .color(liquid))
        } else if s.result == nil, t >= s.stageStart - 0.3 {
            ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 2.5, y: tip.y, width: 5, height: 6)), with: .color(liquid))
        }

        // The cup slides in before its pour and away after its result; the dripper stays put.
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

        let glass = cupPath(cup)
        layer.fill(glass, with: .color(Color.primary.opacity(0.06)))
        var inner = layer
        inner.clip(to: glass)
        let coffee = s.stage == 0 ? total : s.base
        let amp: CGFloat = pouring ? 1.4 : 0
        if total > 0.002 {
            let full = liquidPath(cup, top: y(total), amp: amp, t: t)
            if s.stage > 0 {
                inner.fill(liquidPath(cup, top: y(coffee), amp: 0, t: t), with: .color(liquidColor(s, stage: 0)))
                var milkLayer = inner
                milkLayer.clip(to: Path(CGRect(x: cup.minX - 4, y: cup.minY - 4, width: cup.width + 8, height: y(coffee) - cup.minY + 4)))
                milkLayer.fill(full, with: .color(milk))
            } else {
                inner.fill(full, with: .color(liquid))
            }
            inner.stroke(surfacePath(cup, top: y(total), amp: amp, t: t),
                         with: .color(s.stage > 0 ? milkSurface : crema), lineWidth: 2)
        }

        if s.result == nil {
            for k in s.stage..<s.order.stages.count {
                let st = s.order.stages[k]
                let active = k == s.stage && t >= s.stageStart - 0.3
                let yHi = y(st.hi), yLo = y(st.lo)
                if active {
                    inner.fill(Path(CGRect(x: cup.minX, y: yHi, width: cup.width, height: yLo - yHi)), with: .color(band.opacity(0.22)))
                    for yy in [yHi, yLo] {
                        var line = Path()
                        line.move(to: CGPoint(x: cup.minX, y: yy))
                        line.addLine(to: CGPoint(x: cup.maxX, y: yy))
                        inner.stroke(line, with: .color(band), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                    }
                }
                var brackets = Path()
                for (x, d) in [(cup.maxX + 6, CGFloat(-5)), (cup.minX - 6, CGFloat(5))] {
                    brackets.move(to: CGPoint(x: x + d, y: yHi))
                    brackets.addLine(to: CGPoint(x: x, y: yHi))
                    brackets.addLine(to: CGPoint(x: x, y: yLo))
                    brackets.addLine(to: CGPoint(x: x + d, y: yLo))
                }
                layer.stroke(brackets, with: .color(band.opacity(active ? 1 : 0.6)),
                             style: StrokeStyle(lineWidth: active ? 3 : 2, lineCap: .round, lineJoin: .round, dash: active ? [] : [3, 3]))
                let dot = Path(ellipseIn: CGRect(x: cup.maxX + 10, y: (yHi + yLo) / 2 - 4.5, width: 9, height: 9))
                layer.fill(dot, with: .color(liquidColor(s, stage: k)))
                layer.stroke(dot, with: .color(Color.primary.opacity(0.5)), lineWidth: 1)
            }
        }

        if s.result == .overflow {
            for x in [cup.minX + 2, cup.maxX - 6] {
                layer.fill(RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: x, y: cup.minY - 2, width: 4, height: cup.height * 0.35)),
                           with: .color(liquid))
            }
        }
        layer.stroke(glass, with: .color(Color.primary.opacity(0.5)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

        if let result = s.result {
            if result == .served {
                let rise = CGFloat(t - s.resultAt) * 30
                var steam = Path()
                for dx in [-cupW * 0.15, cupW * 0.15] {
                    steam.move(to: CGPoint(x: cup.midX + dx, y: cup.minY - 6 - rise))
                    for k in 1...8 {
                        let yy = cup.minY - 6 - rise - CGFloat(k) * 3
                        steam.addLine(to: CGPoint(x: cup.midX + dx + sin(CGFloat(k) * 0.9 + CGFloat(t) * 6) * 3, y: yy))
                    }
                }
                layer.stroke(steam, with: .color(Color.primary.opacity(0.3)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
            var badge = layer.resolve(Image(systemName: result == .served ? "checkmark.circle.fill" : "xmark.circle.fill"))
            badge.shading = .color(result == .served ? Theme.good : Theme.bad)
            let side = min(34, cupW * 0.4)
            layer.draw(badge, in: CGRect(x: cup.midX - side / 2, y: cup.midY - side / 2, width: side, height: side))
        }
    }

    private static func drawDripper(in r: CGRect, tint: Color, ctx: inout GraphicsContext) {
        var cone = Path()
        cone.move(to: CGPoint(x: r.midX - r.width * 0.45, y: r.minY + 6))
        cone.addLine(to: CGPoint(x: r.midX + r.width * 0.45, y: r.minY + 6))
        cone.addLine(to: CGPoint(x: r.midX + r.width * 0.12, y: r.maxY - 8))
        cone.addLine(to: CGPoint(x: r.midX - r.width * 0.12, y: r.maxY - 8))
        cone.closeSubpath()
        let rim = RoundedRectangle(cornerRadius: 3).path(in: CGRect(x: r.minX, y: r.minY, width: r.width, height: 7))
        let stand = RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: r.midX - r.width * 0.25, y: r.maxY - 8, width: r.width * 0.5, height: 5))
        let spout = Path(CGRect(x: r.midX - 3, y: r.maxY - 3, width: 6, height: 3))
        var ribs = Path()
        for f in [-0.2, 0.2] {
            ribs.move(to: CGPoint(x: r.midX + r.width * CGFloat(f), y: r.minY + 10))
            ribs.addLine(to: CGPoint(x: r.midX + r.width * CGFloat(f) * 0.35, y: r.maxY - 11))
        }
        let edge = Color.primary.opacity(0.45)
        for part in [cone, rim, stand, spout] {
            ctx.fill(part, with: .color(Color.primary.opacity(0.08)))
            ctx.fill(part, with: .color(tint.opacity(0.4)))
            ctx.stroke(part, with: .color(edge), lineWidth: 1.5)
        }
        ctx.stroke(ribs, with: .color(Color.primary.opacity(0.25)), lineWidth: 1)
    }

    /// Slightly tapered glass, open at the top.
    private static func cupPath(_ r: CGRect) -> Path {
        let inset = r.width * 0.1, c: CGFloat = 8
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + inset, y: r.maxY - c))
        p.addQuadCurve(to: CGPoint(x: r.minX + inset + c, y: r.maxY), control: CGPoint(x: r.minX + inset, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - inset - c, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - inset, y: r.maxY - c), control: CGPoint(x: r.maxX - inset, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        return p
    }

    private static func surfacePath(_ cup: CGRect, top: CGFloat, amp: CGFloat, t: Double) -> Path {
        var p = Path()
        let steps = 12
        for k in 0...steps {
            let x = cup.minX - 2 + (cup.width + 4) * CGFloat(k) / CGFloat(steps)
            let pt = CGPoint(x: x, y: top + amp * sin(CGFloat(k) * 1.1 + CGFloat(t) * 10))
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        return p
    }

    private static func liquidPath(_ cup: CGRect, top: CGFloat, amp: CGFloat, t: Double) -> Path {
        var p = surfacePath(cup, top: top, amp: amp, t: t)
        p.addLine(to: CGPoint(x: cup.maxX + 2, y: cup.maxY + 2))
        p.addLine(to: CGPoint(x: cup.minX - 2, y: cup.maxY + 2))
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
