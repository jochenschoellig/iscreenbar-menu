import Foundation
import Testing
@testable import LampMenuUI

/// Every language has every text of the menu, with the same placeholders as the English text.
@Suite struct LocalizationTests {
    static let languages = ["en", "de", "fr", "es", "pt"]

    static func table(_ language: String) throws -> [String: String] {
        let url = try #require(Bundle.module.url(forResource: "Localizable", withExtension: "strings",
                                                 subdirectory: nil, localization: language))
        return try #require(NSDictionary(contentsOf: url) as? [String: String])
    }

    /// The format placeholders in a text, such as `%lld`.
    static func placeholders(_ text: String) -> [String] {
        text.matches(of: /%(?:\d+\$)?[a-z@]+/).map { String($0.output) }
    }

    @Test func theBundleOffersEveryLanguage() {
        #expect(Set(Bundle.module.localizations).isSuperset(of: Self.languages))
    }

    @Test(arguments: languages)
    func everyTextIsTranslated(_ language: String) throws {
        let english = try Self.table("en")
        let translated = try Self.table(language)
        #expect(Set(translated.keys) == Set(english.keys))
        for (key, value) in translated {
            #expect(!value.isEmpty, "\(language): \(key)")
            #expect(Self.placeholders(value) == Self.placeholders(key), "\(language): \(key)")
        }
    }

    @Test func englishTextsAreTheirKeys() throws {
        for (key, value) in try Self.table("en") {
            #expect(value == key)
        }
    }

    @Test func minutesAreFormatted() {
        #expect(localized("\(5) min").contains("5"))
    }
}
