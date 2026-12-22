import SwiftUI

// Scale Sense - problem solving. Paradigm: transitive inference from pairwise comparisons.

extension GameInfo {
    static let scaleSense = GameInfo(
        id: "scaleSense",
        name: String(localized: "Heavyweight"),
        area: .problem,
        tagline: String(localized: "Read the scales. Call heaviest or lightest."),
        symbol: "scalemass.fill",
        howTo: [
            HowToStep(symbol: "scalemass.fill", title: String(localized: "Read the scales"),
                      text: String(localized: "Each scale dips toward the heavier side. A flat scale means a tie.")),
            HowToStep(symbol: "arrow.down.circle.fill", title: String(localized: "Find the one asked for"),
                      text: String(localized: "Put the clues together and tap the heaviest shape, or the lightest when asked.")),
            HowToStep(symbol: "square.stack.3d.up.fill", title: String(localized: "More to weigh"),
                      text: String(localized: "Later: more shapes, more scales and pans holding several shapes at once.")),
        ],
        // ~20 puzzles: 6 at ~1.5 s (L1-2) + 6 at ~2.5 s (L3-4) + 3 at ~3 s (L5) + 5 at ~4.5 s (L6-7) = 55.5 s; (3 x (1+...+6) + 2 x 7) x 25 = 1925
        refScore: 1900,
        makeView: { AnyView(ScaleSenseView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x007F8F), ink: .dual(0x07525D, 0x8CE3EE),
                     backdrop: { MarketStallBackdrop() }, icon: { MarketStallIcon() })
    )
}

// MARK: - World: a market stall

/// Awning cloth: upright stripes with round lower ends. `odd` picks which half of the stripes to draw.
/// Always an odd number of stripes, so the cloth is the same on the left and the right.
private struct AwningStripes: Shape {
    /// Wished stripe width; the real one divides the cloth evenly.
    let stripe: CGFloat
    let odd: Bool

    func path(in rect: CGRect) -> Path {
        let n: Int = 2 * Int(rect.width / stripe / 2) + 1
        let step: CGFloat = rect.width / CGFloat(n)
        let round = RectangleCornerRadii(bottomLeading: step / 2, bottomTrailing: step / 2)
        var p = Path()
        for i in stride(from: odd ? 1 : 0, to: n, by: 2) {
            p.addRoundedRect(in: CGRect(x: rect.minX + CGFloat(i) * step, y: rect.minY, width: step, height: rect.height), cornerRadii: round)
        }
        return p
    }
}

/// Looking out from under a striped awning: open sky, two poles, and a painted counter with a crate of greens
/// and a basket of long loaves at its ends. No scales, weights, round fruit or signs, so nothing reads as a clue.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct MarketStallBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xDFF5F8, 0x001E24), tone(0xBCEAED, 0x004750)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let cloud = tone(0xEFFAFB, 0x005059), paint = tone(0x9EDBE0, 0x005B65), seam = tone(0x85CDD4, 0x00646E)
        let wood = tone(0xE2C59B, 0x685138), grain = tone(0xC7A472, 0x584431), leaf = tone(0x8FC3A4, 0x3F7A62), leafDeep = tone(0x74AF90, 0x2F6350)
        let crust = tone(0xE9BE85, 0xA57B4C)
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color, _ corner: CGFloat = 0) {
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: corner), with: .color(color))
        }

        // Flat-bottomed clouds drifting past both sides.
        let clouds: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [(0.12 * u, h - 0.86 * u, 0.1 * u), (w - 0.1 * u, h - 1.12 * u, 0.12 * u), (w - 0.3 * u, h - 0.66 * u, 0.08 * u)]
        for c in clouds {
            var puff = Path(roundedRect: CGRect(x: c.x - 2 * c.r, y: c.y - 0.7 * c.r, width: 4 * c.r, height: 0.7 * c.r), cornerRadius: 0.35 * c.r)
            puff.addEllipse(in: CGRect(x: c.x - 1.3 * c.r, y: c.y - 1.3 * c.r, width: 1.3 * c.r, height: 1.3 * c.r))
            puff.addEllipse(in: CGRect(x: c.x - 0.5 * c.r, y: c.y - 1.7 * c.r, width: 1.7 * c.r, height: 1.7 * c.r))
            ctx.fill(puff, with: .color(cloud))
        }

        // Poles, then the counter: a wooden ledge on painted boards.
        let top: CGFloat = h - 0.36 * u
        for x in [0.012 * u, w - 0.034 * u] { box(x, 0, 0.022 * u, h, wood) }
        box(0, top, w, 0.36 * u, paint)
        let boards: Int = max(1, Int(w / (0.17 * u)))
        for i in 1..<max(2, boards) { box(CGFloat(i) * w / CGFloat(boards) - 0.002 * u, top, 0.004 * u, 0.36 * u, seam) }
        box(0, h - 0.05 * u, w, 0.05 * u, seam)

        // Leaves and loaves, fanned out of their boxes. Each stands on its base and leans by `turn`.
        func stand(_ shape: Path, _ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ color: Color) {
            ctx.fill(shape.applying(CGAffineTransform(translationX: x, y: y).rotated(by: turn)), with: .color(color))
        }
        var blade = Path()
        blade.move(to: .zero)
        blade.addQuadCurve(to: CGPoint(x: 0, y: -0.2 * u), control: CGPoint(x: -0.07 * u, y: -0.11 * u))
        blade.addQuadCurve(to: .zero, control: CGPoint(x: 0.07 * u, y: -0.11 * u))
        let greens: [(x: CGFloat, turn: CGFloat)] = [(0.05, -0.55), (0.21, 0.55), (0.09, -0.25), (0.17, 0.28), (0.13, 0)]
        for (i, g) in greens.enumerated() {
            stand(blade, w - (0.3 - g.x) * u, top - 0.11 * u, g.turn, i < 2 ? leafDeep : leaf)
        }
        let loaf = Path(roundedRect: CGRect(x: -0.027 * u, y: -0.25 * u, width: 0.054 * u, height: 0.25 * u), cornerRadius: 0.027 * u)
        var cuts = Path()
        for k in 0..<3 {
            let y: CGFloat = (-0.21 + 0.04 * CGFloat(k)) * u
            cuts.addLines([CGPoint(x: -0.014 * u, y: y + 0.008 * u), CGPoint(x: 0.014 * u, y: y - 0.008 * u)])
        }
        let bread: [(x: CGFloat, turn: CGFloat)] = [(0.12, -0.24), (0.21, 0.22), (0.16, -0.02)]
        for b in bread {
            stand(loaf, b.x * u, top - 0.02 * u, b.turn, crust)
            stand(cuts.strokedPath(StrokeStyle(lineWidth: 0.007 * u, lineCap: .round)), b.x * u, top - 0.02 * u, b.turn, grain)
        }

        // Slatted crate on the right, woven basket on the left.
        for row in 0..<3 { box(w - 0.31 * u, top - (0.135 - 0.046 * CGFloat(row)) * u, 0.26 * u, 0.038 * u, wood, 0.006 * u) }
        for x in [0.3 * u, 0.08 * u] { box(w - x, top - 0.135 * u, 0.02 * u, 0.135 * u, grain) }
        var basket = Path()
        basket.addLines([CGPoint(x: 0.055 * u, y: top - 0.11 * u), CGPoint(x: 0.275 * u, y: top - 0.11 * u), CGPoint(x: 0.25 * u, y: top), CGPoint(x: 0.08 * u, y: top)])
        basket.closeSubpath()
        ctx.fill(basket, with: .color(wood))
        var weave = Path()
        for k in 1...2 {
            let y: CGFloat = top - 0.037 * CGFloat(k) * u
            weave.addLines([CGPoint(x: 0.075 * u, y: y), CGPoint(x: 0.255 * u, y: y)])
        }
        ctx.stroke(weave, with: .color(grain), style: StrokeStyle(lineWidth: 0.008 * u, dash: [0.022 * u, 0.014 * u]))
        box(0.045 * u, top - 0.125 * u, 0.24 * u, 0.024 * u, grain, 0.012 * u)
        box(0, top, w, 0.03 * u, wood)
        box(0, top + 0.03 * u, w, 0.008 * u, grain)

        // The awning: low contrast, because the score sits over it.
        let cloth = CGRect(x: 0, y: 0, width: w, height: 0.16 * u)
        ctx.fill(AwningStripes(stripe: 0.1 * u, odd: false).path(in: cloth), with: .color(tone(0xB1E4E7, 0x00555E)))
        ctx.fill(AwningStripes(stripe: 0.1 * u, odd: true).path(in: cloth), with: .color(tone(0xF6FBFF, 0x00383F)))
        box(0, 0.05 * u, w, 0.004 * u, seam)
    }
}

/// A striped awning over an empty, perfectly level balance, on a sky blue tile.
private struct MarketStallIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x00AAC0), Color(rgb: 0x006278)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            var balance = Path(roundedRect: CGRect(x: 0.47 * s, y: 0.46 * s, width: 0.06 * s, height: 0.4 * s), cornerRadius: 0.02 * s)
            balance.addRoundedRect(in: CGRect(x: 0.35 * s, y: 0.82 * s, width: 0.3 * s, height: 0.06 * s), cornerSize: CGSize(width: 0.03 * s, height: 0.03 * s))
            balance.addRoundedRect(in: CGRect(x: 0.2 * s, y: 0.5 * s, width: 0.6 * s, height: 0.06 * s), cornerSize: CGSize(width: 0.03 * s, height: 0.03 * s))
            for x in [0.25 * s, 0.75 * s] {
                balance.addRect(CGRect(x: x - 0.012 * s, y: 0.54 * s, width: 0.024 * s, height: 0.12 * s))
                balance.move(to: CGPoint(x: x - 0.15 * s, y: 0.65 * s))
                balance.addQuadCurve(to: CGPoint(x: x + 0.15 * s, y: 0.65 * s), control: CGPoint(x: x, y: 0.85 * s))
                balance.closeSubpath()
            }
            ctx.fill(balance, with: .color(Color(rgb: 0xFFE2AE)))
            var roof = ctx
            roof.clip(to: tile)
            let cloth = CGRect(x: 0, y: 0, width: s, height: 0.36 * s)
            roof.fill(AwningStripes(stripe: 0.19 * s, odd: true).path(in: cloth), with: .color(.white))
            roof.fill(AwningStripes(stripe: 0.19 * s, odd: false).path(in: cloth), with: .color(Color(rgb: 0x64CDD5)))
        }
    }
}

struct ScaleSenseLogic {
    struct Scale: Equatable {
        /// Shape indices on each pan; a shape may repeat on one pan.
        var left: [Int]
        var right: [Int]
        /// 1 when the left pan is heavier, -1 when the right pan is, 0 when level.
        var tilt: Int
    }

    struct Puzzle {
        let weights: [Int]
        /// Theme.shapes index for each shape.
        let symbols: [Int]
        let scales: [Scale]
        let askHeaviest: Bool
        let answer: Int
    }

    /// Hidden weights and the search that proves an answer unique both use this range.
    static let weightRange = 1...9

    static func shapeCount(level: Int) -> Int { level < 3 ? 2 : level < 6 ? 3 : 4 }
    static func maxPerPan(level: Int) -> Int { level < 9 ? 1 : level < 14 ? 2 : 3 }

    static func puzzle<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Puzzle {
        let k = shapeCount(level: level), perPan = maxPerPan(level: level)
        let candidates = pans(shapes: k, maxPerPan: perPan)
        let symbols = Array(Array(0..<8).shuffled(using: &rng).prefix(k))
        while true {
            let w = (0..<k).map { _ in Int.random(in: 1...8, using: &rng) }
            let askHeaviest = level < 5 || Bool.random(using: &rng)
            var scales: [Scale] = []
            if perPan > 1 {
                // Guarantees at least one multi-shape pan, a balanced one when possible ("2 circles = 1 square").
                let multi = candidates.filter { $0.0.count + $0.1.count >= 3 }
                let balanced = multi.filter { sum($0.0, w) == sum($0.1, w) }
                if let p = (Bool.random(using: &rng) ? balanced : multi).randomElement(using: &rng) ?? multi.randomElement(using: &rng) {
                    scales.append(scale(p, w))
                }
            }
            while scales.count < k - 1 {
                let s = scale(candidates.randomElement(using: &rng)!, w)
                let sides = Set([Set(s.left), Set(s.right)])
                if !scales.contains(where: { Set([Set($0.left), Set($0.right)]) == sides }) { scales.append(s) }
            }
            scales.shuffle(using: &rng)
            // Cheap rejections before the exhaustive search.
            let target = askHeaviest ? w.max()! : w.min()!
            let onScales = Set(scales.flatMap { $0.left + $0.right })
            guard w.filter({ $0 == target }).count == 1, onScales.count == k,
                  let answer = determined(scales, shapes: k, heaviest: askHeaviest) else { continue }
            return Puzzle(weights: w, symbols: symbols, scales: scales, askHeaviest: askHeaviest, answer: answer)
        }
    }

    /// The shape that is strictly heaviest (or lightest) under every weighting in `weightRange`
    /// that agrees with all scales; nil if the scales leave it open.
    static func determined(_ scales: [Scale], shapes k: Int, heaviest: Bool) -> Int? {
        var found: Int?
        var w = [Int](repeating: weightRange.lowerBound, count: k)
        while true {
            if scales.allSatisfy({ tilt($0.left, $0.right, w) == $0.tilt }) {
                let target = heaviest ? w.max()! : w.min()!
                guard w.filter({ $0 == target }).count == 1 else { return nil }
                let i = w.firstIndex(of: target)!
                if let f = found, f != i { return nil }
                found = i
            }
            var j = 0
            while j < k && w[j] == weightRange.upperBound { w[j] = weightRange.lowerBound; j += 1 }
            if j == k { return found }
            w[j] += 1
        }
    }

    static func sum(_ pan: [Int], _ w: [Int]) -> Int { pan.reduce(0) { $0 + w[$1] } }

    static func tilt(_ l: [Int], _ r: [Int], _ w: [Int]) -> Int {
        let d = sum(l, w) - sum(r, w)
        return d > 0 ? 1 : d < 0 ? -1 : 0
    }

    private static func scale(_ p: ([Int], [Int]), _ w: [Int]) -> Scale {
        Scale(left: p.0, right: p.1, tilt: tilt(p.0, p.1, w))
    }

    /// Every pair of pans with no shape on both sides.
    private static func pans(shapes k: Int, maxPerPan m: Int) -> [([Int], [Int])] {
        var sets: [[Int]] = []
        func grow(_ s: [Int]) {
            if !s.isEmpty { sets.append(s) }
            guard s.count < m else { return }
            for i in (s.last ?? 0)..<k { grow(s + [i]) }
        }
        grow([])
        return sets.flatMap { l in sets.filter { Set($0).isDisjoint(with: l) }.map { (l, $0) } }
    }
}

struct ScaleSenseView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var puzzle: ScaleSenseLogic.Puzzle?
    @State private var reveal: Int?
    @State private var puzzleID = 0

    private var accent: Color { GameInfo.scaleSense.tint }

    var body: some View {
        GeometryReader { geo in
            if let puzzle {
                VStack(spacing: 12) {
                    let n = CGFloat(puzzle.scales.count)
                    let scaleH = min(150, (geo.size.height - 150 - n * 42) / n)
                    VStack(spacing: 10) {
                        ForEach(puzzle.scales.indices, id: \.self) { i in
                            ScaleDrawing(scale: puzzle.scales[i], symbols: puzzle.symbols, beam: GameInfo.scaleSense.ink)
                                .frame(height: scaleH)
                                .frame(maxWidth: .infinity)
                                .padding(16)
                                .background {
                                    // A strip of awning runs along the top edge, clear of the drawing below it.
                                    Theme.shape.fill(Theme.card)
                                        .overlay(alignment: .top) {
                                            AwningStripes(stripe: 13, odd: false).fill(accent.opacity(0.4)).frame(height: 9)
                                        }
                                        .clipShape(Theme.shape)
                                        .overlay(Theme.shape.strokeBorder(accent.opacity(0.35), lineWidth: 1.5))
                                        .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
                                }
                        }
                    }
                    .id(puzzleID)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    Spacer(minLength: 0)
                    Text(question(puzzle.askHeaviest))
                        .font(Theme.title(22))
                        .padding(.horizontal, 16).padding(.vertical, 4)
                        .background(Theme.card, in: Capsule())
                        .overlay(Capsule().strokeBorder(accent.opacity(0.4), lineWidth: 1))
                    HStack(spacing: 10) {
                        ForEach(puzzle.symbols.indices, id: \.self) { i in
                            Button { answer(i) } label: {
                                Image(systemName: Theme.shapes[puzzle.symbols[i]])
                                    .font(.system(size: 34))
                                    .foregroundStyle(Theme.gradient(Theme.palette[i]))
                                    .shadow(color: Theme.palette[i].deep.opacity(0.35), radius: 2, y: 1.5)
                                    .frame(maxWidth: .infinity, minHeight: 72)
                            }
                            .buttonStyle(ScaleSenseTile(glow: reveal == i))
                            .opacity(reveal == nil || reveal == i ? 1 : 0.35)
                            .scaleEffect(reveal == i ? 1.05 : 1)
                            .animation(Theme.motion(.snappy(duration: 0.15)), value: reveal)
                            .accessibilityLabel("Shape \(i + 1)")
                            .accessibilityIdentifier("option.\(i)")
                        }
                    }
                    .modifier(ScaleSenseShake(trigger: session.wrongCount))
                }
            }
        }
        .padding(16)
        .task { if puzzle == nil { deal() } }
    }

    /// The question with its key word (marked in bold in every translation) in the game's colour.
    private func question(_ heaviest: Bool) -> AttributedString {
        var s = heaviest ? AttributedString(localized: "Which is **heaviest**?") : AttributedString(localized: "Which is **lightest**?")
        let marked = s.runs.filter { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true }.map { $0.range }
        for range in marked { s[range].swiftUI.foregroundColor = GameInfo.scaleSense.ink }
        return s
    }

    private func deal() {
        let p = ScaleSenseLogic.puzzle(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            puzzle = p
            reveal = nil
            puzzleID += 1
        }
    }

    private func answer(_ i: Int) {
        guard reveal == nil, let puzzle else { return }
        if i == puzzle.answer {
            session.correct(points: 25 * session.level)
            deal()
        } else {
            session.wrong()
            reveal = puzzle.answer
            Task { if await session.sleep(0.6) { deal() } }
        }
    }
}

private struct ScaleDrawing: View {
    let scale: ScaleSenseLogic.Scale
    let symbols: [Int]
    let beam: Color

    var body: some View {
        // Static drawing (redrawn only for a new puzzle), so its shadows cost nothing per frame.
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let half = w * 0.33
            let angle = 9 * Double.pi / 180, rise = half * sin(angle)
            let pivot = CGPoint(x: w / 2, y: rise + 6)
            let a = Double(scale.tilt) * angle
            let leftEnd = CGPoint(x: pivot.x - half * cos(a), y: pivot.y + half * sin(a))
            let rightEnd = CGPoint(x: pivot.x + half * cos(a), y: pivot.y - half * sin(a))
            let steel = Color(.systemGray), wood = Color(rgb: 0x9C7650)
            func across(_ c: Color, _ r: CGRect) -> GraphicsContext.Shading {
                .linearGradient(Gradient(colors: [c.lit, c.deep]), startPoint: CGPoint(x: r.minX, y: r.minY), endPoint: CGPoint(x: r.maxX, y: r.minY))
            }
            func down(_ c: Color, _ r: CGRect) -> GraphicsContext.Shading {
                .linearGradient(Gradient(colors: [c.lit, c.deep]), startPoint: CGPoint(x: r.midX, y: r.minY), endPoint: CGPoint(x: r.midX, y: r.maxY))
            }
            var shadowed = ctx
            shadowed.addFilter(.shadow(color: .black.opacity(0.22), radius: 2.5, x: 0, y: 2))

            // Where a level beam would lie: any dip opens a wedge against this line.
            var level = Path()
            level.addLines([CGPoint(x: pivot.x - half, y: pivot.y), CGPoint(x: pivot.x + half, y: pivot.y)])
            ctx.stroke(level, with: .color(.secondary.opacity(0.6)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

            // Stand: a rounded wooden column on a weighted foot.
            let column = CGRect(x: pivot.x - 4, y: pivot.y, width: 8, height: h - 6 - pivot.y)
            shadowed.fill(Path(roundedRect: column, cornerRadius: 3), with: across(wood, column))
            let foot = CGRect(x: pivot.x - 30, y: h - 9, width: 60, height: 9)
            shadowed.fill(Path(roundedRect: foot, cornerSize: CGSize(width: 5, height: 5), style: .continuous), with: down(wood, foot))

            // Beam: a solid bar drawn level, then turned to the tilt about the pivot.
            shadowed.drawLayer { l in
                l.translateBy(x: pivot.x, y: pivot.y)
                l.rotate(by: .radians(-a))
                let bar = CGRect(x: -half - 3, y: -3.5, width: 2 * half + 6, height: 7)
                l.fill(Path(roundedRect: bar, cornerRadius: 3.5), with: down(beam, bar))
                l.fill(Path(roundedRect: CGRect(x: -half, y: -2.5, width: 2 * half, height: 1.5), cornerRadius: 0.75),
                       with: .color(.white.opacity(0.35)))
            }
            let cap = CGRect(x: pivot.x - 6, y: pivot.y - 6, width: 12, height: 12)
            shadowed.fill(Path(ellipseIn: cap), with: down(steel, cap))
            ctx.fill(Path(ellipseIn: CGRect(x: pivot.x - 2.5, y: pivot.y - 3.5, width: 4, height: 4)), with: .color(.white.opacity(0.6)))

            let hang = h - 16 - 2 * rise, panW = w * 0.3
            let item = min(panW / 3.2, hang * 0.45)
            for (end, pan) in [(leftEnd, scale.left), (rightEnd, scale.right)] {
                let panY = end.y + hang
                var strings = Path()
                strings.move(to: CGPoint(x: end.x - panW / 2 + 3, y: panY))
                strings.addLine(to: end)
                strings.addLine(to: CGPoint(x: end.x + panW / 2 - 3, y: panY))
                ctx.stroke(strings, with: .color(.secondary), lineWidth: 1)
                ctx.stroke(Path(ellipseIn: CGRect(x: end.x - 3, y: end.y - 3, width: 6, height: 6)), with: .color(.secondary), lineWidth: 1.5)

                // Pan: a bowl with a lighter rim face, so it reads as a dish with depth.
                var bowl = Path()
                bowl.move(to: CGPoint(x: end.x - panW / 2, y: panY))
                bowl.addQuadCurve(to: CGPoint(x: end.x + panW / 2, y: panY), control: CGPoint(x: end.x, y: panY + 14))
                bowl.closeSubpath()
                let bowlBox = CGRect(x: end.x - panW / 2, y: panY - 2.5, width: panW, height: 9.5)
                shadowed.fill(bowl, with: down(steel, bowlBox))
                let rim = CGRect(x: end.x - panW / 2, y: panY - 2.5, width: panW, height: 5)
                ctx.fill(Path(ellipseIn: rim), with: .color(steel.lit.mix(with: .white, by: 0.25)))
                ctx.stroke(Path(ellipseIn: rim), with: .color(steel.deep), lineWidth: 1)

                for (j, s) in pan.enumerated() {
                    let x = end.x + (CGFloat(j) - CGFloat(pan.count - 1) / 2) * item * 1.05
                    let glyph = ctx.resolve(Text(Image(systemName: Theme.shapes[symbols[s]]))
                        .font(.system(size: item * 0.85))
                        .foregroundStyle(Theme.gradient(Theme.palette[s])))
                    shadowed.draw(glyph, at: CGPoint(x: x, y: panY - 2), anchor: .bottom)
                }
            }
        }
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        func names(_ pan: [Int]) -> String { pan.map { String(localized: "Shape \($0 + 1)") }.formatted(.list(type: .and)) }
        let l = names(scale.left), r = names(scale.right)
        if scale.tilt == 0 { return String(localized: "\(l) weighs the same as \(r)") }
        return scale.tilt > 0 ? String(localized: "\(l) is heavier than \(r)") : String(localized: "\(r) is heavier than \(l)")
    }
}

/// Option tile: card face on a darker lip; sinks into the lip while pressed, glows green on reveal.
private struct ScaleSenseTile: ButtonStyle {
    let glow: Bool
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .background {
                Theme.shape.fill(Theme.card)
                    .overlay(Theme.shape.strokeBorder(glow ? Theme.good : GameInfo.scaleSense.tint.opacity(0.35), lineWidth: glow ? 4 : 1.5))
                    .shadow(color: glow ? Theme.good.opacity(0.5) : .clear, radius: 8, y: 2)
            }
            .offset(y: down ? 3 : 0)
            .background(Color(rgb: 0x9C7650), in: Theme.shape.offset(y: 4))
            .contentShape(Theme.shape)
            .animation(.snappy(duration: 0.1), value: down)
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct ScaleSenseShake: ViewModifier {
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
