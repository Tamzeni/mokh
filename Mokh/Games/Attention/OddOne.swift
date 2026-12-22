import SwiftUI

// Odd One - attention. Paradigm: visual search (feature, then conjunction search).

extension GameInfo {
    static let oddOne = GameInfo(
        id: "oddOne",
        name: String(localized: "Misfit"),
        area: .attention,
        tagline: String(localized: "Spot the one that does not fit."),
        symbol: "magnifyingglass",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.fill", title: String(localized: "Scan the field"),
                      text: String(localized: "A crowd of look-alikes appears. Exactly one is different.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Tap the misfit"),
                      text: String(localized: "Tap it fast. Miss, and it shows you where it was hiding.")),
            HowToStep(symbol: "paintpalette.fill", title: String(localized: "It gets subtle"),
                      text: String(localized: "Later: more items and smaller differences, like a slight turn, a shade of colour, or a mix of shapes and colours.")),
        ],
        refScore: 3100, // ~48 trials of ~1.25 s, ~44 correct at a mean level of ~7: 44 x 7 x 10
        makeView: { AnyView(OddOneView(session: $0)) }
    )
}

struct OddOneLogic {
    enum Kind { case shape, rotation, color, conjunction }

    struct Item: Equatable {
        var shape: Int
        var rotation: Double
        var hue: Double
    }

    struct Trial {
        var kind: Kind
        var items: [Item]
        var odd: Int
        var columns: Int
        var rows: Int
        /// Grid cell of each item, row-major.
        var cells: [Int]
        /// Offset of each item inside its cell, in cell units.
        var jitter: [CGVector]
    }

    static let shapes = ["drop.fill", "heart.fill", "moon.fill", "flag.fill", "location.north.fill",
                         "circle.fill", "square.fill", "triangle.fill", "star.fill", "hexagon.fill"]
    /// These have no rotational symmetry, so any turn shows.
    static let turnable = 0..<5
    static let plain = 5..<10
    static let hues: [Double] = [0.98, 0.58, 0.13, 0.38, 0.76]

    static func kind(level: Int) -> Kind {
        switch level {
        case ..<5: .shape
        case ..<10: .rotation
        case ..<15: .color
        default: .conjunction
        }
    }

    /// 6 items at level 1, 40 from level 18.
    static func count(level: Int) -> Int { min(4 + 2 * level, 40) }
    static func turn(level: Int) -> Double { [180, 90, 60, 45, 30][min(max(level - 5, 0), 4)] }
    static func hueShift(level: Int) -> Double { max(0.05, 0.09 - 0.01 * Double(level - 10)) }

    static func color(_ hue: Double) -> Color {
        Color(hue: hue - hue.rounded(.down), saturation: 0.72, brightness: 0.86)
    }

    static func make<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let n = count(level: level)
        let kind = kind(level: level)
        let hue = hues.randomElement(using: &rng)!
        let sign: Double = Bool.random(using: &rng) ? 1 : -1
        var items: [Item]
        var odd: Item
        switch kind {
        case .shape:
            let s = Array(shapes.indices).shuffled(using: &rng)
            items = Array(repeating: Item(shape: s[0], rotation: 0, hue: hue), count: n)
            odd = Item(shape: s[1], rotation: 0, hue: hue)
        case .rotation:
            let base = Item(shape: Int.random(in: turnable, using: &rng),
                            rotation: Double(Int.random(in: 0..<12, using: &rng) * 30), hue: hue)
            items = Array(repeating: base, count: n)
            odd = base
            odd.rotation += sign * turn(level: level)
        case .color:
            let base = Item(shape: Int.random(in: plain, using: &rng), rotation: 0, hue: hue)
            items = Array(repeating: base, count: n)
            odd = base
            odd.hue += sign * hueShift(level: level)
        case .conjunction:
            let s = Array(plain).shuffled(using: &rng)
            let h = hues.shuffled(using: &rng)
            odd = Item(shape: s[0], rotation: 0, hue: h[0])
            let sameShape = Item(shape: s[0], rotation: 0, hue: h[1])
            let sameHue = Item(shape: s[1], rotation: 0, hue: h[0])
            items = (0..<n).map { $0.isMultiple(of: 2) ? sameShape : sameHue }
        }
        let oddIndex = Int.random(in: 0..<n, using: &rng)
        items[oddIndex] = odd

        let columns = max(2, Int((Double(n) * 0.6).squareRoot().rounded(.up)))
        let rows = (n + columns - 1) / columns
        let cells = Array(Array(0..<columns * rows).shuffled(using: &rng).prefix(n))
        var jitter: [CGVector] = []
        for _ in 0..<n {
            jitter.append(CGVector(dx: Double.random(in: -0.12...0.12, using: &rng),
                                   dy: Double.random(in: -0.12...0.12, using: &rng)))
        }
        return Trial(kind: kind, items: items, odd: oddIndex, columns: columns, rows: rows, cells: cells, jitter: jitter)
    }
}

struct OddOneView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: OddOneLogic.Trial?
    @State private var shown = 0
    @State private var serial = 0
    @State private var revealing = false
    /// The last wrong tap, shaken briefly. Display only.
    @State private var missed: Int?
    @State private var misses = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Tap the misfit")
                .font(Theme.body())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Area.attention.color.opacity(0.12), in: Capsule())
            GeometryReader { geo in field(in: geo.size) }
                // A neutral raised stage, so subtle colour differences are not judged against the tinted backdrop.
                .background {
                    Theme.shape.fill(Theme.card)
                        .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                        .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
                }
        }
        .padding(16)
        .task(id: serial) { await step() }
    }

    @ViewBuilder private func field(in size: CGSize) -> some View {
        if let trial {
            let cw = size.width / CGFloat(trial.columns)
            let ch = size.height / CGFloat(trial.rows)
            let side = min(cw, ch)
            ZStack {
                ForEach(trial.items.indices, id: \.self) { i in
                    let item = trial.items[i]
                    let cell = trial.cells[i]
                    Button { tap(i) } label: {
                        Image(systemName: OddOneLogic.shapes[item.shape])
                            .font(.system(size: min(side * 0.5, 72)))
                            .rotationEffect(.degrees(item.rotation))
                            .foregroundStyle(Self.fill(item.hue, kind: trial.kind))
                            .oddOneShake(misses, amount: i == missed ? 7 : 0)
                            .offset(x: trial.jitter[i].dx * cw, y: trial.jitter[i].dy * ch)
                            .frame(width: cw, height: ch)
                            .contentShape(Rectangle())
                            .overlay {
                                if revealing && i == trial.odd {
                                    Circle().strokeBorder(Theme.good, lineWidth: 4)
                                        .shadow(color: Theme.good.opacity(0.6), radius: 6)
                                        .frame(width: side * 0.9, height: side * 0.9)
                                        .offset(x: trial.jitter[i].dx * cw, y: trial.jitter[i].dy * ch)
                                        .transition(.scale(scale: 1.3).combined(with: .opacity))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .position(x: (CGFloat(cell % trial.columns) + 0.5) * cw,
                              y: (CGFloat(cell / trial.columns) + 0.5) * ch)
                    .accessibilityIdentifier(i == trial.odd ? "oddOne.odd" : "oddOne.item.\(i)")
                }
            }
            .frame(width: size.width, height: size.height)
            // One soft shadow for the whole field (up to 40 items), not one per item.
            .compositingGroup()
            .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1.5)
            .id(shown)
            .transition(.scale(scale: 0.96).combined(with: .opacity))
        }
    }

    /// Lit-to-deep fill of the item's own hue. Rotation and colour trials stay flat: a gradient
    /// would turn with the odd item (an extra orientation cue) or mask a small hue shift.
    private static func fill(_ hue: Double, kind: OddOneLogic.Kind) -> AnyShapeStyle {
        let c = OddOneLogic.color(hue)
        switch kind {
        case .shape, .conjunction: return AnyShapeStyle(Theme.gradient(c))
        case .rotation, .color: return AnyShapeStyle(c)
        }
    }

    private func tap(_ i: Int) {
        guard let trial, !revealing else { return }
        if i == trial.odd {
            session.correct()
            clear()
        } else {
            session.wrong()
            missed = i
            misses += 1
            withAnimation(Theme.motion(.snappy(duration: 0.15))) { revealing = true }
            serial += 1
        }
    }

    private func clear() {
        withAnimation(Theme.motion(.snappy(duration: 0.1))) { trial = nil }
        serial += 1
    }

    private func step() async {
        if revealing {
            guard await session.sleep(0.35) else { return }
            revealing = false
            clear()
            return
        }
        guard trial == nil, await session.sleep(0.12) else { return }
        let t = OddOneLogic.make(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            trial = t
            shown += 1
        }
    }
}

private extension View {
    /// A short sideways shake (under 0.2 s) each time `trigger` changes. Display only.
    func oddOneShake(_ trigger: Int, amount: CGFloat) -> some View {
        let still = Theme.reduceMotion
        return keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { content, x in
            content.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(amount, duration: 0.04)
                LinearKeyframe(-amount, duration: 0.06)
                LinearKeyframe(amount / 2, duration: 0.05)
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}
