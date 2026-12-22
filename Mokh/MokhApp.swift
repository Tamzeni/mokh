import SwiftUI
import SwiftData

@main
struct MokhApp: App {
    init() {
        Theme.installFont()
        // UI tests start from a first-launch state: every how-to shows again.
        if Launch.uiTest {
            let d = UserDefaults.standard
            for key in d.dictionaryRepresentation().keys where key.hasPrefix("howto.") { d.removeObject(forKey: key) }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView().environment(\.locale, .mokh)
        }
        .modelContainer(for: PlayRecord.self, inMemory: Launch.uiTest || Launch.demoData)
    }
}

/// Launch options for tests and screenshots. Compiled out of release builds.
enum Launch {
#if DEBUG
    /// Set by the UI tests: short rounds, nothing persisted.
    static let uiTest = ProcessInfo.processInfo.arguments.contains("-uitest")
    /// `-open <gameID>` jumps straight into that game's round (used for screenshots).
    static let openGame: String? = UserDefaults.standard.string(forKey: "open")
    /// `-roundSeconds <n>` overrides the round length.
    static let roundSeconds: Double? = Double(UserDefaults.standard.string(forKey: "roundSeconds") ?? "")
    /// `-level <n>` starts rounds at that level.
    static let startLevel: Int? = UserDefaults.standard.object(forKey: "level") as? Int ?? Int(UserDefaults.standard.string(forKey: "level") ?? "")
    /// `-demoData` fills an in-memory store with a month of made-up rounds (used for screenshots).
    static let demoData = ProcessInfo.processInfo.arguments.contains("-demoData")
    /// `-statsTab` opens on the Stats tab (used for screenshots).
    static let statsTab = ProcessInfo.processInfo.arguments.contains("-statsTab")
    /// `-colorMarks` shows the colour signs as if Differentiate Without Color were on.
    static let colorMarks = ProcessInfo.processInfo.arguments.contains("-colorMarks")
    /// `-queue <id,id,...>` plays those games back to back from Home, how-to included (used by the UI tests).
    static let queue: [String] = (UserDefaults.standard.string(forKey: "queue") ?? "").split(separator: ",").map(String.init)
#else
    static let colorMarks = false
    static let queue: [String] = []
    static let statsTab = false
    static let demoData = false
    static let uiTest = false
    static let openGame: String? = nil
    static let roundSeconds: Double? = nil
    static let startLevel: Int? = nil
#endif
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @State private var tab = Launch.statsTab ? 1 : 0

    var body: some View {
        TabView(selection: $tab) {
            Tab("Play", systemImage: "brain.head.profile", value: 0) { HomeView().clearWindowControls() }
            Tab("Stats", systemImage: "chart.line.uptrend.xyaxis", value: 1) { StatsView().clearWindowControls() }
        }
        // Scalable text stops growing at AX2: past it the fixed-size cards and rows stop fitting.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
#if DEBUG
        .task { if Launch.demoData { seedDemoData() } }
#endif
    }

#if DEBUG
    /// A month of improving rounds in most games, so the stats screens have something to show.
    private func seedDemoData() {
        var rng = SeededRNG(seed: 42)
        for (n, game) in Catalog.all.enumerated() where n % 5 != 4 {
            for round in 0..<12 {
                let progress = Double(round) / 11
                let skill = 0.35 + 0.75 * progress + Double.random(in: -0.12...0.12, using: &rng)
                let level = min(GameSession.maxLevel, 2 + Int(progress * Double(6 + n % 7)))
                let day = Double(11 - round) * 2.6 + Double.random(in: 0...0.02, using: &rng)
                context.insert(PlayRecord(gameID: game.id, date: .now.addingTimeInterval(-day * 86_400),
                                          score: Int(game.refScore * max(skill, 0.1)), correct: 20 + round * 2,
                                          wrong: max(1, 6 - round / 2), peakLevel: level + 1, endLevel: level,
                                          bestStreak: 5 + round, difficulty: round < 6 ? .easy : .medium))
            }
        }
    }
#endif
}

/// A narrow iPad window draws the system window controls over its top-left corner, where the date and
/// the pause button sit. ponytail: a fixed inset in compact iPad windows; use the system's window-control
/// layout guide if that corner ever needs to be exact.
private struct ClearWindowControls: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass
    func body(content: Content) -> some View {
        let inset: CGFloat = UIDevice.current.userInterfaceIdiom == .pad && sizeClass == .compact ? 28 : 0
        return content.safeAreaPadding(.top, inset)
    }
}

extension View {
    func clearWindowControls() -> some View { modifier(ClearWindowControls()) }
}
