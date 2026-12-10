import SwiftData
import SwiftUI

struct SettingsView: View {
    @Query private var profiles: [UserProfile]

    var body: some View {
        Group {
            if let profile = profiles.first {
                SettingsForm(profile: profile)
            } else {
                Text(L10n.tr("settings.unavailable"))
            }
        }
        .navigationTitle(L10n.tr("home.dest.settings"))
        .navigationBarTitleDisplayMode(.inline)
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
        Form {
            Section {
                // Chips instead of a menu picker: one tap, and each option has an identifier.
                HStack(spacing: Spacing.s) {
                    ForEach(AppLanguage.allCases) { lang in
                        ChipButton(title: lang.nativeName, isSelected: languages.language == lang,
                                   identifier: "settings.language.\(lang.rawValue)") {
                            languages.set(lang)
                        }
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("settings.language")
            } header: {
                // Bilingual on purpose, so it can be found in either language.
                Text(verbatim: "Język / Language")
            }

            Section {
                Picker(L10n.tr("settings.describesMe"), selection: $profile.profileKindRaw) {
                    ForEach(ProfileKind.allCases, id: \.self) { kind in
                        Text(kind.title).tag(kind.rawValue)
                    }
                }
                .accessibilityIdentifier("settings.profile")
                Text(L10n.tr("settings.profileNote"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text(L10n.tr("settings.aboutYou"))
            }

            Section {
                Toggle(L10n.tr("settings.breathingComfortable"), isOn: breathingComfortable)
                    .accessibilityIdentifier("settings.breathingComfortable")
                Picker(L10n.tr("settings.breathingPace"), selection: $profile.breathingPaceRaw) {
                    ForEach(BreathingPace.allCases, id: \.self) { pace in
                        Text(pace.title).tag(pace.rawValue)
                    }
                }
                Toggle(L10n.tr("settings.sensoryMode"), isOn: $profile.sensoryMode)
                    .accessibilityIdentifier("settings.sensoryMode")
                Text(L10n.tr("settings.sensoryMode.note"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                Picker(L10n.tr("settings.defaultLength"), selection: $profile.preferredVariantRaw) {
                    ForEach(DurationVariant.allCases, id: \.self) { v in
                        Text(L10n.f("settings.lengthOption", v.title, v.subtitle)).tag(v.rawValue)
                    }
                }
                Toggle(L10n.tr("settings.autoAdvance"), isOn: $profile.autoAdvance)
                Text(L10n.tr("settings.autoAdvance.note"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text(L10n.tr("settings.calmingSteps"))
            }

            Section {
                Toggle(L10n.tr("settings.haptics"), isOn: $profile.hapticsEnabled)
                    .accessibilityIdentifier("settings.haptics")
                if profile.hapticsEnabled {
                    VStack(alignment: .leading) {
                        Text(L10n.tr("settings.hapticStrength"))
                        Slider(value: $profile.hapticStrength, in: 0.2...1.0)
                            .accessibilityLabel(L10n.tr("settings.hapticStrength"))
                    }
                    Button(L10n.tr("settings.tryIt")) {
                        env.applyFeedbackSettings(profile)
                        env.haptics.play(.tap)
                    }
                }
                Toggle(L10n.tr("settings.voice"), isOn: $profile.voiceGuidance)
                    .accessibilityIdentifier("settings.voice")
                Text(L10n.tr("settings.voice.note"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text(L10n.tr("settings.hapticsAndVoice"))
            }

            Section {
                NavigationLink {
                    CountryPickerView()
                } label: {
                    HStack {
                        Text(L10n.tr("settings.country"))
                        Spacer()
                        Text(countryName)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                .accessibilityIdentifier("settings.country")
                NavigationLink(L10n.tr("safety.trustedPeople")) { TrustedContactsView() }
                    .accessibilityIdentifier("settings.contacts")
                NavigationLink(L10n.tr("safety.myPlan")) { SafetyPlanEditor() }
                if profile.coldCautionAccepted {
                    Button(L10n.tr("settings.coldCheckAgain")) {
                        profile.coldCautionAccepted = false
                    }
                }
            } header: {
                Text(L10n.tr("home.dest.safety"))
            }

            Section {
                Toggle(L10n.tr("settings.storeHistory"), isOn: $profile.storeHistory)
                    .accessibilityIdentifier("settings.storeHistory")
                Toggle(L10n.tr("settings.journalPrompt"), isOn: $profile.journalPromptEnabled)
                Toggle(L10n.tr("settings.appLock"), isOn: appLockBinding)
                    .disabled(!lockAvailable && !env.appLock.isEnabled)
                    .accessibilityIdentifier("settings.appLock")
                if !lockAvailable {
                    Text(L10n.tr("settings.appLock.needsPasscode"))
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                Text(L10n.tr("settings.privacy.note"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                Button(L10n.tr("settings.deleteAll"), role: .destructive) {
                    confirmDelete = true
                }
                .accessibilityIdentifier("settings.deleteAll")
                if let deleteError {
                    Text(deleteError)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            } header: {
                Text(L10n.tr("settings.privacy"))
            }

            Section {
                Text(Disclaimer.text)
                    .font(.footnote)
                Text(L10n.f("settings.version", "0.1.0", env.crisisDirectory.dataVersion))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text(L10n.tr("settings.about"))
            }
        }
        .onAppear { lockAvailable = env.appLock.isAvailable }
        .onDisappear {
            try? context.save()
            env.applyFeedbackSettings(profile)
        }
        .alert(L10n.tr("settings.deleteAll.title"), isPresented: $confirmDelete) {
            Button(L10n.tr("common.delete"), role: .destructive) { deleteAll() }
                .accessibilityIdentifier("settings.deleteAll.confirm")
            Button(L10n.tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(L10n.tr("settings.deleteAll.message"))
        }
    }

    private var breathingComfortable: Binding<Bool> {
        Binding(get: { profile.breathingComfort != .avoid },
                set: { profile.breathingComfort = $0 ? .neutral : .avoid })
    }

    private var appLockBinding: Binding<Bool> {
        Binding(get: { env.appLock.isEnabled },
                set: { env.appLock.setEnabled($0) })
    }

    private var countryName: String {
        guard let code = profile.regionOverride else { return L10n.tr("settings.country.automatic") }
        return L10n.regionName(code)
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
