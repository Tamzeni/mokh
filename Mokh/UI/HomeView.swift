import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \PlayRecord.date) private var records: [PlayRecord]
    @State private var playing: GameInfo?

    var body: some View {
        let plays = records.map(\.play)
        NavigationStack {
            ScrollView {
                // Not lazy: 27 cards are cheap, and lazily created rows went missing from the
                // accessibility tree after scrolling (VoiceOver and UI tests could not reach them).
                VStack(alignment: .leading, spacing: 24) {
                    HomeHero(plays: plays)
                    ForEach(Area.allCases) { area in
                        VStack(alignment: .leading, spacing: 12) {
                            Label(area.title, systemImage: area.symbol)
                                .font(Theme.title(20))
                                .foregroundStyle(area.color)
                            // One carousel per area. Not lazy, for the same accessibility reason as above.
                            ScrollView(.horizontal) {
                                HStack(spacing: 12) {
                                    ForEach(Catalog.games(in: area)) { game in
                                        card(game, plays).frame(width: 168)
                                    }
                                }
                                .scrollTargetLayout()
                            }
                            .scrollTargetBehavior(.viewAligned)
                            .scrollIndicators(.hidden)
                            .scrollClipDisabled()
                            .contentMargins(.horizontal, 16, for: .scrollContent)
                            .padding(.horizontal, -16)
                        }
                    }
                    Text("Mokh \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("home.version")
                }
                .padding(16)
            }
            .background(Backdrop())
            .navigationTitle("Mokh")
        }
        .onAppear { if let id = Launch.openGame, playing == nil { playing = Catalog.game(id: id) } }
        .fullScreenCover(item: $playing) { game in
            GamePlayView(game: game)
        }
    }

    private func card(_ game: GameInfo, _ plays: [Play]) -> some View {
        Button { playing = game } label: {
            let mine = plays.filter { $0.gameID == game.id }
            GameCard(game: game, index: Stats.gameIndex(game, in: plays), level: mine.isEmpty ? nil : Stats.level(for: mine))
        }
        .buttonStyle(.plain)
        // One element with the card's own frame and a stable label.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.name), \(plays.contains { $0.gameID == game.id } ? "level \(Stats.level(for: plays.filter { $0.gameID == game.id }))" : "new"), \(game.tagline)")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("game.\(game.id)")
    }
}

/// Today's summary at the top of the Train tab.
struct HomeHero: View {
    let plays: [Play]

    var body: some View {
        let index = Stats.overallIndex(in: plays)
        let streak = Stats.streak(in: plays)
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(.white.opacity(0.25), lineWidth: 8)
                Circle().trim(from: 0, to: (index ?? 0) / 1000)
                    .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(index.map { "\(Int($0.rounded()))" } ?? "-")
                    .font(Theme.number(24))
            }
            .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 4) {
                Text("MOKH INDEX").font(.caption.weight(.heavy)).opacity(0.8)
                Text(index == nil ? "Play a game to get your index" : streak > 0 ? "\(streak) day streak" : "Play today to start a streak")
                    .font(Theme.title(20))
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(Set(plays.map(\.gameID)).count) of \(Catalog.all.count) games tried")
                    .font(.footnote.weight(.semibold)).opacity(0.85)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(18)
        .background {
            ZStack {
                Theme.gradient(.accentColor)
                Bubbles(spots: [(0.92, 0.0, 90, 0.10), (0.75, 1.1, 60, 0.08)])
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.accentColor.opacity(0.35), radius: 14, y: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(index.map { "Mokh index \(Int($0.rounded())), \(streak) day streak" } ?? "No index yet. Play a game to get one.")
    }
}

struct GameCard: View {
    let game: GameInfo
    let index: Double?
    var level: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                Theme.gradient(game.area.color)
                Bubbles(spots: [(0.86, 0.0, 48, 0.14), (0.5, 0.95, 27, 0.10)])
                Image(systemName: game.symbol)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
                    .padding(12)
                Text(level.map { "LEVEL \($0)" } ?? "NEW")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.black.opacity(0.18), in: Capsule())
                    .padding(8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .accessibilityLabel(level.map { "Level \($0)" } ?? "New")
            }
            .frame(height: 84)
            .clipped()
            VStack(alignment: .leading, spacing: 4) {
                Text(game.name)
                    .font(Theme.body(17).weight(.bold))
                    .foregroundStyle(.primary)
                Text(game.tagline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.card)
        .clipShape(Theme.shape)
        .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }
}

/// Soft decorative circles drawn inside the view's own bounds. A Canvas, not offset shapes:
/// shapes pushed outside a card stretch its accessibility frame over its neighbours.
struct Bubbles: View {
    /// (x, y) as fractions of the size, radius in points, white opacity.
    let spots: [(x: CGFloat, y: CGFloat, radius: CGFloat, opacity: Double)]

    var body: some View {
        Canvas { ctx, size in
            for s in spots {
                let c = CGPoint(x: s.x * size.width, y: s.y * size.height)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - s.radius, y: c.y - s.radius, width: 2 * s.radius, height: 2 * s.radius)),
                         with: .color(.white.opacity(s.opacity)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
