import Foundation
import Observation

/// In-app language. Polish is the default whatever the device language is;
/// English is an option in Settings ("Język / Language").
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case pl, en

    static let defaultsKey = "appLanguage"
    static let `default`: AppLanguage = .pl

    var id: String { rawValue }

    /// Locale for formatting (dates, numbers, country names) and SwiftUI's environment.
    var locale: Locale { Locale(identifier: self == .pl ? "pl_PL" : "en_US") }

    /// BCP 47 code for AVSpeechSynthesisVoice.
    var speechLanguage: String { self == .pl ? "pl-PL" : "en-US" }

    /// Shown in the language picker in its own language.
    var nativeName: String { self == .pl ? "Polski" : "English" }

    /// The language the app is showing now.
    static var current: AppLanguage { LanguageStore.shared.language }
}

/// Holds the chosen language. Observable, so every SwiftUI body that resolves a string
/// through L10n re-renders when the language changes; no relaunch needed.
/// Stored in UserDefaults under "appLanguage". A `-appLanguage en` launch argument
/// overrides it through the UserDefaults argument domain (used by UI tests).
@Observable
final class LanguageStore {
    static let shared = LanguageStore()

    private(set) var language: AppLanguage
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = Self.stored(in: defaults)
    }

    static func stored(in defaults: UserDefaults) -> AppLanguage {
        defaults.string(forKey: AppLanguage.defaultsKey).flatMap(AppLanguage.init(rawValue:)) ?? .default
    }

    func set(_ newValue: AppLanguage) {
        defaults.set(newValue.rawValue, forKey: AppLanguage.defaultsKey)
        if language != newValue { language = newValue }
    }

    /// Re-reads UserDefaults (after a reset, or when a UI test clears the stored choice).
    func reload() {
        let value = Self.stored(in: defaults)
        if language != value { language = value }
    }
}

/// Single entry point for user-facing text. Looks the key up in the chosen language's
/// .lproj (compiled from Resources/Localizable.xcstrings), then in English, then
/// returns the supplied default or the key itself.
enum L10n {
    private final class BundleToken {}

    private static let appBundle = Bundle(for: BundleToken.self)

    private static let bundles: [AppLanguage: Bundle] = {
        var result: [AppLanguage: Bundle] = [:]
        for lang in AppLanguage.allCases {
            if let path = appBundle.path(forResource: lang.rawValue, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                result[lang] = bundle
            }
        }
        return result
    }()

    private static let missing = "\u{1}__missing__"

    /// True when the language's compiled strings exist in the app bundle.
    static func hasBundle(for lang: AppLanguage) -> Bool { bundles[lang] != nil }

    /// Raw lookup in one language; nil when the key is not there.
    static func lookup(_ key: String, _ lang: AppLanguage) -> String? {
        guard let bundle = bundles[lang] else { return nil }
        let value = bundle.localizedString(forKey: key, value: missing, table: "Localizable")
        return value == missing ? nil : value
    }

    static func tr(_ key: String, _ lang: AppLanguage? = nil, default fallback: String? = nil) -> String {
        let lang = lang ?? AppLanguage.current
        if let value = lookup(key, lang) { return value }
        if lang != .en, let value = lookup(key, .en) { return value }
        if let fallback { return fallback }
        let value = appBundle.localizedString(forKey: key, value: missing, table: "Localizable")
        return value == missing ? key : value
    }

    /// Format with %@ / %1$@ placeholders. Arguments are strings so specifiers stay uniform.
    static func f(_ key: String, _ args: String..., lang: AppLanguage? = nil) -> String {
        format(key, args, lang: lang)
    }

    static func format(_ key: String, _ args: [String], lang: AppLanguage? = nil) -> String {
        let lang = lang ?? AppLanguage.current
        return String(format: tr(key, lang), locale: lang.locale, arguments: args.map { $0 as CVarArg })
    }

    /// Plural forms: keys "<base>.one", "<base>.few", "<base>.many" (English uses the same
    /// text for few and many). The count is the first %@ argument.
    static func plural(_ base: String, _ count: Int, _ more: String..., lang: AppLanguage? = nil) -> String {
        let lang = lang ?? AppLanguage.current
        let key = "\(base).\(pluralCategory(count, lang))"
        return format(key, ["\(count)"] + more, lang: lang)
    }

    static func pluralCategory(_ n: Int, _ lang: AppLanguage) -> String {
        switch lang {
        case .en:
            return n == 1 ? "one" : "many"
        case .pl:
            if n == 1 { return "one" }
            let mod10 = n % 10, mod100 = n % 100
            if (2...4).contains(mod10) && !(12...14).contains(mod100) { return "few" }
            return "many"
        }
    }

    /// Country name in the app language.
    static func regionName(_ code: String, _ lang: AppLanguage? = nil) -> String {
        (lang ?? AppLanguage.current).locale.localizedString(forRegionCode: code) ?? code
    }
}
