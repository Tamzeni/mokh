import Foundation

/// Every game in the app. Each entry is defined in its own file under Games/.
enum Catalog {
    static let all: [GameInfo] = [
        // Speed
        .twinCheck, .quickSort, .flashCount, .tapRush, .crossroads,
        // Memory
        .gridRecall, .pathEcho, .backTrack, .pairVault, .ricochet,
        // Attention
        .centerArrow, .oddOne, .holdFire, .tracker, .pourOver,
        // Flexibility
        .inkClash, .ruleFlip, .shapeShift, .oppositeDay,
        // Problem solving
        .sequenceLab, .scaleSense, .spinMatch, .patternGrid,
        // Math
        .sumDrop, .greaterSide, .missingSign, .targetTotal,
    ]

    static func games(in area: Area) -> [GameInfo] { all.filter { $0.area == area } }
    static func game(id: String) -> GameInfo? { all.first { $0.id == id } }
}
