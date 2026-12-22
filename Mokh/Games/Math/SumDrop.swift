import SwiftUI

// Sum Drop - math. Equation blocks slide down a shaft; type an answer to pop its block before it lands.

extension GameInfo {
    static let sumDrop = GameInfo(
        id: "sumDrop",
        name: String(localized: "Free Fall"),
        area: .math,
        tagline: String(localized: "Solve the sums before they hit the floor."),
        symbol: "square.stack.3d.down.forward.fill",
        howTo: [
            HowToStep(symbol: "square.stack.3d.down.forward.fill", title: String(localized: "Blocks fall"),
                      text: String(localized: "Each block carries a sum: plus, minus, times or divide. Solve it before it hits the floor.")),
            HowToStep(symbol: "circle.grid.3x3.fill", title: String(localized: "Type the answer"),
                      text: String(localized: "Use the keypad. The moment your number matches any block, it pops. No enter key needed.")),
            HowToStep(symbol: "exclamationmark.triangle.fill", title: String(localized: "Misses"),
                      text: String(localized: "A block that lands is a miss. So is a full-length answer that matches nothing.")),
            HowToStep(symbol: "speedometer", title: String(localized: "Faster and harder"),
                      text: String(localized: "Numbers grow to two and three digits, and the blocks speed up.")),
        ],
        // ponytail: estimate, ~22 blocks a round now that sums are multi-digit; retune from real play data.
        refScore: 1300,
        makeView: { AnyView(SumDropView(session: $0)) }
    )
}

struct SumDropLogic {
    struct Problem: Equatable {
        let a: Int
        let op: ArithOp
        let b: Int
        var answer: Int { op.apply(a, b)! }
        var text: String { "\(a) \(op.symbol) \(b)" }
    }

    static let maxOnScreen = 5
    static func fallSeconds(level: Int) -> Double { 10.0 - 0.17 * Double(level - 1) }
    static func spawnInterval(level: Int) -> Double { 2.8 - 0.06 * Double(level - 1) }
    static func allowsNegative(level: Int) -> Bool { level >= 18 }
    /// Number size: 0 = up to 20, 1 = two-digit, 2 = three-digit, 3 = three-digit with two-digit times and divide.
    static func tier(level: Int) -> Int { level <= 3 ? 0 : level <= 8 ? 1 : level <= 14 ? 2 : 3 }

    /// A problem whose answer is not on screen and is not a typing prefix of one (or the reverse),
    /// so every answer pops exactly when it is fully typed. nil if none was found quickly.
    static func problem<R: RandomNumberGenerator>(level: Int, avoiding answers: [Int], using rng: inout R) -> Problem? {
        let taken = answers.map(String.init)
        for _ in 0..<40 {
            let p = make(tier: tier(level: level), negatives: allowsNegative(level: level), using: &rng)
            let s = String(p.answer)
            if !taken.contains(where: { $0.hasPrefix(s) || s.hasPrefix($0) }) { return p }
        }
        return nil
    }

    /// All four operations at every level; only the size of the numbers grows. Answers fit the 4-key entry.
    private static func make<R: RandomNumberGenerator>(tier: Int, negatives: Bool, using rng: inout R) -> Problem {
        func r(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &rng) }
        let top = [20, 99, 999, 999][tier]          // largest add/sub number
        let big = [1, 10, 100, 100][tier]           // smallest first number
        let small = [1, 10, 10, 10][tier]           // smallest second number
        let (ma, mb): (ClosedRange<Int>, ClosedRange<Int>) =
            [(2...5, 2...9), (2...9, 2...12), (11...30, 2...9), (11...25, 11...19)][tier]
        switch [ArithOp.add, .sub, .mul, .div].randomElement(using: &rng)! {
        case .add:
            let a = r(big...(top - small)); return Problem(a: a, op: .add, b: r(small...(top - a)))
        case .sub:
            let a = r((big + small)...top); return Problem(a: a, op: .sub, b: r(small...(negatives ? top : a)))
        case .mul:
            return Problem(a: r(ma), op: .mul, b: r(mb))
        case .div: // the times table read backwards, so it always divides exactly
            let b = r(ma), q = r(mb); return Problem(a: b * q, op: .div, b: Bool.random(using: &rng) ? b : q)
        }
    }
}

struct SumDropView: View {
    struct Block: Identifiable {
        let id: Int
        let problem: SumDropLogic.Problem
        let lane: Int
        let spawn: TimeInterval
        let fall: TimeInterval
    }

    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var blocks: [Block] = []
    @State private var entry = ""
    @State private var nextID = 0
    @State private var lastLane = -1
    @State private var clock = SmoothClock()

    private static let lanes = 3
    private static let blockHeight: CGFloat = 52
    private static let keys = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["-", "0", "del"]]

    private var showMinus: Bool {
        SumDropLogic.allowsNegative(level: session.level) || blocks.contains { $0.problem.answer < 0 }
    }

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in shaft(geo.size) }
            Text(entry.isEmpty ? " " : entry.replacingOccurrences(of: "-", with: "−"))
                .font(Theme.number(34))
                .frame(maxWidth: .infinity, minHeight: 50)
                .background {
                    Theme.shape.fill(Theme.card)
                        .overlay(Theme.shape.strokeBorder(entry.isEmpty ? Color.primary.opacity(0.06) : Area.math.color.opacity(0.6),
                                                          lineWidth: entry.isEmpty ? 1 : 2))
                        .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
                }
                .modifier(SumDropShake(trigger: session.wrongCount))
                .accessibilityIdentifier("sumDrop.entry")
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Self.keys, id: \.self) { row in
                    GridRow { ForEach(row, id: \.self) { key($0) } }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .task { await run() }
    }

    private func shaft(_ size: CGSize) -> some View {
        let laneWidth = size.width / CGFloat(Self.lanes)
        let travel = max(0, size.height - Self.blockHeight - 6)
        return TimelineView(.animation(paused: !session.isRunning)) { tl in
            let t = clock.time(session.elapsed, at: tl.date, running: session.isRunning)
            ZStack {
                ForEach(blocks) { b in
                    let p = min(max((t - b.spawn) / b.fall, 0), 1)
                    let face = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    Text(b.problem.text)
                        .font(Theme.number(24))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal, 6)
                        .frame(width: laneWidth - 10, height: Self.blockHeight)
                        // Gradient face on a darker lip, one soft shadow: at most five blocks move at once.
                        .background {
                            face.fill(Theme.gradient(Area.math.color))
                                .overlay(face.strokeBorder(.white.opacity(0.22), lineWidth: 1))
                                .background(Area.math.color.deep.mix(with: .black, by: 0.2), in: face.offset(y: 3))
                                .shadow(color: Area.math.color.deep.opacity(0.35), radius: 4, y: 3)
                        }
                        .position(x: laneWidth * (CGFloat(b.lane) + 0.5),
                                  y: Self.blockHeight / 2 + CGFloat(p) * travel)
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity),
                                                removal: .scale(scale: 1.3).combined(with: .opacity)))
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .background {
            // Lane guides: static hairlines that show the three drop columns.
            HStack(spacing: 0) {
                ForEach(0..<Self.lanes, id: \.self) { i in
                    if i > 0 { Rectangle().fill(Color.primary.opacity(0.05)).frame(width: 1) }
                    Color.clear
                }
            }
        }
        .overlay(alignment: .bottom) {
            // The landing line: a glowing strip (static, so its glow costs nothing per frame).
            Capsule()
                .fill(LinearGradient(colors: [Theme.bad.lit, Theme.bad, Theme.bad.lit], startPoint: .leading, endPoint: .trailing))
                .frame(height: 4)
                .shadow(color: Theme.bad.opacity(0.8), radius: 5)
                .padding(.horizontal, 6)
                .padding(.bottom, 1)
        }
        .clipShape(Theme.shape)
        .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
        .background { Theme.shape.fill(Theme.card).shadow(color: .black.opacity(0.07), radius: 10, y: 4) }
    }

    @ViewBuilder
    private func key(_ k: String) -> some View {
        switch k {
        case "-":
            if showMinus {
                Button { press(k) } label: { Text("−") }
                    .buttonStyle(ChoiceButtonStyle(tint: .gray))
                    .accessibilityIdentifier("key.minus")
                    .accessibilityLabel("Minus")
            } else {
                Color.clear.frame(height: 64)
            }
        case "del":
            Button { press(k) } label: { Image(systemName: "delete.left.fill") }
                .buttonStyle(ChoiceButtonStyle(tint: .gray))
                .accessibilityIdentifier("key.delete")
                .accessibilityLabel("Delete")
        default:
            Button { press(k) } label: { Text(k) }
                .buttonStyle(ChoiceButtonStyle(tint: Area.math.color))
                .accessibilityIdentifier("key.\(k)")
        }
    }

    private func press(_ k: String) {
        switch k {
        case "del": if !entry.isEmpty { entry.removeLast() }
        case "-": if entry.isEmpty { entry = "-" }
        default:
            if entry == "0" { entry = "" }
            if entry.count < 4 { entry += k }
        }
        guard let v = Int(entry) else { return }
        if let hit = blocks.first(where: { $0.problem.answer == v }) {
            withAnimation(Theme.motion(.snappy(duration: 0.18))) { blocks.removeAll { $0.id == hit.id } }
            entry = ""
            session.correct()
        } else if let longest = blocks.map({ String($0.problem.answer).count }).max(), entry.count >= longest {
            // Answers never prefix each other, so a full-length miss can never still become right.
            entry = ""
            session.wrong()
        }
    }

    private func run() async {
        var nextSpawn: TimeInterval = 0
        repeat {
            let t = session.elapsed
            let landed = blocks.filter { t - $0.spawn >= $0.fall }
            for b in landed {
                withAnimation(Theme.motion(.snappy(duration: 0.18))) { blocks.removeAll { $0.id == b.id } }
                session.wrong()
            }
            // A half-typed answer for a landed block must not run on into the next one.
            if !landed.isEmpty, !entry.isEmpty,
               !blocks.contains(where: { String($0.problem.answer).hasPrefix(entry) }) {
                entry = ""
            }
            if blocks.isEmpty { nextSpawn = min(nextSpawn, t + 0.25) }
            if t >= nextSpawn, blocks.count < SumDropLogic.maxOnScreen, spawn(at: t) {
                nextSpawn = t + SumDropLogic.spawnInterval(level: session.level)
            }
        } while await session.sleep(0.03)
    }

    private func spawn(at t: TimeInterval) -> Bool {
        let level = session.level
        guard let p = SumDropLogic.problem(level: level, avoiding: blocks.map(\.problem.answer), using: &rng) else {
            return false
        }
        let lane = (0..<Self.lanes).filter { $0 != lastLane }.randomElement(using: &rng)!
        lastLane = lane
        nextID += 1
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            blocks.append(Block(id: nextID, problem: p, lane: lane, spawn: t, fall: SumDropLogic.fallSeconds(level: level)))
        }
        return true
    }
}

/// session.elapsed only ticks about 30 times a second; this extrapolates between ticks so the
/// blocks move at display rate, and never runs backwards. Mutated during rendering on purpose:
/// it is not observed, so it cannot trigger updates.
private final class SmoothClock {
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

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct SumDropShake: ViewModifier {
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
