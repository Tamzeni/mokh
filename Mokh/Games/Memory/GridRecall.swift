import SwiftUI

// Grid Recall - memory. Paradigm: visual pattern span (recall of briefly shown grid locations).

extension GameInfo {
    static let gridRecall = GameInfo(
        id: "gridRecall",
        name: String(localized: "Afterglow"),
        area: .memory,
        tagline: String(localized: "Tiles light up. Tap back every one."),
        symbol: "square.grid.3x3.topleft.filled",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.topleft.filled", title: String(localized: "Watch the grid"),
                      text: String(localized: "Tiles flash on for a moment, then go dark.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Tap them back"),
                      text: String(localized: "Tap every lit tile in any order, or paint across them in one stroke. One wrong tile ends the try.")),
            HowToStep(symbol: "arrow.up.right", title: String(localized: "It grows"),
                      text: String(localized: "Climb for bigger grids, more tiles and a shorter look.")),
        ],
        // ~15 trials of ~4 s, 3 per level L1-L5 at 5*L*k: 3*(15+30+60+80+125) = 930, minus a miss
        refScore: 900,
        makeView: { AnyView(GridRecallView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x7C42C8), ink: .dual(0x5E2CA5, 0xCFB2FF),
                     backdrop: { GlassWorkshopBackdrop() }, icon: { GlassWorkshopIcon() })
    )
}

// MARK: - World: a stained glass workshop

/// Leaded panes climb out of both bottom corners, with offcuts and a glass cutter between them.
/// The panes are muted and never square, so they cannot pass for a lit tile.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct GlassWorkshopBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF7F2FC, 0x15111E), tone(0xEAE0F5, 0x201930)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let lead = tone(0x9C90B3, 0x5D5275)
        let glass: [Color] = [tone(0xD3BDEB, 0x3F2E5C), tone(0xBFCDE8, 0x293757), tone(0xE8C6D8, 0x502F47),
                              tone(0xE9DBBB, 0x4B3F2B), tone(0xBEDAD5, 0x25433F)]

        // Two faint shafts of coloured daylight across the wall.
        let shafts: [(x: CGFloat, width: CGFloat, color: Color)] = [(0.95, 0.2, glass[0]), (0.62, 0.1, glass[2])]
        for shaft in shafts {
            var ray = Path()
            ray.addLines([CGPoint(x: shaft.x * w, y: 0), CGPoint(x: shaft.x * w + shaft.width * u, y: 0),
                          CGPoint(x: (shaft.x - 0.5) * w + shaft.width * u, y: h), CGPoint(x: (shaft.x - 0.5) * w - shaft.width * u, y: h)])
            ray.closeSubpath()
            ctx.fill(ray, with: .color(shaft.color.opacity(0.16)))
        }

        // One leaded corner, in units of the short side: x from the edge, y up from the floor.
        let panes: [[CGPoint]] = [
            [CGPoint(x: 0, y: 1), CGPoint(x: 0.2, y: 0.8), CGPoint(x: 0, y: 0.64)],
            [CGPoint(x: 0, y: 0.64), CGPoint(x: 0.2, y: 0.8), CGPoint(x: 0.2, y: 0.42), CGPoint(x: 0, y: 0.38)],
            [CGPoint(x: 0, y: 0.38), CGPoint(x: 0.3, y: 0.44), CGPoint(x: 0.3, y: 0.3), CGPoint(x: 0.09, y: 0.19)],
            [CGPoint(x: 0, y: 0.38), CGPoint(x: 0.09, y: 0.19), CGPoint(x: 0, y: 0.11)],
            [CGPoint(x: 0.09, y: 0.19), CGPoint(x: 0.3, y: 0.3), CGPoint(x: 0.4, y: 0.16), CGPoint(x: 0.19, y: 0.08)],
            [CGPoint(x: 0, y: 0.11), CGPoint(x: 0.09, y: 0.19), CGPoint(x: 0.19, y: 0.08), CGPoint(x: 0.14, y: 0), CGPoint(x: 0, y: 0)],
            [CGPoint(x: 0.14, y: 0), CGPoint(x: 0.19, y: 0.08), CGPoint(x: 0.4, y: 0.16), CGPoint(x: 0.45, y: 0)],
        ]
        var rim = Path()
        rim.move(to: CGPoint(x: 0, y: 0.9))
        rim.addCurve(to: CGPoint(x: 0.13, y: 0.3), control1: CGPoint(x: 0.07, y: 0.72), control2: CGPoint(x: 0.03, y: 0.44))
        rim.addCurve(to: CGPoint(x: 0.38, y: 0), control1: CGPoint(x: 0.2, y: 0.18), control2: CGPoint(x: 0.36, y: 0.16))
        var corner = rim
        corner.addLine(to: .zero)
        corner.closeSubpath()
        let corners: [(place: CGAffineTransform, shift: Int)] = [
            (CGAffineTransform(a: u, b: 0, c: 0, d: -u, tx: 0, ty: h), 0),
            (CGAffineTransform(a: -0.86 * u, b: 0, c: 0, d: -0.8 * u, tx: w, ty: h), 2),
        ]
        for side in corners {
            var inside = ctx
            inside.clip(to: corner.applying(side.place))
            for (i, points) in panes.enumerated() {
                var pane = Path()
                pane.addLines(points)
                pane.closeSubpath()
                inside.fill(pane.applying(side.place), with: .color(glass[(i + side.shift) % glass.count]))
                inside.stroke(pane.applying(side.place), with: .color(lead), lineWidth: 0.009 * u)
            }
            ctx.stroke(rim.applying(side.place), with: .color(lead), lineWidth: 0.014 * u)
        }

        // Between them: two offcuts waiting for their lead, and the cutter that made them.
        let floor = CGAffineTransform(a: u, b: 0, c: 0, d: -u, tx: w / 2 + 0.03 * u, ty: h)
        let offcuts: [(points: [CGPoint], color: Color)] = [
            ([CGPoint(x: -0.12, y: 0.015), CGPoint(x: -0.095, y: 0.075), CGPoint(x: -0.03, y: 0.05), CGPoint(x: -0.045, y: 0.012)], glass[4]),
            ([CGPoint(x: 0.06, y: 0.012), CGPoint(x: 0.075, y: 0.055), CGPoint(x: 0.125, y: 0.02)], glass[2]),
        ]
        for offcut in offcuts {
            var piece = Path()
            piece.addLines(offcut.points)
            piece.closeSubpath()
            ctx.fill(piece.applying(floor), with: .color(offcut.color))
        }
        let cutter = CGAffineTransform(translationX: w / 2 + 0.035 * u, y: h - 0.02 * u).rotated(by: 0.5)
        ctx.fill(Path(roundedRect: CGRect(x: -0.012 * u, y: -0.15 * u, width: 0.024 * u, height: 0.1 * u), cornerRadius: 0.012 * u)
            .applying(cutter), with: .color(tone(0xB79AD9, 0x6A4C96)))
        ctx.fill(Path(CGRect(x: -0.006 * u, y: -0.052 * u, width: 0.012 * u, height: 0.045 * u)).applying(cutter), with: .color(lead))
        ctx.fill(Path(ellipseIn: CGRect(x: -0.009 * u, y: -0.014 * u, width: 0.018 * u, height: 0.018 * u)).applying(cutter), with: .color(lead))
    }
}

/// One glowing shard held by dark lead between five coloured ones.
private struct GlassWorkshopIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let scale = CGAffineTransform(scaleX: s, y: s)
            let lead = Color(rgb: 0x24163F)
            var inside = ctx
            inside.clip(to: Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous))
            let shard: [CGPoint] = [CGPoint(x: 0.57, y: 0.15), CGPoint(x: 0.82, y: 0.37), CGPoint(x: 0.62, y: 0.86),
                                    CGPoint(x: 0.32, y: 0.7), CGPoint(x: 0.22, y: 0.36)]
            // Where each lead line from a corner of the bright pane meets the edge, and the tile corner it passes next.
            let ends: [CGPoint] = [CGPoint(x: 0.64, y: 0), CGPoint(x: 1, y: 0.3), CGPoint(x: 0.68, y: 1),
                                   CGPoint(x: 0, y: 0.84), CGPoint(x: 0, y: 0.24)]
            let turns: [CGPoint?] = [CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1), nil, .zero]
            let colors: [UInt32] = [0x9A5BEA, 0xC45AA6, 0x5C50D6, 0x7A3CC6, 0x5488DC]
            for i in 0..<5 {
                let next = (i + 1) % 5
                var pane = Path()
                pane.addLines([shard[i], ends[i], turns[i], ends[next], shard[next]].compactMap { $0 })
                pane.closeSubpath()
                inside.fill(pane.applying(scale), with: .color(Color(rgb: colors[i])))
                inside.stroke(pane.applying(scale), with: .color(lead), lineWidth: 0.055 * s)
            }
            var bright = Path()
            bright.addLines(shard)
            bright.closeSubpath()
            inside.fill(bright.applying(scale), with: .radialGradient(Gradient(colors: [Color(rgb: 0xFFFBEF), Color(rgb: 0xFFDF9A)]),
                                                                      center: CGPoint(x: 0.48 * s, y: 0.48 * s), startRadius: 0, endRadius: 0.36 * s))
            inside.stroke(bright.applying(scale), with: .color(lead), style: StrokeStyle(lineWidth: 0.055 * s, lineJoin: .round))
        }
    }
}

struct GridRecallLogic {
    struct Trial: Equatable {
        let level: Int
        let size: Int
        let tiles: Set<Int>
        let exposure: Double
    }

    static func size(level: Int) -> Int { level <= 3 ? 3 : level <= 8 ? 4 : level <= 14 ? 5 : 6 }
    static func tileCount(level: Int) -> Int { min(3 + (level - 1) / 2, 12) }
    static func exposure(level: Int) -> Double { max(0.8, 1.6 - 0.04 * Double(level)) }

    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let n = size(level: level)
        let tiles = Set((0..<n * n).shuffled(using: &rng).prefix(tileCount(level: level)))
        return Trial(level: level, size: n, tiles: tiles, exposure: exposure(level: level))
    }

    static func points(_ t: Trial) -> Int { 5 * t.level * t.tiles.count }
}

struct GridRecallView: View {
    let session: GameSession
    enum Stage { case watch, recall, done }

    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: GridRecallLogic.Trial?
    @State private var stage = Stage.watch
    @State private var found: Set<Int> = []
    @State private var miss: Int?
    @State private var round = 0
    @State private var rest = 0.0
    // Stroke state: the tile last entered and the trial the stroke belongs to.
    @State private var lastHit: Int?
    @State private var strokeRound: Int?

    var body: some View {
        VStack(spacing: 16) {
            Text(prompt)
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.gridRecall.tint.opacity(0.4), lineWidth: 1))
                .opacity(prompt.isEmpty ? 0 : 1)
                .frame(height: 32)
            GeometryReader { geo in
                if let trial {
                    grid(trial, side: min(geo.size.width, geo.size.height))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .padding(16)
        .task(id: round) { await play() }
    }

    private var prompt: String {
        guard let trial else { return "" }
        switch stage {
        case .watch: return String(localized: "Watch")
        case .recall: return String(localized: "Tap the lit tiles: \(trial.tiles.count - found.count) left")
        case .done: return miss == nil ? String(localized: "All found") : String(localized: "These were lit")
        }
    }

    private func grid(_ t: GridRecallLogic.Trial, side: CGFloat) -> some View {
        let gap: CGFloat = 8
        let tile = (side - gap * CGFloat(t.size - 1)) / CGFloat(t.size)
        return VStack(spacing: gap) {
            ForEach(0..<t.size, id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(0..<t.size, id: \.self) { c in
                        let i = r * t.size + c
                        let shakes = i == miss && !Theme.reduceMotion
                        face(look(i, t), tile: tile)
                            .keyframeAnimator(initialValue: 0.0, trigger: miss) { v, x in
                                v.offset(x: shakes ? x : 0)
                            } keyframes: { _ in
                                KeyframeTrack {
                                    LinearKeyframe(6, duration: 0.04)
                                    LinearKeyframe(-6, duration: 0.06)
                                    LinearKeyframe(3, duration: 0.04)
                                    LinearKeyframe(0, duration: 0.04)
                                }
                            }
                            .accessibilityElement()
                            .accessibilityLabel("Tile \(i + 1)")
                            .accessibilityAddTraits(found.contains(i) ? [.isButton, .isSelected] : .isButton)
                            .accessibilityIdentifier("tile.\(i)")
                            .accessibilityAction { tap(i) }
                    }
                }
            }
        }
        .background { LeadFrame(size: t.size, gap: gap).padding(-gap) }
        .contentShape(Rectangle())
        .gesture(stroke(t, tile: tile, gap: gap))
    }

    private enum Look { case idle, lit, found, missed, bad }

    /// A glass pane, dark until light comes through it. Each state differs in brightness or shape, not only in hue:
    /// lit is bright and plain, found is bright with a tick, missed is a bright outline, wrong is cracked.
    private func face(_ look: Look, tile: CGFloat) -> some View {
        let s = RoundedRectangle(cornerRadius: tile * 0.12, style: .continuous)
        return ZStack {
            s.fill(LinearGradient(colors: [Color(rgb: 0x3B3054), Color(rgb: 0x2A2140)], startPoint: .topLeading, endPoint: .bottomTrailing))
            switch look {
            case .idle:
                EmptyView()
            case .lit, .found:
                s.fill(RadialGradient(colors: [Color(rgb: 0xFFFAEC), Color(rgb: 0xE2CBFF)], center: .center, startRadius: 0, endRadius: tile * 0.7))
                if look == .found {
                    Image(systemName: "checkmark")
                        .font(.system(size: tile * 0.36, weight: .heavy))
                        .foregroundStyle(Color(rgb: 0x5E2CA5))
                }
            case .missed:
                s.strokeBorder(Color(rgb: 0xE2CBFF), lineWidth: max(4, tile * 0.09))
            case .bad:
                s.fill(Theme.gradient(Theme.bad))
                Cracks().stroke(.white, style: StrokeStyle(lineWidth: max(2, tile * 0.035), lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: tile, height: tile)
    }

    /// The lead the panes are set in, with a blob of solder at every joint. Drawn once per grid size.
    private struct LeadFrame: View {
        let size: Int
        let gap: CGFloat

        var body: some View {
            let s = RoundedRectangle(cornerRadius: 14, style: .continuous)
            s.fill(Color(rgb: 0x7D7690))
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                .overlay {
                    Canvas { ctx, area in
                        let pitch: CGFloat = (area.width - gap) / CGFloat(size)
                        for r in 1..<size {
                            for c in 1..<size {
                                let x: CGFloat = gap / 2 + CGFloat(c) * pitch, y: CGFloat = gap / 2 + CGFloat(r) * pitch
                                ctx.fill(Path(ellipseIn: CGRect(x: x - gap, y: y - gap, width: 2 * gap, height: 2 * gap)),
                                         with: .color(Color(rgb: 0x958EA8)))
                            }
                        }
                    }
                }
                .overlay(s.strokeBorder(.white.opacity(0.28), lineWidth: 1.5))
        }
    }

    /// One break running down the pane, with a branch to each side.
    private struct Cracks: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.addLines([CGPoint(x: 0.3, y: 0.05), CGPoint(x: 0.42, y: 0.28), CGPoint(x: 0.35, y: 0.5), CGPoint(x: 0.6, y: 0.7), CGPoint(x: 0.57, y: 0.95)])
            p.addLines([CGPoint(x: 0.42, y: 0.28), CGPoint(x: 0.66, y: 0.36), CGPoint(x: 0.95, y: 0.24)])
            p.addLines([CGPoint(x: 0.35, y: 0.5), CGPoint(x: 0.05, y: 0.64)])
            return p.applying(CGAffineTransform(a: rect.width, b: 0, c: 0, d: rect.height, tx: rect.minX, ty: rect.minY))
        }
    }

    /// One touch: touch-down picks the tile under it (a tap), then every tile the finger
    /// paints over counts once. During the drag only a tile's inner 70% counts, so a stroke
    /// that clips a neighbour's edge is not punished.
    private func stroke(_ t: GridRecallLogic.Trial, tile: CGFloat, gap: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                let start = strokeRound == nil
                if start { strokeRound = round }
                // A stroke never carries over into the next trial.
                guard strokeRound == round,
                      let i = index(at: v.location, t, tile: tile, gap: gap, inner: start ? 1 : 0.7),
                      i != lastHit else { return }
                lastHit = i
                tap(i)
            }
            .onEnded { _ in
                lastHit = nil
                strokeRound = nil
            }
    }

    /// The tile under `p` when `p` lies inside the central `inner` fraction of it.
    private func index(at p: CGPoint, _ t: GridRecallLogic.Trial, tile: CGFloat, gap: CGFloat, inner: CGFloat) -> Int? {
        let pitch = tile + gap
        guard p.x >= 0, p.y >= 0 else { return nil }
        let c = Int(p.x / pitch), r = Int(p.y / pitch)
        guard c < t.size, r < t.size else { return nil }
        let half = tile * inner / 2
        guard abs(p.x - (CGFloat(c) * pitch + tile / 2)) <= half,
              abs(p.y - (CGFloat(r) * pitch + tile / 2)) <= half else { return nil }
        return r * t.size + c
    }

    private func look(_ i: Int, _ t: GridRecallLogic.Trial) -> Look {
        switch stage {
        case .watch: return t.tiles.contains(i) ? .lit : .idle
        case .recall: return found.contains(i) ? .found : .idle
        case .done:
            if i == miss { return .bad }
            if found.contains(i) { return .found }
            return t.tiles.contains(i) ? .missed : .idle
        }
    }

    private func play() async {
        if round > 0 {
            guard await session.sleep(rest) else { return }
        }
        let t = GridRecallLogic.trial(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.2))) {
            trial = t
            found = []
            miss = nil
            stage = .watch
        }
        guard await session.sleep(t.exposure) else { return }
        withAnimation(Theme.motion(.snappy(duration: 0.15))) { stage = .recall }
    }

    private func tap(_ i: Int) {
        guard stage == .recall, let t = trial, !found.contains(i) else { return }
        if t.tiles.contains(i) {
            withAnimation(Theme.motion(.spring(duration: 0.12, bounce: 0.4))) { _ = found.insert(i) }
            guard found.count == t.tiles.count else { return }
            session.correct(points: GridRecallLogic.points(t))
            end(rest: 0.3)
        } else {
            withAnimation(Theme.motion(.snappy(duration: 0.15))) { miss = i }
            session.wrong()
            end(rest: 1.0)
        }
    }

    private func end(rest: Double) {
        withAnimation(Theme.motion(.snappy(duration: 0.15))) { stage = .done }
        self.rest = rest
        round += 1
    }
}
