import Testing
import Foundation
@testable import Mokh

struct LocalizationTests {
    /// The value types of a format in argument order: "%2$@ %1$lld" and "%lld %@" both give ["lld", "@"].
    /// "%%" is a percent sign, not an argument.
    private func arguments(_ s: String) -> [String] {
        var next = 0, found: [Int: String] = [:]
        for m in s.replacingOccurrences(of: "%%", with: "").matches(of: /%(?:(\d+)\$)?(lld|@|d|f)/) {
            next += 1
            found[m.1.flatMap { Int($0) } ?? next] = String(m.2)
        }
        return found.sorted { $0.key < $1.key }.map(\.value)
    }

    private func table(_ language: String) throws -> [String: String] {
        let url = try #require(Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language))
        return try #require(NSDictionary(contentsOf: url) as? [String: String])
    }

    @Test func placeholderReader() {
        #expect(arguments("%2$@ %1$lld") == arguments("%lld %@"))
        #expect(arguments("%lld%% of %@") == ["lld", "@"])
        #expect(arguments("%@") != arguments("%lld"))
    }

    /// A missing text would show in English; a wrong placeholder would show garbage or crash.
    @Test func everyLanguageHasEveryText() throws {
        let languages = Bundle.main.localizations.filter { $0 != "en" && $0 != "Base" }
        #expect(languages.count == 46)
        let keys = Set(try table("ar").keys)
        #expect(keys.count > 500)
        for language in languages {
            let texts = try table(language)
            #expect(Set(texts.keys) == keys, "\(language) has other texts")
            for (key, value) in texts where !value.isEmpty {
                #expect(arguments(value) == arguments(key), "\(language): \(key)")
            }
            #expect(!texts.values.contains(""), "\(language) has an empty text")
        }
    }

    @Test func digitsMatchTheBoards() {
        #expect(1234.formatted(.number.locale(.mokh)).contains("234"))
        #expect(Locale.mokh.numberingSystem.identifier == "latn")
    }
}
