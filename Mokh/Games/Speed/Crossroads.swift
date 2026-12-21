import SwiftUI

// Signal Boss (id crossroads) - speed. Divided attention and timing: gate the channels that feed a
// shared core so glowing pulses from crossing channels never meet inside it.

extension GameInfo {
    static let crossroads = GameInfo(
        id: "crossroads",
        name: "Signal Boss",
        area: .speed,
        tagline: "Gate the pulses. No clashes, no backups.",
        symbol: "circle.grid.cross.fill",
        howTo: [
            HowToStep(symbol: "circle.grid.cross.fill", title: "Pulses race to the core",
                      text: "Glowing pulses run down channels into a shared core, from two sides at first and later from all four. Every pulse that gets through scores."),
            HowToStep(symbol: "lock.fill", title: "Tap a channel to gate it",
                      text: "Tap anywhere on a channel to close or open its gate. Gated pulses wait at the line and run on when you tap again."),
            HowToStep(symbol: "exclamationmark.triangle.fill", title: "No clashes, no backups",
                      text: "Pulses from crossing channels must never meet in the core. Do not let a queue reach the edge, and never keep a pulse with a flashing beacon waiting."),
        ],
        // ~27 pulses at one per spawn interval (2.4 s, 0.07 s shorter per level): 3 per level L1-L9 = 30 x 45 = 1350 flawless (simulated flawless play averages 1260), less a slip = 1200
        refScore: 1200,
        makeView: { AnyView(CrossroadsView(session: $0)) }
    )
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

    private static let names = ["from the left", "from the top", "from the right", "from the bottom"]
    private static let arrows = ["arrow.right", "arrow.down", "arrow.left", "arrow.up"]
    /// Channel floor: the same deep ink in light and dark mode, so the pulses glow against it.
    private static let channel = Color(red: 0.13, green: 0.14, blue: 0.24)
    private static let rim = Area.speed.color

    var body: some View {
        ZStack {
            if let logic {
                TimelineView(.animation(paused: !session.isRunning)) { tl in
                    let k = blend(at: tl.date, logic)
                    Canvas { ctx, _ in draw(&ctx, logic, blend: k) }
                }
                ForEach(visible(logic), id: \.self) { target($0, logic) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { field = $0 }
        .padding(8)
        .task { await run() }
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

    private func draw(_ ctx: inout GraphicsContext, _ l: CrossroadsLogic, blend k: Double) {
        typealias L = CrossroadsLogic
        let w = l.width, h = l.height, cx = w / 2, cy = h / 2, lw = L.laneWidth
        let t = l.prevTime + (l.time - l.prevTime) * k

        ctx.fill(Path(CGRect(x: 0, y: cy - lw, width: w, height: 2 * lw)), with: .color(Self.channel))
        ctx.fill(Path(CGRect(x: cx - lw, y: 0, width: 2 * lw, height: h)), with: .color(Self.channel))
        // Lit rims along the channel walls, stopping at the core.
        var rims = Path()
        for yy in [cy - lw, cy + lw] {
            for (x0, x1) in [(0.0, cx - lw), (cx + lw, w)] {
                rims.move(to: CGPoint(x: x0, y: yy))
                rims.addLine(to: CGPoint(x: x1, y: yy))
            }
        }
        for xx in [cx - lw, cx + lw] {
            for (y0, y1) in [(0.0, cy - lw), (cy + lw, h)] {
                rims.move(to: CGPoint(x: xx, y: y0))
                rims.addLine(to: CGPoint(x: xx, y: y1))
            }
        }
        ctx.stroke(rims, with: .color(Self.rim.opacity(0.6)), lineWidth: 1.5)
        var guides = Path()
        for (a, b) in [((0.0, cy), (cx - lw, cy)), ((cx + lw, cy), (w, cy)),
                       ((cx, 0.0), (cx, cy - lw)), ((cx, cy + lw), (cx, h))] {
            guides.move(to: CGPoint(x: a.0, y: a.1))
            guides.addLine(to: CGPoint(x: b.0, y: b.1))
        }
        ctx.stroke(guides, with: .color(.white.opacity(0.25)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 6]))
        // The shared core where the channels cross.
        let core = Path(roundedRect: CGRect(x: cx - lw + 3, y: cy - lw + 3, width: 2 * lw - 6, height: 2 * lw - 6), cornerRadius: 10)
        ctx.fill(core, with: .color(.white.opacity(0.06)))
        ctx.stroke(core, with: .color(Self.rim.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

        // Gates: a solid red bar when closed, a thin line when open.
        for a in visible(l) {
            let stop = l.stopLine(a)
            if l.held[a] {
                ctx.fill(Path(roundedRect: l.laneRect(a, from: stop + 1, to: stop + 7), cornerRadius: 2), with: .color(Theme.bad))
            } else {
                ctx.fill(Path(l.laneRect(a, from: stop + 1, to: stop + 3)), with: .color(.white.opacity(0.5)))
            }
        }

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
            let body = Path(roundedRect: rect, cornerRadius: L.carWidth / 2)
            let shade = Gradient(colors: [tint.lit, tint.deep])
            ctx.fill(body, with: .linearGradient(shade, startPoint: CGPoint(x: rect.minX, y: rect.minY),
                                                 endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
            ctx.stroke(body, with: .color(.white.opacity(0.5)), lineWidth: 1)
            // A bright spark at the leading end shows which way the pulse is heading.
            let head = l.laneRect(c.approach, from: s - 10, to: s - 4, across: 6)
            ctx.fill(Path(ellipseIn: head), with: .color(.white.opacity(0.85)))
            if c.isPriority {
                let mid = l.laneRect(c.approach, from: s - 17, to: s - 13, across: 4)
                let r = blink ? 4.5 : 3.0
                let dot = CGRect(x: mid.midX - r, y: mid.midY - r, width: 2 * r, height: 2 * r)
                ctx.fill(Path(ellipseIn: dot), with: .color(Theme.bad))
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
                .accessibilityLabel("Channel \(Self.names[a]), gate \(held ? "closed" : "open")")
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

    /// Open is a green circle with the travel arrow; closed is a red square with a lock.
    private func signal(held: Bool, arrow: String) -> some View {
        Image(systemName: held ? "lock.fill" : arrow)
            .font(.system(size: 15, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background {
                if held {
                    RoundedRectangle(cornerRadius: 7).fill(Theme.bad)
                } else {
                    Circle().fill(Theme.good)
                }
            }
            .overlay {
                if held { RoundedRectangle(cornerRadius: 7).strokeBorder(.white, lineWidth: 2) }
                else { Circle().strokeBorder(.white, lineWidth: 2) }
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
