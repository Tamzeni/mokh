import SwiftUI

// Flash Count - speed. Paradigm: enumeration of briefly exposed dot arrays (subitizing / estimation).

extension GameInfo {
    static let flashCount = GameInfo(
        id: "flashCount",
        name: String(localized: "Dot Burst"),
        area: .speed,
        tagline: String(localized: "Catch the flash. Call the count."),
        symbol: "circle.grid.3x3.fill",
        howTo: [
            HowToStep(symbol: "circle.grid.3x3.fill", title: String(localized: "Dots flash"),
                      text: String(localized: "A burst of dots appears for a moment, then vanishes.")),
            HowToStep(symbol: "number.circle.fill", title: String(localized: "Call the count"),
                      text: String(localized: "Tap the button with the number of dots you saw.")),
            HowToStep(symbol: "eye.fill", title: String(localized: "Only the blue ones"),
                      text: String(localized: "Later: more dots, less time, and dots in another colour. Then count only the blue ones.")),
        ],
        // ~30 trials in 60 s (about 2 s each), ~25 correct at a mean level near 6: 25 x 10 x 6 = 1500
        refScore: 1500,
        makeView: { AnyView(FlashCountView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x857010), ink: .dual(0x584700, 0xF0CB55),
                     backdrop: { FlashCountBackdrop() }, icon: { FlashCountIcon() })
    )
}

/// Meadow at dusk. Players count dots here, so the scene has no round specks at all: only bands, blades and long seed heads.
private struct FlashCountBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        let sky: [Gradient.Stop] = [
            .init(color: Color(rgb: dark ? 0x0D1A18 : 0xF8E0B4), location: 0),
            .init(color: Color(rgb: dark ? 0x13211A : 0xFFF5E0), location: 0.42),
            .init(color: Color(rgb: dark ? 0x3B321C : 0xFBDDA8), location: 0.8),
        ]
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let u = min(w, h)

            // Long thin clouds near the top corners.
            var clouds = Path()
            let streaks: [(x: CGFloat, y: CGFloat, len: CGFloat)] = [(-0.12, 0.07, 0.5), (0.66, 0.13, 0.5), (-0.2, 0.2, 0.42), (0.8, 0.27, 0.4)]
            for c in streaks {
                clouds.addEllipse(in: CGRect(x: c.x * w, y: c.y * h, width: c.len * w, height: 0.022 * h))
            }
            ctx.fill(clouds, with: .color(Color(rgb: dark ? 0x6B5A2C : 0xF3BE78).opacity(dark ? 0.22 : 0.32)))

            // Two rolling hills, low in the middle.
            var far = Path()
            far.move(to: CGPoint(x: 0, y: 0.74 * h))
            far.addCurve(to: CGPoint(x: w, y: 0.77 * h), control1: CGPoint(x: 0.35 * w, y: 0.84 * h),
                         control2: CGPoint(x: 0.6 * w, y: 0.84 * h))
            far.addLine(to: CGPoint(x: w, y: h))
            far.addLine(to: CGPoint(x: 0, y: h))
            ctx.fill(far, with: .color(Color(rgb: dark ? 0x1C2E1E : 0xF0EAC4)))
            var near = Path()
            near.move(to: CGPoint(x: 0, y: 0.86 * h))
            near.addCurve(to: CGPoint(x: w, y: 0.84 * h), control1: CGPoint(x: 0.4 * w, y: 0.88 * h),
                          control2: CGPoint(x: 0.7 * w, y: 0.93 * h))
            near.addLine(to: CGPoint(x: w, y: h))
            near.addLine(to: CGPoint(x: 0, y: h))
            ctx.fill(near, with: .color(Color(rgb: dark ? 0x14241A : 0xE6E8BC)))

            // Grass: tall at the sides, short in the middle. The sines only vary the blades, always the same way.
            var back = Path()
            var front = Path()
            let blades = 54
            for i in 0...blades {
                let f = CGFloat(i) / CGFloat(blades)
                let vary = abs(sin(CGFloat(i) * 12.9))
                let side = pow(abs(2 * f - 1), 3)
                let tall = u * (0.05 + 0.34 * side * (0.45 + 0.55 * vary))
                let lean = u * 0.09 * sin(CGFloat(i) * 5.3) * (0.3 + side)
                Self.blade(&back, x: f * w, base: h, tall: tall * 1.25, lean: -lean, wide: u * 0.016)
                Self.blade(&front, x: (f + 0.008) * w, base: h, tall: tall * 0.8, lean: lean, wide: u * 0.02)
            }
            // A few stalks with long seed heads.
            var heads = Path()
            let stalks: [(x: CGFloat, tall: CGFloat, lean: CGFloat)] = [(0.05, 0.54, -0.03), (0.1, 0.38, 0.05), (0.91, 0.42, -0.05), (0.95, 0.56, 0.02)]
            for s in stalks {
                let tip = CGPoint(x: s.x * w + s.lean * u, y: h - s.tall * u)
                Self.blade(&back, x: s.x * w, base: h, tall: s.tall * u, lean: s.lean * u, wide: u * 0.007)
                let head = Path(ellipseIn: CGRect(x: -0.012 * u, y: -0.07 * u, width: 0.024 * u, height: 0.14 * u))
                let turn = CGAffineTransform(translationX: tip.x, y: tip.y).rotated(by: s.lean * 4)
                heads.addPath(head, transform: turn)
            }
            let pale = GraphicsContext.Shading.color(Color(rgb: dark ? 0x0D1A11 : 0xA3B274))
            ctx.fill(back, with: pale)
            ctx.fill(heads, with: pale)
            ctx.fill(front, with: .color(Color(rgb: dark ? 0x07100A : 0x5F7D49)))
        }
        .background(LinearGradient(stops: sky, startPoint: .top, endPoint: .bottom))
    }

    static func blade(_ p: inout Path, x: CGFloat, base: CGFloat, tall: CGFloat, lean: CGFloat, wide: CGFloat) {
        let tip = CGPoint(x: x + lean, y: base - tall)
        p.move(to: CGPoint(x: x - wide / 2, y: base))
        p.addQuadCurve(to: tip, control: CGPoint(x: x - wide / 2, y: base - tall * 0.6))
        p.addQuadCurve(to: CGPoint(x: x + wide / 2, y: base), control: CGPoint(x: x + wide / 2, y: base - tall * 0.5))
        p.closeSubpath()
    }
}

/// One glowing firefly over the grass, on its own deep green tile.
private struct FlashCountIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                CGRect(x: x * s, y: y * s, width: w * s, height: h * s)
            }
            let tile = Path(roundedRect: box(0, 0, 1, 1), cornerRadius: 0.23 * s, style: .continuous)
            ctx.clip(to: tile)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x2F6243), Color(rgb: 0x0F271A)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: s)))
            let glow = Gradient(colors: [Color(rgb: 0xFFD84F).opacity(0.75), Color(rgb: 0xFFD84F).opacity(0)])
            ctx.fill(tile, with: .radialGradient(glow, center: CGPoint(x: 0.5 * s, y: 0.7 * s), startRadius: 0.08 * s, endRadius: 0.42 * s))

            var grass = Path()
            let blades: [(x: CGFloat, tall: CGFloat, lean: CGFloat)] = [(0.08, 0.4, 0.05), (0.2, 0.26, -0.06), (0.33, 0.16, 0.05),
                                                                        (0.66, 0.16, -0.05), (0.8, 0.28, 0.06), (0.93, 0.42, -0.05)]
            for b in blades {
                FlashCountBackdrop.blade(&grass, x: b.x * s, base: s, tall: b.tall * s, lean: b.lean * s, wide: 0.11 * s)
            }
            ctx.fill(grass, with: .color(Color(rgb: 0x5E9A56)))

            // Open wings, one mirrored from the other.
            let wing = Path(ellipseIn: box(-0.105, -0.36, 0.21, 0.4))
            var wings = Path()
            for side in [CGFloat(-1), 1] {
                let turn = CGAffineTransform(translationX: (0.5 + side * 0.07) * s, y: 0.42 * s).rotated(by: side * 1.05)
                wings.addPath(wing, transform: turn)
            }
            ctx.fill(wings, with: .color(Color(rgb: 0xE6F2D2).opacity(0.9)))

            // Dark abdomen with a lit tip, then the feelers and the head shield.
            let tail = Path(ellipseIn: box(0.36, 0.36, 0.28, 0.5))
            let lamp = Gradient(stops: [.init(color: Color(rgb: 0x54301B), location: 0.38), .init(color: Color(rgb: 0xFFC933), location: 0.42),
                                        .init(color: Color(rgb: 0xFFF6B8), location: 1)])
            ctx.fill(tail, with: .linearGradient(lamp, startPoint: CGPoint(x: 0, y: 0.36 * s), endPoint: CGPoint(x: 0, y: 0.86 * s)))
            var feelers = Path()
            for side in [CGFloat(-1), 1] {
                feelers.move(to: CGPoint(x: (0.5 + side * 0.03) * s, y: 0.26 * s))
                feelers.addQuadCurve(to: CGPoint(x: (0.5 + side * 0.15) * s, y: 0.1 * s), control: CGPoint(x: (0.5 + side * 0.04) * s, y: 0.13 * s))
            }
            ctx.stroke(feelers, with: .color(Color(rgb: 0xE6F2D2)), style: StrokeStyle(lineWidth: 0.03 * s, lineCap: .round))
            ctx.fill(Path(roundedRect: box(0.385, 0.23, 0.23, 0.24), cornerRadius: 0.1 * s), with: .color(Color(rgb: 0xC4552F)))
        }
    }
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
            let key = FlashCountLogic.targetColor
            Text(filtered ? "Count the blue dots" : "How many dots?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(filtered ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(filtered ? AnyShapeStyle(LinearGradient(colors: [key, key.deep], startPoint: .top, endPoint: .bottom))
                                     : AnyShapeStyle(Theme.card), in: Capsule())
                .overlay(Capsule().strokeBorder(filtered ? Color.white.opacity(0.22) : GameInfo.flashCount.tint.opacity(0.5), lineWidth: 1))
            board
            HStack(spacing: 12) {
                ForEach(trial?.options ?? [], id: \.self) { n in
                    Button { answer(n) } label: { Text(verbatim: "\(n)") }
                        .buttonStyle(ChoiceButtonStyle(tint: GameInfo.flashCount.tint))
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
            // A clearing after dark, the same in light and dark mode, left plain so only the dots stand out.
            Theme.shape.fill(LinearGradient(colors: [Color(rgb: 0x17362A), Color(rgb: 0x0C2018)], startPoint: .top, endPoint: .bottom))
                .overlay(Theme.shape.strokeBorder(Color(rgb: 0xD9B245).opacity(0.7), lineWidth: 2))
                .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let d = min(w, h) / Double(FlashCountLogic.grid) * 0.5
                if showDots, let trial {
                    // No entrance animation: the dots must be fully visible for the whole exposure.
                    ZStack {
                        ForEach(trial.dots.indices, id: \.self) { i in
                            let dot = trial.dots[i]
                            FlashCountDot(isTarget: dot.isTarget, size: d)
                                .position(x: dot.x * w, y: dot.y * h)
                        }
                    }
                } else if !answered {
                    Image(systemName: "questionmark")
                        .font(Theme.title(40))
                        .foregroundStyle(Color(rgb: 0xF0CB55))
                        .frame(width: 84, height: 84)
                        .background(Color(rgb: 0xF0CB55).opacity(0.14), in: Theme.shape)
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

/// Targets are solid blue, the others are orange rings: they differ in shape as well as hue.
private struct FlashCountDot: View {
    let isTarget: Bool
    let size: CGFloat

    var body: some View {
        Group {
            if isTarget {
                let c = FlashCountLogic.targetColor
                Circle().fill(RadialGradient(colors: [c.lit, c], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.75))
            } else {
                Circle().strokeBorder(FlashCountLogic.distractorColor, lineWidth: size * 0.22)
            }
        }
        .frame(width: size, height: size)
    }
}
