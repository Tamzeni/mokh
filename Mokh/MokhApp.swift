import SwiftUI
import SwiftData

@main
struct MokhApp: App {
    init() {
        // UI tests start from a first-launch state: every how-to shows again.
        if Launch.uiTest {
            let d = UserDefaults.standard
            for key in d.dictionaryRepresentation().keys where key.hasPrefix("howto.") { d.removeObject(forKey: key) }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: PlayRecord.self, inMemory: Launch.uiTest)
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
#else
    static let uiTest = false
    static let openGame: String? = nil
    static let roundSeconds: Double? = nil
    static let startLevel: Int? = nil
#endif
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Train", systemImage: "brain.head.profile") { HomeView() }
            Tab("Stats", systemImage: "chart.line.uptrend.xyaxis") { StatsView() }
        }
    }
}
