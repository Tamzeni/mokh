import SwiftUI

// Sum Drop - math. Blocks of ice carrying sums fall down a cave shaft; type an answer to pop its block before it lands.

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
        // ~18 blocks, typing included: 9 at ~2.5 s (L1-3) + 9 two-digit ones at ~4 s (L4-6) = 58 s, 3 per level:
        // 10 x 3 x (1+...+6) = 630, minus a miss
        refScore: 600,
        makeView: { AnyView(SumDropView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0xB5123E), ink: .dual(0x8A0F31, 0xFFADBB),
                     backdrop: { IceCaveBackdrop() }, icon: { IceCaveIcon() })
    )
}

// MARK: - World: an ice cave

/// Angular ice, shared by the falling pieces and the icon: a slab with cut corners and one bevelled facet per edge.
private enum CutIce {
    /// Clockwise from the top edge. `a` cuts the top left and bottom right corners, `b` the other two.
    static func outline(_ r: CGRect, _ a: CGFloat, _ b: CGFloat) -> [CGPoint] {
        [CGPoint(x: r.minX + 1.5 * a, y: r.minY), CGPoint(x: r.maxX - 1.5 * b, y: r.minY),
         CGPoint(x: r.maxX, y: r.minY + b), CGPoint(x: r.maxX, y: r.maxY - a),
         CGPoint(x: r.maxX - 1.5 * a, y: r.maxY), CGPoint(x: r.minX + 1.5 * b, y: r.maxY),
         CGPoint(x: r.minX, y: r.maxY - b), CGPoint(x: r.minX, y: r.minY + a)]
    }

    static func polygon(_ points: [CGPoint]) -> Path {
        var p = Path()
        p.addLines(points)
        p.closeSubpath()
        return p
    }

    /// White (above 0) or `dark` (below 0) laid over each facet, in the order of `outline`. Light comes from the top left.
    private static let light: [Double] = [0.42, 0.18, -0.14, -0.3, -0.36, -0.22, 0.12, 0.6]

    static func draw(_ ctx: GraphicsContext, _ rect: CGRect, a: CGFloat, b: CGFloat, bevel: CGFloat,
                     top: Color, bottom: Color, dark: Color = .black) {
        let outer = outline(rect, a, b), inner = outline(rect.insetBy(dx: bevel, dy: bevel), a * 0.8, b * 0.8)
        ctx.fill(polygon(outer), with: .linearGradient(Gradient(colors: [top, bottom]), startPoint: CGPoint(x: rect.minX, y: rect.minY),
                                                       endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        for i in 0..<8 {
            let j: Int = (i + 1) % 8
            let shade: Color = light[i] > 0 ? Color.white.opacity(light[i]) : dark.opacity(-light[i])
            ctx.fill(polygon([outer[i], outer[j], inner[j], inner[i]]), with: .color(shade))
        }
    }
}

/// Faceted rock walls at both sides, icicles hanging from the ceiling in the top corners only,
/// and a broken rock floor with upright crystals in the bottom corners. Frost and slate, with a little garnet.
/// Icicles grow out of the ceiling slab and stay paler than any falling piece. Sized by the short side, pinned to the edges.
private struct IceCaveBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF4F8FA, 0x0D141A), tone(0xD9E5EC, 0x1A2831)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        /// `x` counts from the left edge, or from the right one when `flip` is on; `y` is in points.
        func shape(_ points: [(x: CGFloat, y: CGFloat)], _ flip: Bool, _ color: Color) {
            ctx.fill(CutIce.polygon(points.map { CGPoint(x: flip ? w - $0.x * u : $0.x * u, y: $0.y) }), with: .color(color))
        }
        let pale = tone(0xE9F1F5, 0x1C2A34), mid = tone(0xD3E0E8, 0x23343F), shade = tone(0xC2D2DC, 0x2B3F4C)

        // Side walls: two facets per step, so the rock looks chipped.
        let steps: [[CGFloat]] = [[0.07, 0.12, 0.05, 0.13, 0.08, 0.17], [0.11, 0.05, 0.13, 0.07, 0.14, 0.1]]
        for (side, wall) in steps.enumerated() {
            for i in 0..<5 {
                let y0: CGFloat = h * CGFloat(i) / 5, y1: CGFloat = h * CGFloat(i + 1) / 5
                shape([(0, y0), (wall[i], y0), (wall[i + 1], y1)], side == 1, i % 2 == 0 ? mid : pale)
                shape([(0, y0), (wall[i + 1], y1), (0, y1)], side == 1, i % 2 == 0 ? pale : shade)
            }
        }

        // Icicles, lit on one half. The slab they hang from is thickest in the corners and gone before the middle.
        let ice = tone(0xE4F0F6, 0x33505F), iceShade = tone(0xBFD3DF, 0x243A47)
        let icicles: [[(x: CGFloat, half: CGFloat, drop: CGFloat)]] = [
            [(0.035, 0.03, 0.2), (0.095, 0.024, 0.13), (0.145, 0.02, 0.16), (0.19, 0.017, 0.09), (0.23, 0.014, 0.065)],
            [(0.03, 0.026, 0.15), (0.085, 0.027, 0.21), (0.14, 0.02, 0.11), (0.185, 0.018, 0.13), (0.225, 0.014, 0.07)]]
        for (side, row) in icicles.enumerated() {
            for i in row {
                shape([(i.x - i.half, 0), (i.x + i.half, 0), (i.x + 0.004, i.drop * u)], side == 1, iceShade)
                shape([(i.x - i.half, 0), (i.x + 0.2 * i.half, 0), (i.x + 0.004, i.drop * u)], side == 1, ice)
            }
            shape([(0, 0), (0.4, 0), (0.27, 0.025 * u), (0.13, 0.04 * u), (0, 0.075 * u)], side == 1, shade)
        }

        /// An upright crystal in four flat faces; `place` maps its unit box (foot at 0, tip at -1) to the screen.
        func crystal(_ x: CGFloat, _ width: CGFloat, _ height: CGFloat, _ tilt: CGFloat, _ colors: [Color]) {
            let place = CGAffineTransform(translationX: x, y: h - 0.03 * u).rotated(by: tilt).scaledBy(x: width * u, y: height * u)
            let ridge = CGPoint(x: 0.1, y: -0.7), tip = CGPoint(x: -0.1, y: -1), left = CGPoint(x: -0.5, y: -0.8), right = CGPoint(x: 0.5, y: -0.78)
            let faces: [[CGPoint]] = [[CGPoint(x: -0.5, y: 0), left, ridge, CGPoint(x: 0.1, y: 0)], [CGPoint(x: 0.1, y: 0), ridge, right, CGPoint(x: 0.5, y: 0)],
                                      [left, tip, ridge], [tip, right, ridge]]
            for (i, face) in faces.enumerated() {
                ctx.fill(CutIce.polygon(face).applying(place), with: .color(colors[i]))
            }
        }
        let frost: [Color] = [tone(0xDCEAF1, 0x3D5B6B), tone(0xAFC7D5, 0x2A4351), tone(0xF7FBFD, 0x5C7E90), tone(0xC7DAE4, 0x36525F)]
        let garnet: [Color] = [tone(0xD9909F, 0x7A2A40), tone(0xBC6C80, 0x561B2D), tone(0xECBAC4, 0x9C4259), tone(0xCB8092, 0x692337)]

        // Floor: a far ridge, crystals standing behind the near rocks, then the near rocks themselves.
        let far = tone(0xC3D3DD, 0x263945), near = tone(0xA5BAC7, 0x31485A), nearLit = tone(0xB7C9D4, 0x365061)
        ctx.fill(CutIce.polygon([CGPoint(x: 0, y: h), CGPoint(x: 0, y: h - 0.27 * u), CGPoint(x: 0.16 * w, y: h - 0.2 * u), CGPoint(x: 0.3 * w, y: h - 0.11 * u),
                                 CGPoint(x: 0.52 * w, y: h - 0.08 * u), CGPoint(x: 0.7 * w, y: h - 0.13 * u), CGPoint(x: 0.86 * w, y: h - 0.17 * u),
                                 CGPoint(x: w, y: h - 0.29 * u), CGPoint(x: w, y: h)]), with: .color(far))
        crystal(0.06 * u, 0.09, 0.4, -0.12, frost)
        crystal(0.23 * u, 0.06, 0.24, 0.24, frost)
        crystal(0.15 * u, 0.075, 0.32, 0.08, garnet)
        crystal(w - 0.05 * u, 0.08, 0.31, 0.1, garnet)
        crystal(w - 0.25 * u, 0.055, 0.19, -0.26, garnet)
        crystal(w - 0.15 * u, 0.09, 0.37, -0.07, frost)
        for flip in [false, true] {
            shape([(0, h), (0, h - 0.12 * u), (0.12, h - 0.09 * u), (0.2, h)], flip, nearLit)
            shape([(0.12, h - 0.09 * u), (0.26, h - 0.075 * u), (0.42, h), (0.2, h)], flip, near)
        }
        ctx.fill(Path(CGRect(x: 0, y: h - 0.025 * u, width: w, height: 0.025 * u)), with: .color(near))
    }
}

/// A block of pale ice tumbling towards a jagged floor, on a crimson tile.
private struct IceCaveIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xCF2650), Color(rgb: 0x850A2B)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            var inside = ctx
            inside.clip(to: tile)
            func fill(_ points: [(x: CGFloat, y: CGFloat)], _ color: UInt32) {
                inside.fill(CutIce.polygon(points.map { CGPoint(x: $0.x * s, y: $0.y * s) }), with: .color(Color(rgb: color)))
            }
            // The floor: broken shards, each with a lit and a shaded side.
            fill([(0, 1), (0, 0.72), (0.15, 0.86), (0.34, 0.78), (0.5, 0.89), (0.68, 0.8), (0.84, 0.87), (1, 0.7), (1, 1)], 0x9DB9C9)
            fill([(0, 1), (0, 0.72), (0.15, 0.86), (0.12, 1)], 0xD5E5EE)
            fill([(0.15, 0.86), (0.34, 0.78), (0.4, 1), (0.12, 1)], 0xC2D7E3)
            fill([(0.5, 0.89), (0.68, 0.8), (0.72, 1), (0.4, 1)], 0xD5E5EE)
            // The block and the streaks of its fall, all tilted the same way.
            inside.translateBy(x: 0.51 * s, y: 0.47 * s)
            inside.rotate(by: .degrees(-14))
            let streaks: [(x: CGFloat, top: CGFloat)] = [(-0.17, -0.4), (0, -0.5), (0.17, -0.42)]
            for streak in streaks {
                let points: [CGPoint] = [CGPoint(x: (streak.x - 0.03) * s, y: -0.2 * s), CGPoint(x: streak.x * s, y: streak.top * s),
                                         CGPoint(x: (streak.x + 0.03) * s, y: -0.2 * s)]
                inside.fill(CutIce.polygon(points), with: .color(Color(rgb: 0xEE8FA5)))
            }
            let block = CGRect(x: -0.29 * s, y: -0.21 * s, width: 0.58 * s, height: 0.42 * s)
            CutIce.draw(inside, block, a: 0.13 * s, b: 0.07 * s, bevel: 0.07 * s,
                        top: Color(rgb: 0xF4FAFD), bottom: Color(rgb: 0xA9CADB), dark: Color(rgb: 0x17405A))
            // A split running in from the edge.
            fill([(0.03, -0.21), (-0.03, -0.08), (0.05, -0.02), (0, 0.1), (0.075, -0.035), (0.005, -0.085), (0.075, -0.21)], 0x6F9DB5)
        }
    }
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
    /// Cold slate for the frames and the two keys that are not digits.
    private static let rock = Color(rgb: 0x587080)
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
                        .overlay(Theme.shape.strokeBorder(entry.isEmpty ? Self.rock.opacity(0.35) : GameInfo.sumDrop.ink.opacity(0.7),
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
                    IceBlock(text: b.problem.text, flipped: b.id % 2 == 0)
                        .frame(width: laneWidth - 10, height: Self.blockHeight)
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
                    if i > 0 { Rectangle().fill(Self.rock.opacity(0.16)).frame(width: 1) }
                    Color.clear
                }
            }
        }
        .background { ShaftWall() }
        .clipShape(Theme.shape)
        .overlay(Theme.shape.strokeBorder(Self.rock.opacity(0.35), lineWidth: 1))
        .background { Theme.shape.fill(Theme.card).shadow(color: .black.opacity(0.07), radius: 10, y: 4) }
    }

    /// One falling piece: crimson ice with its sum upright on the front. Its inputs never change while it falls,
    /// so SwiftUI draws it once and only moves it.
    private struct IceBlock: View {
        let text: String
        let flipped: Bool

        var body: some View {
            Text(verbatim: text)
                .font(Theme.number(24))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    Canvas { ctx, size in
                        let face = CGRect(x: 4, y: 4, width: size.width - 8, height: size.height - 12)
                        let a: CGFloat = flipped ? 5 : 11, b: CGFloat = flipped ? 11 : 5
                        let tint = GameInfo.sumDrop.tint
                        // A flat soft shadow and a dark underside: no blur, at most five pieces at once.
                        ctx.fill(CutIce.polygon(CutIce.outline(face.offsetBy(dx: 0, dy: 6), a, b)), with: .color(.black.opacity(0.13)))
                        ctx.fill(CutIce.polygon(CutIce.outline(face.offsetBy(dx: 0, dy: 3), a, b)), with: .color(tint.mix(with: .black, by: 0.45)))
                        CutIce.draw(ctx, face, a: a, b: b, bevel: 4, top: tint.mix(with: .white, by: 0.08), bottom: tint.deep)
                    }
                    .padding(EdgeInsets(top: -4, leading: -4, bottom: -8, trailing: -4))
                }
        }
    }

    /// The still part of the shaft: a pale ice wall, chipped rock at its sides and the floor the pieces land on.
    /// It has no inputs, so it is not drawn again while pieces fall.
    private struct ShaftWall: View {
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            Canvas { ctx, size in
                let w = size.width, h = size.height, floor = size.height - 6
                func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }
                func fill(_ points: [CGPoint], _ color: Color) { ctx.fill(CutIce.polygon(points), with: .color(color)) }
                ctx.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [tone(0xFBFDFE, 0x121A21), tone(0xE6EFF4, 0x1D2B35)]),
                                               startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                // Low rocks behind the pieces, highest at the sides.
                fill([CGPoint(x: 0, y: h), CGPoint(x: 0, y: h - 58), CGPoint(x: 26, y: h - 40), CGPoint(x: 0.2 * w, y: h - 22), CGPoint(x: 0.4 * w, y: h)], tone(0xD3E0E8, 0x263843))
                fill([CGPoint(x: 0, y: h), CGPoint(x: 0, y: h - 58), CGPoint(x: 26, y: h - 40), CGPoint(x: 40, y: h)], tone(0xDEE9EF, 0x2C404D))
                fill([CGPoint(x: w, y: h), CGPoint(x: w, y: h - 46), CGPoint(x: w - 34, y: h - 34), CGPoint(x: 0.78 * w, y: h - 16), CGPoint(x: 0.6 * w, y: h)], tone(0xD3E0E8, 0x263843))
                fill([CGPoint(x: w, y: h), CGPoint(x: w, y: h - 46), CGPoint(x: w - 34, y: h - 34), CGPoint(x: w - 22, y: h)], tone(0xC8D8E1, 0x20303A))
                // The landing line: dark frozen floor under a red edge.
                ctx.fill(Path(CGRect(x: 0, y: floor, width: w, height: 6)), with: .color(tone(0x587080, 0x8FA8B7)))
                ctx.fill(Path(CGRect(x: 0, y: floor, width: w, height: 3)), with: .color(Theme.bad))
            }
        }
    }

    @ViewBuilder
    private func key(_ k: String) -> some View {
        switch k {
        case "-":
            if showMinus {
                Button { press(k) } label: { Text("−") }
                    .buttonStyle(ChoiceButtonStyle(tint: Self.rock))
                    .accessibilityIdentifier("key.minus")
                    .accessibilityLabel("Minus")
            } else {
                Color.clear.frame(height: 64)
            }
        case "del":
            Button { press(k) } label: { Image(systemName: "delete.left.fill") }
                .buttonStyle(ChoiceButtonStyle(tint: Self.rock))
                .accessibilityIdentifier("key.delete")
                .accessibilityLabel("Delete")
        default:
            Button { press(k) } label: { Text(k) }
                .buttonStyle(ChoiceButtonStyle(tint: GameInfo.sumDrop.tint))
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
