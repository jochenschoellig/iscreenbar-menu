import Foundation

/// The menu's text in the user's language, from `Resources/<language>.lproj/Localizable.strings`.
/// The keys are the American English text, so a missing translation shows English.
func localized(_ key: String.LocalizationValue) -> String {
    String(localized: key, bundle: localizedBundle)
}

/// The table of the user's language. Chosen here from the user's preferred languages, including
/// a language set for this app in System Settings: a library's bundle otherwise follows the
/// language of the main bundle, and the demo, a plain executable, has none.
private let localizedBundle: Bundle = {
    let language = Bundle.preferredLocalizations(from: Bundle.module.localizations,
                                                 forPreferences: Locale.preferredLanguages).first
    return language
        .flatMap { Bundle.module.path(forResource: $0, ofType: "lproj") }
        .flatMap(Bundle.init(path:)) ?? .module
}()

/// Text that the app shows outside the menu, in the user's language.
public enum LampMenuText {
    /// Why Open at Login does not work yet: macOS waits for the user's approval.
    public static var openAtLoginNeedsApproval: String {
        localized("Allow iScreenBar in System Settings › General › Login Items & Extensions.")
    }
}
