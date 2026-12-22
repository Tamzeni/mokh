import Foundation

extension Locale {
    /// The player's own locale, but always with the digits 0-9. Boards, keypads and sums draw 0-9 in every
    /// language, so a score or level written in other numerals (Arabic, Bengali, Marathi) would not match them.
    static let mokh: Locale = {
        var parts = Locale.Components(locale: .current)
        parts.numberingSystem = Locale.NumberingSystem("latn")
        return Locale(components: parts)
    }()
}

extension String {
    /// Every `String(localized: "...")` in the app lands here, so its numbers use `Locale.mokh`.
    init(localized key: String.LocalizationValue) {
        self.init(localized: key, table: nil, bundle: nil, locale: .mokh, comment: nil)
    }
}
