import SwiftUI

// Opposite Day - flexibility. Paradigm: cued pro/anti responses with spatial (Simon) conflict.

extension GameInfo {
    static let oppositeDay = GameInfo(
        id: "oppositeDay",
        name: String(localized: "Contrarian"),
        area: .flexibility,
        tagline: String(localized: "Follow the arrow, or swipe against it."),
        symbol: "arrow.uturn.left.circle.fill",
        howTo: [
            HowToStep(symbol: "arrow.right.circle.fill", title: String(localized: "Green: follow"),
                      text: String(localized: "Solid green arrow marked FOLLOW: swipe anywhere, the way it points.")),
            HowToStep(symbol: "arrow.left.circle", title: String(localized: "Red: opposite"),
                      text: String(localized: "Outlined red arrow marked OPPOSITE: swipe the other way.")),
            HowToStep(symbol: "arrow.down.square.fill", title: String(localized: "Blue: where it sits"),
                      text: String(localized: "Later you swipe up and down too, and the arrow drifts off centre. Blue square arrow marked WHERE IT SITS: swipe towards its spot, not where it points.")),
            HowToStep(symbol: "timer", title: String(localized: "Be quick"),
                      text: String(localized: "Swipe before the bar runs out. It shrinks as you climb.")),
        ],
        // ~58 correct at ~0.9 s each with ~4 slips or timeouts, level peaks near 15: average level ~8 -> 58 x 10 x 8 = 4640
        refScore: 4400,
        makeView: { AnyView(OppositeDayView(session: $0)) }
    )
}

struct OppositeDayLogic {
    enum Dir: Int, CaseIterable, Equatable {
        case up, right, down, left
        var opposite: Dir { Dir(rawValue: (rawValue + 2) % 4)! }
        var name: String {
            switch self {
            case .up: "up"
            case .right: "right"
            case .down: "down"
            case .left: "left"
            }
        }
    }

    enum Cue: CaseIterable, Equatable { case follow, opposite, place }

    struct Trial: Equatable {
        var dir: Dir
        var cue: Cue
        /// Where the arrow sits; nil means the centre.
        var position: Dir?
        var answer: Dir {
            switch cue {
            case .follow: dir
            case .opposite: dir.opposite
            case .place: position ?? dir
            }
        }
    }

    static func directions(level: Int) -> [Dir] { level < 4 ? [.left, .right] : Dir.allCases }
    static func offCentre(level: Int) -> Bool { level >= 9 }
    // The place cue needs an off-centre arrow, so it must start no earlier than offCentre.
    static func cues(level: Int) -> [Cue] { level >= 14 ? Cue.allCases : [.follow, .opposite] }
    static func deadline(level: Int) -> TimeInterval { max(1.2, 3.0 - 0.1 * Double(level - 1)) }

    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let dirs = directions(level: level)
        let dir = dirs.randomElement(using: &rng)!
        let cue = cues(level: level).randomElement(using: &rng)!
        var position: Dir?
        if offCentre(level: level) {
            let conflict = cue == .place || Double.random(in: 0..<1, using: &rng) < 0.75
            position = conflict ? dirs.filter { $0 != dir }.randomElement(using: &rng)! : dir
        }
        return Trial(dir: dir, cue: cue, position: position)
    }
}

struct OppositeDayView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: OppositeDayLogic.Trial?
    @State private var trialID = 0
    @State private var start: TimeInterval = 0
    @State private var deadline: TimeInterval = 3

    private var dirs: [OppositeDayLogic.Dir] { OppositeDayLogic.directions(level: session.level) }

    var body: some View {
        VStack(spacing: 12) {
            FlexDeadlineBar(session: session, start: start, duration: deadline)
            GeometryReader { geo in
                // SwipeSurface makes each trialID a new card: it pops in, and the answered one flies off
                // the way it was swiped (or fades on a timeout).
                SwipeSurface(directions: Set(SwipeDirection.allCases.filter { dirs.contains(Self.dir($0)) }),
                             tint: Area.flexibility.color, id: trialID) { s in
                    answer(Self.dir(s))
                } card: {
                    ZStack {
                        if let trial {
                            arrow(trial)
                                .offset(offset(for: trial.position, in: geo.size))
                        }
                    }
                }
                .accessibilityIdentifier("swipe.surface")
            }
            Text(hint)
                .font(Theme.body(14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Area.flexibility.color.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(16)
        .task(id: trialID) {
            if trial == nil { deal(); return }
            // An answer in the same tick as the timeout must not also be charged as a miss.
            let id = trialID
            if await session.sleep(deadline), id == trialID {
                session.wrong()
                deal()
            }
        }
    }

    private var hint: String {
        OppositeDayLogic.cues(level: session.level).contains(.place)
            ? "FOLLOW: its way. OPPOSITE: the other way. WHERE IT SITS: towards it."
            : "FOLLOW: swipe its way. OPPOSITE: swipe the other way."
    }

    private func arrow(_ t: OppositeDayLogic.Trial) -> some View {
        let (symbol, color, label): (String, Color, String) = switch t.cue {
        case .follow: ("arrow.\(t.dir.name).circle.fill", Theme.good, "FOLLOW")
        case .opposite: ("arrow.\(t.dir.name).circle", Theme.bad, "OPPOSITE")
        case .place: ("arrow.\(t.dir.name).square.fill", Theme.palette[1], "WHERE IT SITS")
        }
        // Gradient of the cue's own hue; solid, outlined and square symbols stay as distinct as before.
        // The cue word sits in a tinted capsule, kept narrower than the 156 pt the edge margins allow.
        return VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 136, weight: .semibold))
                .foregroundStyle(Theme.gradient(color))
                .shadow(color: color.deep.opacity(0.35), radius: 8, y: 5)
            Text(label).font(Theme.body(15).weight(.heavy))
                .foregroundStyle(color)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(color.opacity(0.16), in: Capsule())
                .overlay(Capsule().strokeBorder(color.opacity(0.3), lineWidth: 1))
        }
        .accessibilityElement()
        .accessibilityLabel("\(label.lowercased()), arrow pointing \(t.dir.name)")
        .accessibilityIdentifier("oppositeDay.arrow")
    }

    /// Off-centre spots reach the edges of the play area; the margins are half the arrow's size.
    private func offset(for position: OppositeDayLogic.Dir?, in size: CGSize) -> CGSize {
        let dx = max(0, size.width / 2 - 78), dy = max(0, size.height / 2 - 92)
        switch position {
        case nil: return .zero
        case .up: return CGSize(width: 0, height: -dy)
        case .down: return CGSize(width: 0, height: dy)
        case .left: return CGSize(width: -dx, height: 0)
        case .right: return CGSize(width: dx, height: 0)
        }
    }

    private static func dir(_ s: SwipeDirection) -> OppositeDayLogic.Dir {
        switch s {
        case .up: .up
        case .right: .right
        case .down: .down
        case .left: .left
        }
    }

    private func deal() {
        let t = OppositeDayLogic.trial(level: session.level, using: &rng)
        start = session.elapsed
        deadline = OppositeDayLogic.deadline(level: session.level)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            trial = t
            trialID += 1
        }
    }

    private func answer(_ d: OppositeDayLogic.Dir) {
        guard let trial else { return }
        if d == trial.answer { session.correct() } else { session.wrong() }
        deal()
    }
}
