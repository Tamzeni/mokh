import SwiftUI

enum SwipeDirection: CaseIterable, Hashable {
    case left, right, up, down

    /// The VoiceOver action for this direction when the game gives no label of its own.
    var actionName: LocalizedStringKey {
        switch self {
        case .left: "Swipe left"
        case .right: "Swipe right"
        case .up: "Swipe up"
        case .down: "Swipe down"
        }
    }

    var unit: CGSize {
        switch self {
        case .left: CGSize(width: -1, height: 0)
        case .right: CGSize(width: 1, height: 0)
        case .up: CGSize(width: 0, height: -1)
        case .down: CGSize(width: 0, height: 1)
        }
    }

    var opposite: SwipeDirection {
        switch self {
        case .left: .right
        case .right: .left
        case .up: .down
        case .down: .up
        }
    }

    var arrowSymbol: String {
        switch self {
        case .left: "arrow.left"
        case .right: "arrow.right"
        case .up: "arrow.up"
        case .down: "arrow.down"
        }
    }

    /// The allowed direction a drag is heading in, or nil while it is too short or off-axis.
    static func resolve(_ t: CGSize, allowed: Set<SwipeDirection>, minimum: CGFloat) -> SwipeDirection? {
        let horizontal: SwipeDirection = t.width < 0 ? .left : .right
        let vertical: SwipeDirection = t.height < 0 ? .up : .down
        let (major, length, other): (SwipeDirection, CGFloat, CGFloat) = abs(t.width) >= abs(t.height)
            ? (horizontal, abs(t.width), abs(t.height))
            : (vertical, abs(t.height), abs(t.width))
        // The dominant axis must clearly win, so a diagonal drag is not read as an answer.
        guard allowed.contains(major), length >= minimum, length >= other * 1.3 else { return nil }
        return major
    }
}

/// The shared answer gesture: the card follows the finger anywhere on the surface and is flung
/// in one of the allowed directions. The answer fires as soon as the drag passes `commit`
/// points, without waiting for the finger to lift, so fast players are not slowed down.
///
/// `id` identifies the current trial: when it changes the card snaps back to the centre.
/// `labels` puts a caption at an edge (for example "Same" on the right) that lights up as the
/// drag heads that way.
struct SwipeSurface<Card: View>: View {
    var directions: Set<SwipeDirection> = [.left, .right]
    var labels: [SwipeDirection: LocalizedStringKey] = [:]
    var tint: Color = .accentColor
    var isEnabled = true
    var commit: CGFloat = 56
    let id: AnyHashable
    let onSwipe: (SwipeDirection) -> Void
    @ViewBuilder var card: () -> Card

    @State private var offset: CGSize = .zero
    @State private var fired = false
    @State private var heading: SwipeDirection?
    @State private var flung: SwipeDirection?
    @GestureState private var dragging = false

    var body: some View {
        ZStack {
            ForEach(Array(labels.keys), id: \.self) { d in
                edgeLabel(d)
            }
            // A new trial is a new card: the answered one keeps flying out while the next pops in,
            // even when the game deals the next trial in the same update as the answer.
            card()
                .offset(offset)
                .rotationEffect(.degrees(Double(offset.width) / 22))
                .id(id)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.86).combined(with: .opacity),
                    removal: .offset(x: (flung?.unit.width ?? 0) * 500, y: (flung?.unit.height ?? 0) * 700)
                        .combined(with: .opacity)))
        }
        .animation(Theme.motion(.easeOut(duration: 0.16)), value: id)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(drag, including: isEnabled ? .all : .subviews)
        .onChange(of: id) { _, _ in
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { offset = .zero }
            heading = nil
            flung = nil
        }
        // A cancelled drag never reaches onEnded, so re-arm here as well.
        .onChange(of: dragging) { _, active in if !active { fired = false } }
        .accessibilityElement(children: .contain)
        .accessibilityActions {
            ForEach(SwipeDirection.allCases.filter(directions.contains), id: \.self) { d in
                Button(labels[d] ?? d.actionName) { if isEnabled { onSwipe(d) } }
            }
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($dragging) { _, state, _ in state = true }
            .onChanged { v in
                guard !fired else { return }
                offset = constrained(v.translation)
                heading = SwipeDirection.resolve(v.translation, allowed: directions, minimum: commit * 0.35)
                if let d = SwipeDirection.resolve(v.translation, allowed: directions, minimum: commit) {
                    fire(d)
                }
            }
            .onEnded { v in
                defer { fired = false }
                guard !fired else { return }
                // A short, fast flick counts too.
                if let d = SwipeDirection.resolve(v.predictedEndTranslation, allowed: directions, minimum: commit * 2),
                   SwipeDirection.resolve(v.translation, allowed: directions, minimum: 12) == d {
                    fire(d)
                } else {
                    heading = nil
                    withAnimation(Theme.motion(.snappy(duration: 0.18))) { offset = .zero }
                }
            }
    }

    private func fire(_ d: SwipeDirection) {
        fired = true
        heading = nil
        flung = d
        withAnimation(Theme.motion(.easeOut(duration: 0.14))) {
            offset = CGSize(width: d.unit.width * 500, height: d.unit.height * 700)
        }
        onSwipe(d)
    }

    /// Only move along axes that have an allowed direction.
    private func constrained(_ t: CGSize) -> CGSize {
        let h = directions.contains(.left) || directions.contains(.right)
        let v = directions.contains(.up) || directions.contains(.down)
        return CGSize(width: h ? t.width : 0, height: v ? t.height : 0)
    }

    private func edgeLabel(_ d: SwipeDirection) -> some View {
        let active = heading == d
        let alignment: Alignment = switch d {
        case .left: .leading
        case .right: .trailing
        case .up: .top
        case .down: .bottom
        }
        return VStack(spacing: 4) {
            Image(systemName: d.arrowSymbol).font(.system(size: 18, weight: .bold))
            Text(labels[d] ?? "").font(Theme.body(14).weight(.bold))
        }
        .foregroundStyle(active ? tint : Color.secondary)
        .scaleEffect(active ? 1.2 : 1)
        .opacity(active ? 1 : 0.7)
        .animation(Theme.motion(.snappy(duration: 0.12)), value: active)
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
        .allowsHitTesting(false)
    }
}
