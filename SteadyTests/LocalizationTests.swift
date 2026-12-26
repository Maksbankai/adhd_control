import AVFoundation
import Foundation
import Testing
@testable import Steady

/// Polish is the default language, English is optional, and both are complete.
/// Every lookup passes an explicit language, so these tests never touch the shared store.
@Suite("Localization")
struct LocalizationTests {

    /// Compiled String Catalog for one language (Steady.app/<lang>.lproj/Localizable.strings).
    private func compiled(_ lang: AppLanguage) -> [String: String] {
        guard let path = Bundle.main.path(forResource: "Localizable", ofType: "strings",
                                          inDirectory: nil, forLocalization: lang.rawValue),
              let dict = NSDictionary(contentsOfFile: path) as? [String: String] else { return [:] }
        return dict
    }

    @Test func bothLanguagesAreCompiledIntoTheApp() {
        #expect(L10n.hasBundle(for: .pl), "pl.lproj missing from the app bundle")
        #expect(L10n.hasBundle(for: .en), "en.lproj missing from the app bundle")
    }

    @Test func everyKeyHasNonEmptyPolishAndEnglish() {
        let pl = compiled(.pl)
        let en = compiled(.en)
        #expect(pl.count > 600, "only \(pl.count) Polish strings")
        #expect(Set(pl.keys) == Set(en.keys), "key sets differ: \(Set(pl.keys).symmetricDifference(en.keys).sorted())")
        for (key, value) in pl {
            #expect(!value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "empty pl value for \(key)")
            #expect(!(en[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "empty en value for \(key)")
        }
    }

    @Test func sourceCatalogHasPolishAndEnglishForEveryKey() throws {
        // The simulator can read the source tree; this checks the .xcstrings JSON itself.
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Steady/Resources/Localizable.xcstrings")
        guard let data = try? Data(contentsOf: url) else {
            // Not reachable (e.g. tests run on a device): the compiled check above still covers it.
            #expect(compiled(.pl).count > 600)
            return
        }
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(root["sourceLanguage"] as? String == "en")
        let strings = try #require(root["strings"] as? [String: [String: Any]])
        #expect(strings.count > 600)
        for (key, entry) in strings {
            let locs = entry["localizations"] as? [String: [String: Any]] ?? [:]
            for lang in ["en", "pl"] {
                let unit = locs[lang]?["stringUnit"] as? [String: Any]
                let value = unit?["value"] as? String ?? ""
                #expect(!value.trimmingCharacters(in: .whitespaces).isEmpty, "\(key) has no \(lang) value")
                #expect(unit?["state"] as? String == "translated", "\(key) \(lang) not translated")
            }
        }
        #expect(Set(strings.keys) == Set(compiled(.pl).keys), "compiled catalog is out of date")
    }

    @Test func placeholdersMatchBetweenLanguages() {
        let pl = compiled(.pl)
        let en = compiled(.en)
        func specifiers(_ s: String) -> [String] {
            let regex = try? NSRegularExpression(pattern: "%(\\d+\\$)?@")
            let range = NSRange(s.startIndex..., in: s)
            return (regex?.matches(in: s, range: range) ?? []).map { (s as NSString).substring(with: $0.range) }.sorted()
        }
        for (key, value) in pl {
            #expect(specifiers(value) == specifiers(en[key] ?? ""), "placeholders differ for \(key)")
        }
    }

    /// The activities do not send anyone to a doctor and never speak as if something was wrong with the person's head.
    /// Help stays where it belongs: SOS, the safety plan and the note on Start.
    @Test func theActivitiesNeitherLectureNorSendToADoctor() {
        let unwanted: [AppLanguage: [String]] = [
            .pl: ["lekarz", "specjalist", "psycholog", "psychiatr", "terapeut", "mówiła głowa", "dopisała głowa", "zgadywane"],
            .en: ["doctor", "specialist", "therapist", "psycholog", "psychiatr", "your head said", "my head added"],
        ]
        for (language, words) in unwanted {
            for (key, value) in compiled(language) where key.hasPrefix("mini.") {
                for word in words { #expect(!value.lowercased().contains(word), "\(key): \(value)") }
            }
        }
    }

    @Test func defaultLanguageIsPolish() throws {
        #expect(AppLanguage.default == .pl)
        let defaults = try #require(UserDefaults(suiteName: "l10n-test-\(UUID().uuidString)"))
        let store = LanguageStore(defaults: defaults)
        #expect(store.language == .pl)
    }

    @Test func switchingToEnglishIsStoredAndReturnsEnglish() throws {
        let suite = "l10n-test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let store = LanguageStore(defaults: defaults)
        store.set(.en)
        #expect(store.language == .en)
        #expect(defaults.string(forKey: AppLanguage.defaultsKey) == "en")
        #expect(LanguageStore(defaults: defaults).language == .en, "choice not persisted")
        store.set(.pl)
        #expect(LanguageStore(defaults: defaults).language == .pl)
        defaults.removePersistentDomain(forName: suite)
    }

    @Test func sampleKeysResolvePerLanguage() {
        let samples: [(key: String, en: String, pl: String)] = [
            ("home.emergency.label", "I need to calm down", "Muszę się uspokoić"),
            ("danger.question", "Are you or anyone else in danger right now?",
             "Czy tobie lub komuś innemu grozi teraz niebezpieczeństwo?"),
            ("danger.button", "I'm in danger", "Potrzebuję pilnej pomocy"),
            ("crisis.title", "Get help now", "Pomoc teraz"),
            ("home.dest.settings", "Settings", "Ustawienia"),
            ("breath.in", "Breathe in", "Wdech")
        ]
        for sample in samples {
            #expect(L10n.tr(sample.key, .en) == sample.en)
            #expect(L10n.tr(sample.key, .pl) == sample.pl)
            #expect(L10n.tr(sample.key, .en) != L10n.tr(sample.key, .pl))
        }
    }

    @Test func formatAndPluralsFollowTheLanguage() {
        #expect(L10n.f("progress.step", "2", "5", lang: .en) == "Step 2 of 5")
        #expect(L10n.f("progress.step", "2", "5", lang: .pl) == "Krok 2 z 5")
        #expect(L10n.plural("library.count", 1, lang: .en) == "1 exercise")
        #expect(L10n.plural("library.count", 3, lang: .en) == "3 exercises")
        #expect(L10n.plural("library.count", 1, lang: .pl) == "1 ćwiczenie")
        #expect(L10n.plural("library.count", 3, lang: .pl) == "3 ćwiczenia")
        #expect(L10n.plural("library.count", 26, lang: .pl) == "26 ćwiczeń")
        for (n, category) in [(1, "one"), (2, "few"), (4, "few"), (5, "many"), (12, "many"),
                              (14, "many"), (22, "few"), (25, "many"), (112, "many"), (0, "many")] {
            #expect(L10n.pluralCategory(n, .pl) == category, "pl \(n)")
        }
        #expect(L10n.pluralCategory(1, .en) == "one")
        #expect(L10n.pluralCategory(2, .en) == "many")
    }

    @Test func missingKeyFallsBack() {
        #expect(L10n.tr("no.such.key", .pl) == "no.such.key")
        #expect(L10n.tr("no.such.key", .pl, default: "Fallback") == "Fallback")
    }

    @Test func exerciseCatalogueIsTranslatedAndMatchesTheSource() {
        for ex in ExerciseCatalog.all {
            let id = ex.id.rawValue
            #expect(L10n.lookup("\(ex.key).name", .en) == ex.sourceName, "\(id) name out of sync")
            #expect(L10n.lookup("\(ex.key).purpose", .en) == ex.sourcePurpose, "\(id) purpose out of sync")
            #expect(L10n.lookup("\(ex.key).note", .en) == ex.sourceEvidenceNote, "\(id) note out of sync")
            for (i, warning) in ex.sourceWarnings.enumerated() {
                #expect(L10n.lookup("\(ex.key).warning.\(i)", .en) == warning, "\(id) warning \(i) out of sync")
            }
            for (i, step) in ex.steps.enumerated() {
                #expect(step.key == "\(ex.key).step.\(i)")
                #expect(L10n.lookup("\(ex.key).step.\(i)", .en) == step.sourceText, "\(id) step \(i) out of sync")
            }
            for line in ex.allCopy(.pl) {
                #expect(!line.isEmpty)
            }
            #expect(ex.name(.pl) != ex.name(.en), "\(id) has no Polish name")
            #expect(ex.allCopy(.pl).count == ex.allCopy(.en).count)
        }
    }

    @Test func polishCopyAvoidsJudgementalWords() {
        // UX spec 7.2: never imply the person is irrational, dramatic or overreacting;
        // no "you should", "just/simply", no "calm down" as an order.
        let banned = ["irracjonaln", "dramatyz", "przesadz", "histery", "po prostu", "powinieneś",
                      "powinnaś", "uspokój się", "weź się w garść", "nienormaln", "zepsut"]
        for (key, value) in compiled(.pl) {
            let lower = value.lowercased()
            for word in banned {
                #expect(!lower.contains(word), "\(key) contains \"\(word)\"")
            }
        }
    }

    @Test func crisisDataHasPolishLabelsAndKeepsNumbers() throws {
        let directory = try CrisisDirectory.loadBundled(Bundle.main)
        let pl = try #require(directory.countries.first { $0.region == "PL" })
        #expect(pl.emergency.first?.number == "112")
        #expect(pl.emergency.first?.displayLabel(.pl) == "Numer alarmowy")
        #expect(pl.emergency.first?.displayLabel(.en) == "Emergency")
        let calls = pl.lines.compactMap(\.call)
        #expect(calls.contains("116 123"))
        #expect(calls.contains("800 70 2222"))
        for line in pl.lines {
            #expect(line.namePl != nil, "\(line.name) has no Polish description")
            #expect(line.displayName(.en) == line.name)
        }
        for country in directory.countries {
            for number in country.emergency { #expect(number.labelPl != nil, "\(country.region) \(number.label)") }
            for line in country.lines where line.note != nil {
                #expect(line.notePl != nil, "\(country.region) \(line.name) note")
            }
        }
        #expect(directory.fallback.notePl != nil)
        let info = CrisisResolver(directory: directory).resolve(regionOverride: "ZZ", regionCode: nil)
        #expect(info.displayNote(.pl)?.contains("112") == true)
    }

    @MainActor
    @Test func understandWordsHaveStableIdentifiersAndRecordEnglish() {
        #expect(UnderstandView.words.contains("angry"))
        #expect(UnderstandView.words.contains("hurt"))
        #expect(UnderstandView.word("angry", .en) == "Angry")
        #expect(UnderstandView.word("angry", .pl) == "Złość")
    }

    @MainActor
    @Test func speechVoiceMatchesTheLanguageWhenInstalled() {
        for lang in AppLanguage.allCases {
            if let voice = SpeechGuide.voice(for: lang) {
                #expect(voice.language.hasPrefix(lang.rawValue), "\(lang) got \(voice.language)")
            }
        }
        #expect(AppLanguage.pl.speechLanguage == "pl-PL")
        #expect(AppLanguage.en.speechLanguage == "en-US")
    }
}
