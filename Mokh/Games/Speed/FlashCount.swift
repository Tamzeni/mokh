import SwiftUI

// Flash Count - speed. Paradigm: enumeration of briefly exposed dot arrays (subitizing / estimation).

extension GameInfo {
    static let flashCount = GameInfo(
        id: "flashCount",
        name: "Flash Count",
        area: .speed,
        tagline: "How many dots flashed?",
        symbol: "circle.grid.3x3.fill",
        howTo: [
            HowToStep(symbol: "circle.grid.3x3.fill", title: "Dots flash",
                      text: "A few dots appear for a moment, then vanish."),
            HowToStep(symbol: "number.circle.fill", title: "Pick the count",
                      text: "Tap the button with the number of dots you saw."),
            HowToStep(symbol: "eye.fill", title: "Only the blue ones",
                      text: "Higher levels show more dots for less time, and add dots in another colour. Then count only the blue dots."),
        ],
        // ~30 trials in 60 s (about 2 s each), ~25 correct at a mean level near 6: 25 x 10 x 6 = 1500
        refScore: 1500,
        makeView: { AnyView(FlashCountView(session: $0)) }
    )
}

struct FlashCountLogic {
    /// Position in the unit square of the board.
    struct Dot: Equatable {
        var x: Double
        var y: Double
        var isTarget: Bool
    }

    struct Trial {
        var dots: [Dot]
        var count: Int
        var options: [Int]
        var exposure: Double
        var distractors: Int { dots.count - count }
    }

    /// Dots sit one per cell of a grid x grid board, so they never overlap.
    static let grid = 6
    /// Max offset from the cell centre, in cells. Dots are half a cell wide.
    static let jitter = 0.2
    static let targetColor = Theme.palette[1]
    static let distractorColor = Theme.palette[5]

    static func countRange(level: Int) -> ClosedRange<Int> {
        let hi = min(4 + level / 2, 14)
        return min(2 + level / 4, hi)...hi
    }

    static func exposure(level: Int) -> Double { 0.9 - Double(level - 1) * 0.65 / 19 }

    static func maxDistractors(level: Int) -> Int { level < 8 ? 0 : min(1 + (level - 6) / 2, 6) }

    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let count = Int.random(in: countRange(level: level), using: &rng)
        let maxD = maxDistractors(level: level)
        let distractors = maxD == 0 ? 0 : Int.random(in: 1...maxD, using: &rng)
        let cells = Array(0..<(grid * grid)).shuffled(using: &rng).prefix(count + distractors)
        let g = Double(grid)
        let dots = cells.enumerated().map { i, cell in
            Dot(x: (Double(cell % grid) + 0.5 + Double.random(in: -jitter...jitter, using: &rng)) / g,
                y: (Double(cell / grid) + 0.5 + Double.random(in: -jitter...jitter, using: &rng)) / g,
                isTarget: i < count)
        }
        var options: Set = [count]
        // Counting every dot is the typical slip, so offer that total as a lure.
        if distractors > 0 { options.insert(count + distractors) }
        while options.count < 4 {
            let v = count + Int.random(in: -3...3, using: &rng)
            if v >= 1 { options.insert(v) }
        }
        return Trial(dots: dots, count: count, options: options.sorted(), exposure: exposure(level: level))
    }
}

struct FlashCountView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: FlashCountLogic.Trial?
    @State private var showDots = false
    @State private var answered = true
    @State private var round = 0

    var body: some View {
        VStack(spacing: 16) {
            let filtered = (trial?.distractors ?? 0) > 0
            // The filter banner wears the target colour, so it doubles as a colour key.
            let tint = filtered ? FlashCountLogic.targetColor : Area.speed.color
            Text(filtered ? "Count the blue dots" : "How many dots?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(filtered ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(filtered ? AnyShapeStyle(Theme.gradient(tint)) : AnyShapeStyle(tint.opacity(0.14)), in: Capsule())
                .overlay(Capsule().strokeBorder(filtered ? Color.white.opacity(0.22) : tint.opacity(0.25), lineWidth: 1))
            board
            HStack(spacing: 12) {
                ForEach(trial?.options ?? [], id: \.self) { n in
                    Button("\(n)") { answer(n) }
                        .buttonStyle(ChoiceButtonStyle(tint: Area.speed.color))
                        .accessibilityIdentifier("answer.\(n)")
                }
            }
            .frame(height: 64)
            .disabled(answered)
            .opacity(answered ? 0.4 : 1)
        }
        .padding(16)
        .task(id: round) { await play() }
    }

    private var board: some View {
        ZStack {
            Theme.shape.fill(Theme.card)
                .overlay(LinearGradient(colors: [Area.speed.color.opacity(0.06), .clear], startPoint: .top, endPoint: .center))
                .clipShape(Theme.shape)
                .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let d = min(w, h) / Double(FlashCountLogic.grid) * 0.5
                if showDots, let trial {
                    // No entrance animation: the dots must be fully visible for the whole exposure.
                    ZStack {
                        ForEach(trial.dots.indices, id: \.self) { i in
                            let dot = trial.dots[i]
                            let c = dot.isTarget ? FlashCountLogic.targetColor : FlashCountLogic.distractorColor
                            Circle()
                                .fill(RadialGradient(colors: [c.lit, c.deep], center: UnitPoint(x: 0.35, y: 0.3),
                                                     startRadius: 0, endRadius: d * 0.75))
                                .frame(width: d, height: d)
                                .position(x: dot.x * w, y: dot.y * h)
                        }
                    }
                    // One shadow for all the dots, not one each.
                    .compositingGroup()
                    .shadow(color: .black.opacity(0.18), radius: 2, y: 1.5)
                } else if !answered {
                    Image(systemName: "questionmark")
                        .font(Theme.title(40))
                        .foregroundStyle(Theme.gradient(Area.speed.color))
                        .frame(width: 84, height: 84)
                        .background(Area.speed.color.opacity(0.12), in: Circle())
                        .frame(width: w, height: h)
                }
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func play() async {
        if round > 0 { guard await session.sleep(0.2) else { return } }
        let t = FlashCountLogic.trial(level: session.level, using: &rng)
        trial = t
        showDots = true
        answered = false
        guard await session.sleep(t.exposure) else { return }
        showDots = false
    }

    private func answer(_ n: Int) {
        guard let trial, !answered else { return }
        answered = true
        showDots = false
        if n == trial.count { session.correct() } else { session.wrong() }
        round += 1
    }
}
