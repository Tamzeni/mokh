import SwiftUI

/// The global difficulty on Home: the picker, points toward the next step, and the suggestion to move up.
struct DifficultyCard: View {
    let plays: [Play]
    @AppStorage(Difficulty.storageKey) private var stored = ""
    @AppStorage(Difficulty.dismissedKey) private var dismissedAt = 0

    var body: some View {
        let current = Difficulty(rawValue: stored) ?? .easy
        let points = current.points(in: plays)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Difficulty").font(Theme.text(.headline, .bold))
                Spacer()
                Text("Levels \(current.levels.lowerBound)-\(current.levels.upperBound)")
                    .font(Theme.text(.footnote)).foregroundStyle(.secondary)
            }
            Picker("Difficulty", selection: Binding(get: { current }, set: { choose($0) })) {
                ForEach(Difficulty.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("home.difficulty")
            if let target = current.target, let next = current.next {
                ProgressView(value: Double(min(points, target)), total: Double(target))
                    .accessibilityLabel("Points toward \(next.title)")
                    .accessibilityValue("\(points) of \(target)")
                if current.suggestsStepUp(points: points, dismissedAt: dismissedAt) {
                    suggestion(next, points: points)
                } else {
                    Text("\(points) of \(target) points toward \(next.title)")
                        .font(Theme.text(.footnote)).foregroundStyle(.secondary)
                }
            } else {
                Text("\(points) points on the top difficulty")
                    .font(Theme.text(.footnote)).foregroundStyle(.secondary)
            }
        }
        .card()
        .animation(Theme.motion(.snappy), value: stored)
        .animation(Theme.motion(.snappy), value: dismissedAt)
        .onAppear {
            // Players from before difficulties existed start on the band that fits their saved levels.
            guard Difficulty(rawValue: stored) == nil else { return }
            let saved = Dictionary(grouping: plays, by: \.gameID).values.map { Stats.level(for: $0) }
            stored = Difficulty.initial(savedLevels: saved).rawValue
        }
    }

    private func suggestion(_ next: Difficulty, points: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Ready for \(next.title)?", systemImage: next.symbol).font(Theme.text(.body, .bold))
            Text("You have \(points) points here. Step up for tougher rounds, or stay as long as you like.")
                .font(Theme.text(.subheadline)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Move up to \(next.title)") { choose(next) }
                .buttonStyle(ChoiceButtonStyle())
                .accessibilityIdentifier("difficulty.accept")
            Button("Not yet") { dismissedAt = points }
                .font(Theme.text(.body, .semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier("difficulty.dismiss")
        }
    }

    private func choose(_ d: Difficulty) {
        dismissedAt = 0
        stored = d.rawValue
    }
}
