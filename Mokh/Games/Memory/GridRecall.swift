import SwiftUI

// Grid Recall - memory. Paradigm: visual pattern span (recall of briefly shown grid locations).

extension GameInfo {
    static let gridRecall = GameInfo(
        id: "gridRecall",
        name: "Afterglow",
        area: .memory,
        tagline: "Tiles light up. Tap back every one.",
        symbol: "square.grid.3x3.topleft.filled",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.topleft.filled", title: "Watch the grid",
                      text: "Tiles flash on for a moment, then go dark."),
            HowToStep(symbol: "hand.draw.fill", title: "Tap them back",
                      text: "Tap every lit tile in any order, or paint across them in one stroke. One wrong tile ends the try."),
            HowToStep(symbol: "arrow.up.right", title: "It grows",
                      text: "Climb for bigger grids, more tiles and a shorter look."),
        ],
        // ~15 trials of ~4 s, 3 per level L1-L5 at 5*L*k: 3*(15+30+60+80+125) = 930, minus a miss
        refScore: 900,
        makeView: { AnyView(GridRecallView(session: $0)) }
    )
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
                .background(Area.memory.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.memory.color.opacity(0.25), lineWidth: 1))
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
        case .watch: return "Watch"
        case .recall: return "Tap the lit tiles: \(trial.tiles.count - found.count) left"
        case .done: return miss == nil ? "All found" : "These were lit"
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
        // One shadow for the whole board, tinted so the lit tiles seem to glow.
        .compositingGroup()
        .shadow(color: Area.memory.color.opacity(0.25), radius: 6, y: 3)
        .contentShape(Rectangle())
        .gesture(stroke(t, tile: tile, gap: gap))
    }

    private enum Look { case idle, lit, faint, bad }

    /// A tile on a darker lip: idle tiles are quiet card colour, lit ones a gradient.
    /// Found and missed tiles sit pressed down into their lip.
    private func face(_ look: Look, tile: CGFloat) -> some View {
        let lip = max(2, (tile * 0.05).rounded())
        let s = RoundedRectangle(cornerRadius: tile * 0.18, style: .continuous)
        let tint = look == .bad ? Theme.bad : Area.memory.color
        let down = look == .bad || look == .faint || (look == .lit && stage != .watch)
        return ZStack(alignment: .top) {
            s.fill(look == .idle ? Theme.card.deep : look == .faint ? .clear : tint.deep.mix(with: .black, by: 0.2))
            Group {
                if look == .idle {
                    s.fill(Theme.card)
                        .overlay(LinearGradient(colors: [.clear, Color.primary.opacity(0.05)], startPoint: .top, endPoint: .bottom))
                        .clipShape(s)
                        .overlay(s.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                } else {
                    s.fill(Theme.gradient(tint))
                        .overlay(s.strokeBorder(.white.opacity(0.25), lineWidth: 1))
                        .opacity(look == .faint ? 0.45 : 1)
                }
            }
            .frame(height: tile - lip)
            .offset(y: down ? lip : 0)
        }
        .frame(width: tile, height: tile)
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
        case .recall: return found.contains(i) ? .lit : .idle
        case .done:
            if i == miss { return .bad }
            if found.contains(i) { return .lit }
            return t.tiles.contains(i) ? .faint : .idle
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
