import SwiftUI

// Signal Boss (id crossroads) - speed. Divided attention and timing: gate the channels that feed a
// shared core so glowing pulses from crossing channels never meet inside it.

extension GameInfo {
    static let crossroads = GameInfo(
        id: "crossroads",
        name: String(localized: "Signal Boss"),
        area: .speed,
        tagline: String(localized: "Gate the pulses. No clashes, no backups."),
        symbol: "circle.grid.cross.fill",
        howTo: [
            HowToStep(symbol: "circle.grid.cross.fill", title: String(localized: "Pulses race to the core"),
                      text: String(localized: "Glowing pulses run down channels into a shared core, from two sides at first and later from all four. Every pulse that gets through scores.")),
            HowToStep(symbol: "lock.fill", title: String(localized: "Tap a channel to gate it"),
                      text: String(localized: "Tap anywhere on a channel to close or open its gate. Gated pulses wait at the line and run on when you tap again.")),
            HowToStep(symbol: "exclamationmark.triangle.fill", title: String(localized: "No clashes, no backups"),
                      text: String(localized: "Pulses from crossing channels must never meet in the core. Do not let a queue reach the edge, and never keep a pulse with a flashing beacon waiting.")),
        ],
        // ~27 pulses at one per spawn interval (2.4 s, 0.07 s shorter per level): 3 per level L1-L9 = 30 x 45 = 1350 flawless (simulated flawless play averages 1260), less a slip = 1200
        refScore: 1200,
        makeView: { AnyView(CrossroadsView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x9C4468), ink: .dual(0x6E2645, 0xF4AECB),
                     backdrop: { CrossroadsWorkbench() }, icon: { CrossroadsIcon() })
    )
}

/// The board is dark in light and dark mode, and its copper stays dull, so only the pulses glow.
private enum Circuit {
    static let mask = Color(rgb: 0x1D141A)
    static let etched = Color(rgb: 0x2F2332)
    static let feed = Color(rgb: 0x87485E)
    static let drain = Color(rgb: 0x4A2D3C)
    static let plate = Color(rgb: 0xDC9FAC)
}

/// The night circuit board: ribbons of copper traces climb both sides from the bottom edge, past a chip, to solder pads.
private struct CrossroadsWorkbench: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Canvas { ctx, size in
            let w = size.width, h = size.height, u = min(w, h)
            func tone(_ light: UInt32, _ night: UInt32) -> GraphicsContext.Shading { .color(Color(rgb: dark ? night : light)) }
            /// A point measured in units of `u` from the bottom left corner, or the bottom right one.
            func at(_ x: CGFloat, _ y: CGFloat, right: Bool) -> CGPoint { CGPoint(x: right ? w - x * u : x * u, y: h - y * u) }
            func disc(_ c: CGPoint, _ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r * u, y: c.y - r * u, width: 2 * r * u, height: 2 * r * u)) }
            let board: [Color] = dark ? [Color(rgb: 0x161118), Color(rgb: 0x281B27)] : [Color(rgb: 0xFFF3F5), Color(rgb: 0xF5D6DB)]
            ctx.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: board), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            let copper = tone(0xE8BBC4, 0x472C39)
            let hole = tone(0xFBE8EB, 0x1C1319)
            let rows = h / u

            // Each ribbon leaves the bottom edge, bends 45 degrees toward the side and climbs to a staggered row of pads.
            var traces = Path()
            var pads: [CGPoint] = []
            for right in [false, true] {
                let count = right ? 5 : 4
                let foot: CGFloat = right ? 0.2 : 0.3
                let wall: CGFloat = right ? 0.035 : 0.045
                let bend: CGFloat = right ? 0.44 : 0.1
                for i in 0..<count {
                    let k = CGFloat(i) * 0.042
                    let low = bend + k * 0.414
                    let top = rows * (right ? 0.86 : 0.74) - CGFloat(i) * 0.075
                    let end = at(wall + k, max(top, low + foot - wall + 0.02), right: right)
                    traces.addLines([at(foot + k, right ? 0.2 : -0.02, right: right), at(foot + k, low, right: right),
                                     at(wall + k, low + foot - wall, right: right), end])
                    pads.append(end)
                }
            }
            // A short ribbon crosses the top left corner.
            for i in 0..<3 {
                let d = (0.2 + CGFloat(i) * 0.05) * u
                traces.addLines([CGPoint(x: d, y: -2), CGPoint(x: d, y: d * 0.3), CGPoint(x: d * 0.3, y: d), CGPoint(x: -2, y: d)])
            }
            ctx.stroke(traces, with: copper, style: StrokeStyle(lineWidth: max(1, u * 0.013), lineJoin: .round))
            // Loose pads along the bottom, clear of the chip.
            for (x, y) in [(0.07, 0.07), (0.15, 0.07), (0.07, 0.15), (0.49, 0.05), (0.55, 0.05)] as [(CGFloat, CGFloat)] {
                pads.append(at(x, y, right: false))
            }
            for p in pads {
                ctx.fill(disc(p, 0.021), with: copper)
                ctx.fill(disc(p, 0.009), with: hole)
            }

            // The chip in the bottom right corner, its top pins in line with the ribbon that starts there.
            let chip = CGRect(x: w - 0.389 * u, y: h - 0.3 * u, width: 0.21 * u, height: 0.21 * u)
            var pins = Path()
            for i in 0..<5 {
                let f = (CGFloat(i) + 0.5) / 5
                pins.addRect(CGRect(x: chip.minX + chip.width * f - 0.009 * u, y: chip.minY - 0.028 * u, width: 0.018 * u, height: chip.height + 0.056 * u))
                pins.addRect(CGRect(x: chip.minX - 0.028 * u, y: chip.minY + chip.height * f - 0.009 * u, width: chip.width + 0.056 * u, height: 0.018 * u))
            }
            ctx.fill(pins, with: tone(0xE1AFBB, 0x56333F))
            ctx.fill(Path(roundedRect: chip, cornerRadius: 0.02 * u), with: tone(0xECC7CE, 0x0F0B11))
            ctx.stroke(Path(roundedRect: chip.insetBy(dx: 0.04 * u, dy: 0.04 * u), cornerRadius: 0.012 * u),
                       with: tone(0xE1AFBB, 0x281D29), lineWidth: max(1, u * 0.008))
        }
        .clipped()
    }
}

/// Two traces meet at a chip: one pulse waits behind a closed gate, the other runs in.
private struct CrossroadsIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                CGRect(x: x * s, y: y * s, width: w * s, height: h * s)
            }
            let tile = Path(roundedRect: box(0.02, 0.02, 0.96, 0.96), cornerRadius: s * 0.22, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xC46789), Color(rgb: 0x772E4E)]),
                                                 startPoint: .zero, endPoint: pt(1, 1)))
            ctx.stroke(tile, with: .color(.white.opacity(0.45)), lineWidth: s * 0.025)

            var traces = Path()
            traces.addLines([pt(0.5, 0.5), pt(0.85, 0.5)])
            traces.addLines([pt(0.76, 0.2), pt(0.5, 0.46), pt(0.5, 0.54), pt(0.27, 0.77), pt(0.27, 0.85)])
            ctx.stroke(traces, with: .color(Color(rgb: 0xF5C7D0)), style: StrokeStyle(lineWidth: s * 0.06, lineCap: .round, lineJoin: .round))

            let die = Path(roundedRect: box(0.39, 0.36, 0.28, 0.28), cornerRadius: s * 0.07)
            ctx.fill(die, with: .color(Color(rgb: 0x201722)))
            ctx.stroke(die, with: .color(Color(rgb: 0xF5C7D0)), lineWidth: s * 0.035)
            ctx.fill(Path(roundedRect: box(0.275, 0.31, 0.06, 0.38), cornerRadius: s * 0.03), with: .color(.white))

            for (c, glow) in [(pt(0.16, 0.5), 0xFFC928), (pt(0.76, 0.2), 0x5CC4FF)] as [(CGPoint, UInt32)] {
                let r = s * 0.09
                let orb = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
                ctx.fill(orb, with: .radialGradient(Gradient(colors: [.white, Color(rgb: glow)]), center: c, startRadius: r * 0.2, endRadius: r))
                ctx.stroke(orb, with: .color(Color(rgb: 0x201722)), lineWidth: s * 0.03)
            }
        }
    }
}

/// Pure junction model. Approaches: 0 from the left heading right, 1 from the top heading down,
/// 2 from the right heading left, 3 from the bottom heading up. Even approaches form the
/// horizontal road, odd ones the vertical road. A car's position `s` is the distance of its front
/// bumper from the area edge it entered at, in points.
struct CrossroadsLogic {
    struct Car: Identifiable, Equatable {
        let id: Int
        let approach: Int
        let speed: Double
        let color: Int
        let isPriority: Bool
        /// Nominal time the car reaches its stop line, used by the priority spacing rule.
        let arrival: Double
        var s = 0.0
        /// Position at the start of the last step, for smooth drawing between ticks.
        var prevS = 0.0
        var heldFor = 0.0
        var stopped = false
        var scored = false
        var missed = false
    }

    enum Event: Equatable {
        case cleared
        case collision(x: Double, y: Double)
        case jam(approach: Int)
        case priorityMiss
    }

    static let laneWidth = 34.0
    static let box = 2 * laneWidth
    static let carLength = 24.0
    static let carWidth = 16.0
    static let gap = 6.0
    static let stopGap = 4.0
    static let priorityWindow = 2.0
    static let priorityPatience = 1.5

    static func approachCount(level: Int) -> Int { level >= 10 ? 4 : level >= 5 ? 3 : 2 }
    static func baseSpeed(level: Int) -> Double { 70 + 4 * Double(level - 1) }
    static func spawnInterval(level: Int) -> Double { 2.4 - 0.07 * Double(level - 1) }
    static func mixedSpeeds(level: Int) -> Bool { level >= 6 }
    static func priorityChance(level: Int) -> Double { level >= 11 ? 0.2 : 0 }
    static func points(level: Int) -> Int { 10 * level }
    static func isHorizontal(_ a: Int) -> Bool { a % 2 == 0 }

    let width: Double
    let height: Double
    private(set) var cars: [Car] = []
    private(set) var held = [false, false, false, false]
    private(set) var time: Double
    private(set) var prevTime: Double
    private var nextSpawn: Double
    private var nextID = 0
    /// Recent priority arrival times per road (0 horizontal, 1 vertical).
    private var priorityArrivals: [[Double]] = [[], []]

    init(width: Double, height: Double, start: Double = 0) {
        self.width = width
        self.height = height
        time = start
        prevTime = start
        nextSpawn = start + 0.6
    }

    func laneLength(_ a: Int) -> Double { Self.isHorizontal(a) ? width : height }
    /// Where a front bumper enters the junction box.
    func entry(_ a: Int) -> Double { laneLength(a) / 2 - Self.laneWidth }
    func stopLine(_ a: Int) -> Double { entry(a) - Self.stopGap }
    /// Stopped cars that fit fully on screen behind the stop line.
    func queueCapacity(_ a: Int) -> Int { Int((stopLine(a) - Self.carLength) / (Self.carLength + Self.gap)) + 1 }
    func isCommitted(_ c: Car) -> Bool { c.s > stopLine(c.approach) }
    func hasCleared(_ c: Car) -> Bool { c.s - Self.carLength >= entry(c.approach) + Self.box }

    /// Area rectangle covering lane `a` between along-lane distances s0 and s1, `across` wide.
    func laneRect(_ a: Int, from s0: Double, to s1: Double, across: Double = laneWidth) -> CGRect {
        let mid: Double = Self.laneWidth / 2, len: Double = s1 - s0, half: Double = across / 2
        let x0: Double = width / 2 - mid - half, x1: Double = width / 2 + mid - half
        let y0: Double = height / 2 - mid - half, y1: Double = height / 2 + mid - half
        switch a {
        case 0: return CGRect(x: s0, y: y1, width: len, height: across)
        case 1: return CGRect(x: x0, y: s0, width: across, height: len)
        case 2: return CGRect(x: width - s1, y: y0, width: len, height: across)
        default: return CGRect(x: x1, y: height - s1, width: across, height: len)
        }
    }

    func carRect(_ a: Int, at s: Double) -> CGRect {
        laneRect(a, from: s - Self.carLength, to: s, across: Self.carWidth)
    }

    mutating func toggle(_ a: Int) { held[a].toggle() }
    mutating func setHeld(_ a: Int, _ value: Bool) { held[a] = value }

    /// Advances the junction to game time `now`, spawning with `level`, and reports what happened.
    mutating func step<R: RandomNumberGenerator>(to now: Double, level: Int, using rng: inout R) -> [Event] {
        var events: [Event] = []
        prevTime = time
        for i in cars.indices { cars[i].prevS = cars[i].s }
        // Small sub-steps so a fast car can never tunnel through a crossing one.
        while time < now {
            let dt = min(0.05, now - time)
            time += dt
            if time >= nextSpawn { spawn(level: level, events: &events, rng: &rng) }
            move(dt, events: &events)
        }
        return events
    }

    private mutating func spawn<R: RandomNumberGenerator>(level: Int, events: inout [Event], rng: inout R) {
        nextSpawn = time + Self.spawnInterval(level: level) * Double.random(in: 0.7...1.3, using: &rng)
        let a = Int.random(in: 0..<Self.approachCount(level: level), using: &rng)
        if let last = cars.last(where: { $0.approach == a }), last.s < Self.carLength + Self.gap {
            // A moving car still entering: try again shortly. A stopped one means the queue is full.
            guard last.stopped else { nextSpawn = time + 0.1; return }
            jam(a, events: &events)
        }
        let speed = Self.baseSpeed(level: level)
            * (Self.mixedSpeeds(level: level) ? Double.random(in: 0.8...1.25, using: &rng) : 1)
        let arrival = time + stopLine(a) / speed
        let road = a % 2
        var priority = Double.random(in: 0..<1, using: &rng) < Self.priorityChance(level: level)
        if priority, priorityArrivals[1 - road].contains(where: { abs($0 - arrival) < Self.priorityWindow }) {
            priority = false
        }
        if priority {
            let t = time
            priorityArrivals[road].removeAll { $0 < t - 10 }
            priorityArrivals[road].append(arrival)
        }
        nextID += 1
        cars.append(Car(id: nextID, approach: a, speed: speed, color: Int.random(in: 0..<5, using: &rng),
                        isPriority: priority, arrival: arrival))
    }

    private mutating func jam(_ a: Int, events: inout [Event]) {
        let stop = stopLine(a)
        cars.removeAll { $0.approach == a && $0.s <= stop }
        events.append(.jam(approach: a))
    }

    private mutating func move(_ dt: Double, events: inout [Event]) {
        // Cars of one approach sit in the array front to back, so each leader moves before its follower.
        var leaderRear: [Double?] = [nil, nil, nil, nil]
        var jammed: [Int] = []
        for i in cars.indices {
            var c = cars[i]
            let a = c.approach, stop = stopLine(a)
            var limit = c.s + c.speed * dt
            if let rear = leaderRear[a] { limit = min(limit, rear - Self.gap) }
            let waiting = held[a] && c.s <= stop
            if waiting { limit = min(limit, stop) }
            let next = max(c.s, limit)
            c.stopped = next - c.s < 1e-9
            c.s = next
            if c.stopped && waiting { c.heldFor += dt }
            if c.isPriority && !c.missed && c.heldFor > Self.priorityPatience {
                c.missed = true
                events.append(.priorityMiss)
            }
            if c.stopped && c.s < Self.carLength && !jammed.contains(a) { jammed.append(a) }
            if !c.scored && hasCleared(c) {
                c.scored = true
                events.append(.cleared)
            }
            leaderRear[a] = c.s - Self.carLength
            cars[i] = c
        }
        for a in jammed { jam(a, events: &events) }

        var gone = Set<Int>()
        for h in cars where Self.isHorizontal(h.approach) && isCommitted(h) && !hasCleared(h) {
            let hr = carRect(h.approach, at: h.s).insetBy(dx: 1, dy: 1)
            for v in cars where !Self.isHorizontal(v.approach) && isCommitted(v) && !hasCleared(v) {
                guard !gone.contains(h.id), !gone.contains(v.id) else { continue }
                let vr = carRect(v.approach, at: v.s).insetBy(dx: 1, dy: 1)
                guard hr.intersects(vr) else { continue }
                let hit = hr.intersection(vr)
                gone.insert(h.id)
                gone.insert(v.id)
                events.append(.collision(x: hit.midX, y: hit.midY))
            }
        }
        let w = width, h = height
        cars.removeAll { c in
            gone.contains(c.id) || c.s - Self.carLength > (Self.isHorizontal(c.approach) ? w : h)
        }
    }
}

/// Everything on the board that stands still: etching, channels, core and gates.
/// Equatable, so it is redrawn only when a gate is tapped or a channel opens, never per frame.
private struct CrossroadsBoard: View, Equatable {
    let width: Double
    let height: Double
    let lanes: [Int]
    let held: [Bool]

    var body: some View {
        Canvas { ctx, size in
            typealias L = CrossroadsLogic
            let l = L(width: width, height: height)
            let cx = width / 2, cy = height / 2
            etch(&ctx, cx: cx, cy: cy)

            // A thin copper trace per channel: bright on its way to the core, dull after it, with a contact at the edge it starts from.
            for a in lanes {
                let end = l.laneLength(a)
                ctx.fill(Path(l.laneRect(a, from: end / 2, to: end, across: 4)), with: .color(Circuit.drain))
                ctx.fill(Path(l.laneRect(a, from: 0, to: l.stopLine(a), across: 16)), with: .color(Circuit.etched))
                ctx.fill(Path(l.laneRect(a, from: 0, to: end / 2, across: 4)), with: .color(Circuit.feed))
                ctx.fill(Path(roundedRect: l.laneRect(a, from: -6, to: 7, across: 22), cornerRadius: 3), with: .color(Circuit.feed))
            }

            // The shared core: a chip where the traces cross.
            let core = CGRect(x: cx - 30, y: cy - 30, width: 60, height: 60)
            ctx.fill(Path(roundedRect: core, cornerRadius: 12), with: .color(Circuit.mask.opacity(0.75)))
            ctx.stroke(Path(roundedRect: core.insetBy(dx: 9, dy: 9), cornerRadius: 6), with: .color(Circuit.drain), lineWidth: 2)
            ctx.stroke(Path(roundedRect: core, cornerRadius: 12), with: .color(Circuit.plate), lineWidth: 2.5)

            // Gates: a solid red bar when closed, two contacts with a gap between them when open.
            for a in lanes {
                let stop = l.stopLine(a)
                let bar = l.laneRect(a, from: stop + 1, to: stop + 7)
                if held[a] {
                    ctx.fill(Path(roundedRect: bar, cornerRadius: 2), with: .color(Theme.bad))
                    ctx.stroke(Path(roundedRect: bar, cornerRadius: 2), with: .color(.white), lineWidth: 1)
                } else {
                    let flat = L.isHorizontal(a)
                    for far in [false, true] {
                        let post = flat ? CGRect(x: bar.minX, y: far ? bar.maxY - 7 : bar.minY, width: 6, height: 7)
                                        : CGRect(x: far ? bar.maxX - 7 : bar.minX, y: bar.minY, width: 7, height: 6)
                        ctx.fill(Path(roundedRect: post, cornerRadius: 2), with: .color(Circuit.plate))
                    }
                }
            }
            ctx.stroke(Theme.shape.path(in: CGRect(origin: .zero, size: size)), with: .color(Circuit.feed), lineWidth: 4)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Faint traces and small chips in the four outer corners, away from the channels.
    private func etch(_ ctx: inout GraphicsContext, cx: Double, cy: Double) {
        let q = min(cx, cy) - CrossroadsLogic.laneWidth
        for corner in 0..<4 {
            let right = corner % 2 == 1, low = corner > 1
            func at(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: right ? 2 * cx - x * q : x * q, y: low ? 2 * cy - y * q : y * q)
            }
            var lines = Path()
            if right == low {
                for d in [0.34, 0.44, 0.54] {
                    lines.addLines([at(d, 0), at(d, d * 0.4), at(d * 0.4, d), at(0, d)])
                }
                ctx.stroke(lines, with: .color(Circuit.etched), lineWidth: 2)
            } else {
                for i in 0..<4 {
                    let k = 0.17 + Double(i) * 0.08
                    lines.addLines([at(k, 0.06), at(k, 0.52)])
                    lines.addLines([at(0.06, k), at(0.52, k)])
                }
                ctx.stroke(lines, with: .color(Circuit.etched), lineWidth: 3)
                let a = at(0.12, 0.12), b = at(0.46, 0.46)
                let body = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
                ctx.fill(Path(roundedRect: body, cornerRadius: 4), with: .color(Color(rgb: 0x281B21)))
            }
        }
    }
}

struct CrossroadsView: View {
    private struct Flash {
        let x: Double
        let y: Double
        let time: Double
    }

    let session: GameSession
    @State private var logic: CrossroadsLogic?
    @State private var rng = SystemRandomNumberGenerator()
    @State private var field: CGSize = .zero
    @State private var stepDate = Date()
    @State private var flashes: [Flash] = []
    @State private var touching: Set<Int> = []

    private static let arrows = ["arrow.right", "arrow.down", "arrow.left", "arrow.up"]
    /// Pulse fills, made once instead of mixed again for every pulse in every frame.
    private static let orbs: [Gradient] = Theme.palette.map { Gradient(colors: [.white, $0.lit, $0]) }
    private static let priorityOrb = Gradient(colors: [.white, .white, Color(white: 0.82)])

    var body: some View {
        ZStack {
            if let logic {
                CrossroadsBoard(width: logic.width, height: logic.height, lanes: visible(logic), held: logic.held).equatable()
                TimelineView(.animation(paused: !session.isRunning)) { tl in
                    let k = blend(at: tl.date, logic)
                    Canvas { ctx, _ in draw(&ctx, logic, blend: k) }
                }
                ForEach(visible(logic), id: \.self) { target($0, logic) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Circuit.mask)
        .clipShape(Theme.shape)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { field = $0 }
        .padding(8)
        .task { await run() }
    }

    /// Whole sentences, so each one can be translated on its own.
    private static func label(_ a: Int, held: Bool) -> String {
        switch (a, held) {
        case (0, false): String(localized: "Channel from the left, gate open")
        case (0, true): String(localized: "Channel from the left, gate closed")
        case (1, false): String(localized: "Channel from the top, gate open")
        case (1, true): String(localized: "Channel from the top, gate closed")
        case (2, false): String(localized: "Channel from the right, gate open")
        case (2, true): String(localized: "Channel from the right, gate closed")
        case (_, false): String(localized: "Channel from the bottom, gate open")
        case (_, true): String(localized: "Channel from the bottom, gate closed")
        }
    }

    private func visible(_ l: CrossroadsLogic) -> [Int] {
        let n = CrossroadsLogic.approachCount(level: session.level)
        return (0..<4).filter { a in a < n || l.cars.contains { $0.approach == a } }
    }

    /// Fraction of the last step to show. Drawing lags the model by at most one tick, so a pulse
    /// never overshoots a stop line and the picture never runs backwards.
    private func blend(at date: Date, _ l: CrossroadsLogic) -> Double {
        guard session.isRunning, l.time > l.prevTime else { return 1 }
        return min(max(date.timeIntervalSince(stepDate) / (l.time - l.prevTime), 0), 1)
    }

    /// Only what moves: trails, pulses and flashes. The rest is `CrossroadsBoard`.
    private func draw(_ ctx: inout GraphicsContext, _ l: CrossroadsLogic, blend k: Double) {
        typealias L = CrossroadsLogic
        let t = l.prevTime + (l.time - l.prevTime) * k

        // Moving pulses leave a faint trail; queued ones do not.
        for c in l.cars where !c.stopped {
            let s = c.prevS + (c.s - c.prevS) * k
            let tint: Color = c.isPriority ? .white : Theme.palette[c.color + 1]
            let trail = l.laneRect(c.approach, from: s - L.carLength - 12, to: s - L.carLength + 4, across: L.carWidth - 8)
            ctx.fill(Path(roundedRect: trail, cornerRadius: 4), with: .color(tint.opacity(0.25)))
        }

        let blink = Int(t * 5) % 2 == 0
        for c in l.cars {
            let s = c.prevS + (c.s - c.prevS) * k
            let tint: Color = c.isPriority ? .white : Theme.palette[c.color + 1]
            let rect = l.carRect(c.approach, at: s)
            // A round orb with a soft halo and a bright centre. The dark ring lifts it off the copper.
            let r: Double = L.carWidth / 2 + 2
            let mx = rect.midX, my = rect.midY
            let halo = CGRect(x: mx - r * 1.9, y: my - r * 1.9, width: r * 3.8, height: r * 3.8)
            let orb = CGRect(x: mx - r, y: my - r, width: 2 * r, height: 2 * r)
            ctx.fill(Path(ellipseIn: halo), with: .color(tint.opacity(0.22)))
            ctx.fill(Path(ellipseIn: orb.insetBy(dx: -2, dy: -2)), with: .color(Circuit.mask))
            ctx.fill(Path(ellipseIn: orb), with: .radialGradient(c.isPriority ? Self.priorityOrb : Self.orbs[c.color + 1],
                                                                  center: CGPoint(x: mx, y: my), startRadius: 0, endRadius: r))
            if c.isPriority {
                let pr: Double = blink ? r + 6 : r + 3
                let beacon = CGRect(x: mx - pr, y: my - pr, width: 2 * pr, height: 2 * pr)
                ctx.stroke(Path(ellipseIn: beacon), with: .color(Theme.bad), lineWidth: 3)
            }
        }

        for f in flashes where t >= f.time && t - f.time < 0.5 {
            let p = (t - f.time) / 0.5, r = 10 + 26 * p
            let ring = CGRect(x: f.x - r, y: f.y - r, width: 2 * r, height: 2 * r)
            ctx.fill(Path(ellipseIn: ring), with: .color(Theme.bad.opacity(0.5 * (1 - p))))
            ctx.stroke(Path(ellipseIn: ring), with: .color(Theme.bad.opacity(1 - p)), lineWidth: 3)
        }
    }

    private func target(_ a: Int, _ l: CrossroadsLogic) -> some View {
        let cx = l.width / 2, cy = l.height / 2, lw = CrossroadsLogic.laneWidth, band = 44.0
        let stop = l.stopLine(a)
        let area: CGRect, badge: CGPoint
        switch a {
        case 0:
            area = CGRect(x: 0, y: cy - lw, width: cx - lw, height: 2 * lw + band)
            badge = CGPoint(x: stop - 16, y: cy + lw + 20)
        case 1:
            area = CGRect(x: cx - lw - band, y: 0, width: 2 * lw + band, height: cy - lw)
            badge = CGPoint(x: cx - lw - 20, y: stop - 16)
        case 2:
            area = CGRect(x: cx + lw, y: cy - lw - band, width: l.width - cx - lw, height: 2 * lw + band)
            badge = CGPoint(x: l.width - stop + 16, y: cy - lw - 20)
        default:
            area = CGRect(x: cx - lw, y: cy + lw, width: 2 * lw + band, height: l.height - cy - lw)
            badge = CGPoint(x: cx + lw + 20, y: l.height - stop + 16)
        }
        let held = l.held[a]
        return ZStack {
            Color.clear
                .contentShape(Rectangle())
                .frame(width: area.width, height: area.height)
                .position(x: area.midX, y: area.midY)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            guard !touching.contains(a) else { return }
                            touching.insert(a)
                            toggle(a)
                        }
                        .onEnded { _ in touching.remove(a) }
                )
                .accessibilityElement()
                .accessibilityLabel(Self.label(a, held: held))
                .accessibilityHint("Opens or closes the gate")
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("road.\(a)")
                .accessibilityAction { toggle(a) }
            signal(held: held, arrow: Self.arrows[a])
                .position(badge)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// Open is a hollow green pad with the travel arrow; closed is a solid red square with a lock.
    private func signal(held: Bool, arrow: String) -> some View {
        Image(systemName: held ? "lock.fill" : arrow)
            .font(.system(size: 15, weight: .heavy))
            .foregroundStyle(held ? Color.white : Theme.good)
            .frame(width: 32, height: 32)
            .background {
                if held {
                    RoundedRectangle(cornerRadius: 7).fill(Theme.bad)
                    RoundedRectangle(cornerRadius: 7).strokeBorder(.white, lineWidth: 2)
                } else {
                    Circle().fill(Circuit.mask)
                    Circle().strokeBorder(Theme.good, lineWidth: 3)
                }
            }
    }

    private func toggle(_ a: Int) {
        guard session.isRunning else { return }
        logic?.toggle(a)
    }

    private func run() async {
        while field.width < 200 || field.height < 300 {
            guard await session.sleep(0.05) else { return }
        }
        logic = CrossroadsLogic(width: field.width, height: field.height, start: session.elapsed)
        repeat {
            guard var l = logic else { return }
            let events = l.step(to: session.elapsed, level: session.level, using: &rng)
            logic = l
            stepDate = Date()
            for e in events {
                switch e {
                case .cleared:
                    session.correct(points: CrossroadsLogic.points(level: session.level))
                case let .collision(x, y):
                    session.wrong()
                    flashes.append(Flash(x: x, y: y, time: l.time))
                case let .jam(a):
                    session.wrong()
                    let edge = l.laneRect(a, from: 0, to: CrossroadsLogic.carLength)
                    flashes.append(Flash(x: edge.midX, y: edge.midY, time: l.time))
                case .priorityMiss:
                    session.wrong()
                }
            }
            flashes.removeAll { l.time - $0.time > 0.6 }
        } while await session.sleep(0.03)
    }
}
