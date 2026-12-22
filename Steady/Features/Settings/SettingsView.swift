import SwiftData
import SwiftUI

struct SettingsView: View {
    @Query private var profiles: [UserProfile]

    var body: some View {
        if let profile = profiles.first {
            SettingsForm(profile: profile)
        } else {
            Screen(title: L10n.tr("home.dest.settings")) { Text(L10n.tr("settings.unavailable")).type(.body) }
        }
    }
}

private struct SettingsForm: View {
    @Bindable var profile: UserProfile
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var confirmDelete = false
    @State private var deleteError: String?
    @State private var lockAvailable = false
    private let languages = LanguageStore.shared

    var body: some View {
        Screen(title: L10n.tr("home.dest.settings")) {
            VStack(alignment: .leading, spacing: Space.m) {
                Text(verbatim: "Język / Language").type(.heading).accessibilityAddTraits(.isHeader)
                Flow {
                    ForEach(AppLanguage.allCases) { language in
                        Chip(title: language.nativeName, isSelected: languages.language == language,
                             identifier: "settings.language.\(language.rawValue)") { languages.set(language) }
                    }
                }
            }
            Panel(L10n.tr("settings.calmingSteps"), note: L10n.tr("settings.autoAdvance.note")) {
                SwitchRow(L10n.tr("settings.breathingComfortable"), isOn: breathingComfortable)
                    .accessibilityIdentifier("settings.breathingComfortable")
                ChoiceRow(title: L10n.tr("settings.breathingPace"), selection: $profile.breathingPaceRaw,
                          options: BreathingPace.allCases.map { ($0.rawValue, $0.title) }, id: "settings.breathingPace")
                ChoiceRow(title: L10n.tr("settings.defaultLength"), selection: $profile.preferredVariantRaw,
                          options: DurationVariant.allCases.map {
                              ($0.rawValue, L10n.f("settings.lengthOption", $0.title, $0.subtitle))
                          }, id: "settings.length")
                SwitchRow(L10n.tr("settings.autoAdvance"), isOn: $profile.autoAdvance)
                    .accessibilityIdentifier("settings.autoAdvance")
            }
            Panel(L10n.tr("settings.senses"), note: L10n.tr("settings.sensoryMode.note") + "\n" + L10n.tr("settings.voice.note")) {
                SwitchRow(L10n.tr("settings.sensoryMode"), isOn: $profile.sensoryMode)
                    .accessibilityIdentifier("settings.sensoryMode")
                SwitchRow(L10n.tr("settings.haptics"), isOn: $profile.hapticsEnabled)
                    .accessibilityIdentifier("settings.haptics")
                if profile.hapticsEnabled { hapticStrength }
                SwitchRow(L10n.tr("settings.breathSound"), isOn: $profile.breathSound)
                    .accessibilityIdentifier("settings.breathSound")
                SwitchRow(L10n.tr("settings.voice"), isOn: $profile.voiceGuidance)
                    .accessibilityIdentifier("settings.voice")
            }
            Panel(L10n.tr("settings.aboutYou"), note: L10n.tr("settings.profileNote")) {
                ChoiceRow(title: L10n.tr("settings.describesMe"), selection: $profile.profileKindRaw,
                          options: ProfileKind.allCases.map { ($0.rawValue, $0.title) }, id: "settings.profile")
                NavigationLink { CountryPickerView() } label: {
                    Row(L10n.tr("settings.country"), subtitle: countryName, chevron: true)
                }
                .buttonStyle(PressStyle())
                .accessibilityIdentifier("settings.country")
                if profile.coldCautionAccepted {
                    Button { profile.coldCautionAccepted = false } label: { Row(L10n.tr("settings.coldCheckAgain")) }
                        .buttonStyle(PressStyle())
                }
            }
            Panel(L10n.tr("settings.privacy"), note: privacyNote) {
                SwitchRow(L10n.tr("settings.storeHistory"), isOn: $profile.storeHistory)
                    .accessibilityIdentifier("settings.storeHistory")
                SwitchRow(L10n.tr("settings.journalPrompt"), isOn: $profile.journalPromptEnabled)
                    .accessibilityIdentifier("settings.journalPrompt")
                SwitchRow(L10n.tr("settings.appLock"), isOn: Binding(get: { env.appLock.isEnabled },
                                                                     set: { env.appLock.setEnabled($0) }))
                    .disabled(!lockAvailable && !env.appLock.isEnabled)
                    .accessibilityIdentifier("settings.appLock")
                Button { confirmDelete = true } label: { Row(L10n.tr("settings.deleteAll")) }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("settings.deleteAll")
            }
            if let deleteError { Text(deleteError).type(.body) }
            VStack(alignment: .leading, spacing: Space.m) {
                Text(L10n.tr("settings.about")).type(.heading).accessibilityAddTraits(.isHeader)
                Text(Disclaimer.text).type(.body).fixedSize(horizontal: false, vertical: true)
                Note(L10n.f("settings.version", version, env.crisisDirectory.dataVersion))
                // Credits stay untranslated: proper names and licences.
                Note("Solar Icon Set by 480 Design, CC BY 4.0\nChillax by Indian Type Foundry · Nunito, SIL OFL")
            }
        }
        .onAppear { lockAvailable = env.appLock.isAvailable }
        .onDisappear {
            try? context.save()
            env.applyFeedbackSettings(profile)
        }
        .alert(L10n.tr("settings.deleteAll.title"), isPresented: $confirmDelete) {
            Button(L10n.tr("common.delete"), role: .destructive, action: deleteAll)
                .accessibilityIdentifier("settings.deleteAll.confirm")
            Button(L10n.tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(L10n.tr("settings.deleteAll.message"))
        }
    }

    private var hapticStrength: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(L10n.tr("settings.hapticStrength")).type(.row).accessibilityHidden(true)
            Slider(value: $profile.hapticStrength, in: 0.2...1.0) { editing in
                // Letting go of the slider plays the new strength.
                guard !editing else { return }
                env.applyFeedbackSettings(profile)
                env.haptics.play(.tap)
            }
            .tint(Color.lab.ink)
            .accessibilityLabel(L10n.tr("settings.hapticStrength"))
        }
        .padding(.horizontal, Space.l)
        .padding(.vertical, Space.m)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private var privacyNote: String {
        lockAvailable ? L10n.tr("settings.privacy.note")
            : L10n.tr("settings.appLock.needsPasscode") + "\n" + L10n.tr("settings.privacy.note")
    }

    private var breathingComfortable: Binding<Bool> {
        Binding(get: { profile.breathingComfort != .avoid }, set: { profile.breathingComfort = $0 ? .neutral : .avoid })
    }

    private var countryName: String {
        profile.regionOverride.map { L10n.regionName($0) } ?? L10n.tr("settings.country.automatic")
    }

    private func deleteAll() {
        do {
            try env.deleteAllData()
            deleteError = nil
        } catch {
            deleteError = L10n.tr("settings.deleteAll.error")
        }
    }
}
