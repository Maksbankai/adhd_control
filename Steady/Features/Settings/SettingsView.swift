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
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textSecondary)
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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let languages = LanguageStore.shared

    @ViewBuilder
    private var languageChips: some View {
        ForEach(AppLanguage.allCases) { lang in
            ChipButton(title: lang.nativeName, isSelected: languages.language == lang,
                       identifier: "settings.language.\(lang.rawValue)") {
                languages.set(lang)
            }
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .textRole(.secondary)
            .fontWeight(.semibold)
            .foregroundStyle(Color.steady.textSecondary)
            .textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func sectionHeader(verbatim text: String) -> some View {
        Text(verbatim: text)
            .textRole(.secondary)
            .fontWeight(.semibold)
            .foregroundStyle(Color.steady.textSecondary)
            .textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    var body: some View {
        Form {
            Section {
                // Chips instead of a menu picker: one tap, and each option has an identifier.
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: Spacing.s) { languageChips }
                    } else {
                        HStack(spacing: Spacing.s) { languageChips }
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("settings.language")
                .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(verbatim: "Język / Language")
            }

            Section {
                Picker(L10n.tr("settings.describesMe"), selection: $profile.profileKindRaw) {
                    ForEach(ProfileKind.allCases, id: \.self) { kind in
                        Text(kind.title).tag(kind.rawValue)
                    }
                }
                .accessibilityIdentifier("settings.profile")
                .listRowBackground(Color.steady.surfacePrimary)
                Text(L10n.tr("settings.profileNote"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("settings.aboutYou"))
            }

            Section {
                Toggle(L10n.tr("settings.breathingComfortable"), isOn: breathingComfortable)
                    .accessibilityIdentifier("settings.breathingComfortable")
                    .listRowBackground(Color.steady.surfacePrimary)
                Picker(L10n.tr("settings.breathingPace"), selection: $profile.breathingPaceRaw) {
                    ForEach(BreathingPace.allCases, id: \.self) { pace in
                        Text(pace.title).tag(pace.rawValue)
                    }
                }
                .listRowBackground(Color.steady.surfacePrimary)
                Toggle(L10n.tr("settings.sensoryMode"), isOn: $profile.sensoryMode)
                    .accessibilityIdentifier("settings.sensoryMode")
                    .listRowBackground(Color.steady.surfacePrimary)
                Text(L10n.tr("settings.sensoryMode.note"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
                Picker(L10n.tr("settings.defaultLength"), selection: $profile.preferredVariantRaw) {
                    ForEach(DurationVariant.allCases, id: \.self) { v in
                        Text(L10n.f("settings.lengthOption", v.title, v.subtitle)).tag(v.rawValue)
                    }
                }
                .listRowBackground(Color.steady.surfacePrimary)
                Toggle(L10n.tr("settings.autoAdvance"), isOn: $profile.autoAdvance)
                    .listRowBackground(Color.steady.surfacePrimary)
                Text(L10n.tr("settings.autoAdvance.note"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("settings.calmingSteps"))
            }

            Section {
                Toggle(L10n.tr("settings.haptics"), isOn: $profile.hapticsEnabled)
                    .accessibilityIdentifier("settings.haptics")
                    .listRowBackground(Color.steady.surfacePrimary)
                if profile.hapticsEnabled {
                    VStack(alignment: .leading) {
                        Text(L10n.tr("settings.hapticStrength"))
                            .textRole(.body)
                            .foregroundStyle(Color.steady.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Slider(value: $profile.hapticStrength, in: 0.2...1.0)
                            .accessibilityLabel(L10n.tr("settings.hapticStrength"))
                    }
                    .listRowBackground(Color.steady.surfacePrimary)
                    Button(L10n.tr("settings.tryIt")) {
                        env.applyFeedbackSettings(profile)
                        env.haptics.play(.tap)
                    }
                    .listRowBackground(Color.steady.surfacePrimary)
                }
                Toggle(L10n.tr("settings.voice"), isOn: $profile.voiceGuidance)
                    .accessibilityIdentifier("settings.voice")
                    .listRowBackground(Color.steady.surfacePrimary)
                Text(L10n.tr("settings.voice.note"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("settings.hapticsAndVoice"))
            }

            Section {
                NavigationLink {
                    CountryPickerView()
                } label: {
                    HStack {
                        Text(L10n.tr("settings.country"))
                        Spacer()
                        Text(countryName)
                            .foregroundStyle(Color.steady.textSecondary)
                    }
                }
                .accessibilityIdentifier("settings.country")
                .listRowBackground(Color.steady.surfacePrimary)
                NavigationLink(L10n.tr("safety.trustedPeople")) { TrustedContactsView() }
                    .accessibilityIdentifier("settings.contacts")
                    .listRowBackground(Color.steady.surfacePrimary)
                NavigationLink(L10n.tr("safety.myPlan")) { SafetyPlanEditor() }
                    .listRowBackground(Color.steady.surfacePrimary)
                if profile.coldCautionAccepted {
                    Button(L10n.tr("settings.coldCheckAgain")) {
                        profile.coldCautionAccepted = false
                    }
                    .listRowBackground(Color.steady.surfacePrimary)
                }
            } header: {
                sectionHeader(L10n.tr("home.dest.safety"))
            }

            Section {
                Toggle(L10n.tr("settings.storeHistory"), isOn: $profile.storeHistory)
                    .accessibilityIdentifier("settings.storeHistory")
                    .listRowBackground(Color.steady.surfacePrimary)
                Toggle(L10n.tr("settings.journalPrompt"), isOn: $profile.journalPromptEnabled)
                    .listRowBackground(Color.steady.surfacePrimary)
                Toggle(L10n.tr("settings.appLock"), isOn: appLockBinding)
                    .disabled(!lockAvailable && !env.appLock.isEnabled)
                    .accessibilityIdentifier("settings.appLock")
                    .listRowBackground(Color.steady.surfacePrimary)
                if !lockAvailable {
                    Text(L10n.tr("settings.appLock.needsPasscode"))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                }
                Text(L10n.tr("settings.privacy.note"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
                Button(L10n.tr("settings.deleteAll"), role: .destructive) {
                    confirmDelete = true
                }
                .accessibilityIdentifier("settings.deleteAll")
                .listRowBackground(Color.steady.surfacePrimary)
                if let deleteError {
                    Text(deleteError)
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                }
            } header: {
                sectionHeader(L10n.tr("settings.privacy"))
            }

            Section {
                Text(Disclaimer.text)
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
                Text(L10n.f("settings.version", "0.1.0", env.crisisDirectory.dataVersion))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
                // Helps check sideloaded installs: the widget only sees favourites when this group opens.
                Text(L10n.f("settings.widgetGroup", WidgetShared.resolvedAppGroup ?? "—"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
                    .accessibilityIdentifier("settings.widgetGroup")
            } header: {
                sectionHeader(L10n.tr("settings.about"))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .tint(Color.steady.accentStrong)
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
