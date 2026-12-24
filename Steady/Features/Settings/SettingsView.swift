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
        .editorialScreen(title: L10n.tr("home.dest.settings"))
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
    @Environment(\.openURL) private var openURL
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

    // MARK: Editorial building blocks

    private func note(_ text: String) -> some View {
        Text(text)
            .textRole(.metadata)
            .foregroundStyle(Color.steady.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.s)
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: HitTarget.minimum)
        .padding(.vertical, Spacing.xs)
    }

    /// Title on the left, control on the trailing side; stacks on accessibility text sizes.
    @ViewBuilder
    private func inlineRow<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        let label = Text(title)
            .textRole(.body)
            .foregroundStyle(Color.steady.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                label
                control()
            }
            .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
            .padding(.vertical, Spacing.xs)
        } else {
            HStack(spacing: Spacing.s) {
                label
                Spacer(minLength: Spacing.s)
                control()
            }
            .frame(minHeight: HitTarget.minimum)
            .padding(.vertical, Spacing.xs)
        }
    }

    private func menuPicker<Value: Hashable, Options: View>(_ title: String, selection: Binding<Value>,
                                                            @ViewBuilder options: () -> Options) -> some View {
        inlineRow(title) {
            Picker(title, selection: selection) { options() }
                .labelsHidden()
                .pickerStyle(.menu)
                .tint(Color.steady.accentStrong)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: L10n.tr("home.dest.settings"))

                languageSection
                profileSection
                calmingSection
                feedbackSection
                safetySection
                reminderSection
                privacySection
                aboutSection
            }
            .padding(.horizontal, Spacing.margin)
        }
        .tint(Color.steady.accentStrong)
        .onAppear { lockAvailable = env.appLock.isAvailable }
        .task { await env.reminders.refreshPermission() }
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

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: "Język / Language")
            // Chips instead of a menu picker: one tap, and each option has an identifier.
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Spacing.s) { languageChips }
                } else {
                    HStack(spacing: Spacing.s) { languageChips }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.s)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("settings.language")
            EditorialDivider()
        }
    }

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("settings.aboutYou"))
            menuPicker(L10n.tr("settings.describesMe"), selection: $profile.profileKindRaw) {
                ForEach(ProfileKind.allCases, id: \.self) { kind in
                    Text(kind.title).tag(kind.rawValue)
                }
            }
            .accessibilityIdentifier("settings.profile")
            note(L10n.tr("settings.profileNote"))
            EditorialDivider()
        }
    }

    private var calmingSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("settings.calmingSteps"))
            toggleRow(L10n.tr("settings.breathingComfortable"), isOn: breathingComfortable)
                .accessibilityIdentifier("settings.breathingComfortable")
            EditorialDivider()
            menuPicker(L10n.tr("settings.breathingPace"), selection: $profile.breathingPaceRaw) {
                ForEach(BreathingPace.allCases, id: \.self) { pace in
                    Text(pace.title).tag(pace.rawValue)
                }
            }
            EditorialDivider()
            toggleRow(L10n.tr("settings.sensoryMode"), isOn: $profile.sensoryMode)
                .accessibilityIdentifier("settings.sensoryMode")
            note(L10n.tr("settings.sensoryMode.note"))
            EditorialDivider()
            menuPicker(L10n.tr("settings.defaultLength"), selection: $profile.preferredVariantRaw) {
                ForEach(DurationVariant.allCases, id: \.self) { v in
                    Text(L10n.f("settings.lengthOption", v.title, v.subtitle)).tag(v.rawValue)
                }
            }
            EditorialDivider()
            toggleRow(L10n.tr("settings.autoAdvance"), isOn: $profile.autoAdvance)
            note(L10n.tr("settings.autoAdvance.note"))
            EditorialDivider()
        }
    }

    private var feedbackSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("settings.hapticsAndVoice"))
            toggleRow(L10n.tr("settings.haptics"), isOn: $profile.hapticsEnabled)
                .accessibilityIdentifier("settings.haptics")
            EditorialDivider()
            if profile.hapticsEnabled {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(L10n.tr("settings.hapticStrength"))
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Slider(value: $profile.hapticStrength, in: 0.2...1.0)
                        .accessibilityLabel(L10n.tr("settings.hapticStrength"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Spacing.s)
                EditorialDivider()
                Button(L10n.tr("settings.tryIt")) {
                    env.applyFeedbackSettings(profile)
                    env.haptics.play(.tap)
                }
                .buttonStyle(PillButtonStyle(kind: .ghost))
                .frame(minHeight: HitTarget.minimum)
                .padding(.vertical, Spacing.xs)
                EditorialDivider()
            }
            toggleRow(L10n.tr("settings.voice"), isOn: $profile.voiceGuidance)
                .accessibilityIdentifier("settings.voice")
            note(L10n.tr("settings.voice.note"))
            EditorialDivider()
        }
    }

    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("home.dest.safety"))
            NavigationLink {
                CountryPickerView()
            } label: {
                EditorialRow(title: L10n.tr("settings.country"), meta: countryName, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.country")
            EditorialDivider()
            NavigationLink {
                TrustedContactsView()
            } label: {
                EditorialRow(title: L10n.tr("safety.trustedPeople"), showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.contacts")
            EditorialDivider()
            NavigationLink {
                SafetyPlanEditor()
            } label: {
                EditorialRow(title: L10n.tr("safety.myPlan"), showsChevron: true)
            }
            .buttonStyle(.plain)
            EditorialDivider()
            if profile.coldCautionAccepted {
                Button {
                    profile.coldCautionAccepted = false
                } label: {
                    EditorialRow(title: L10n.tr("settings.coldCheckAgain"))
                }
                .buttonStyle(.plain)
                EditorialDivider()
            }
            if profile.skipsFoodQuestions {
                Button {
                    profile.skipsFoodQuestions = false
                } label: {
                    EditorialRow(title: L10n.tr("settings.foodQuestionsAgain"))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings.foodQuestionsAgain")
                EditorialDivider()
            }
        }
    }

    /// Only things the person asked to come back to. The switch adds the activity's name, never their words.
    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("settings.reminders"))
            toggleRow(L10n.tr("settings.reminders.name"), isOn: $profile.reminderShowsName)
                .accessibilityIdentifier("settings.reminders.name")
                .onChange(of: profile.reminderShowsName) { _, _ in env.reminders.sync(context) }
            note(L10n.tr("settings.reminders.note"))
            if env.reminders.permission == .denied {
                note(L10n.tr("settings.reminders.off"))
                Button(L10n.tr("settings.reminders.open")) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
                .buttonStyle(TertiaryButtonStyle())
                .accessibilityIdentifier("settings.reminders.open")
            }
            EditorialDivider()
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("settings.privacy"))
            toggleRow(L10n.tr("settings.storeHistory"), isOn: $profile.storeHistory)
                .accessibilityIdentifier("settings.storeHistory")
            EditorialDivider()
            toggleRow(L10n.tr("settings.journalPrompt"), isOn: $profile.journalPromptEnabled)
            EditorialDivider()
            toggleRow(L10n.tr("settings.appLock"), isOn: appLockBinding)
                .disabled(!lockAvailable && !env.appLock.isEnabled)
                .accessibilityIdentifier("settings.appLock")
            if !lockAvailable {
                note(L10n.tr("settings.appLock.needsPasscode"))
            }
            EditorialDivider()
            note(L10n.tr("settings.privacy.note"))
            Button(L10n.tr("settings.deleteAll"), role: .destructive) {
                confirmDelete = true
            }
            .buttonStyle(PillButtonStyle(kind: .danger))
            .accessibilityIdentifier("settings.deleteAll")
            .padding(.vertical, Spacing.s)
            if let deleteError {
                note(deleteError)
            }
            EditorialDivider()
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("settings.about"))
            Text(Disclaimer.text)
                .textRole(.secondary)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Spacing.s)
            EditorialDivider()
            Text(L10n.f("settings.version", "0.1.0", env.crisisDirectory.dataVersion))
                .textRole(.metadata)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Spacing.s)
            // Helps check sideloaded installs: the widget only sees favourites when this group opens.
            Text(L10n.f("settings.widgetGroup", WidgetShared.resolvedAppGroup ?? "—"))
                .textRole(.metadata)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Spacing.xs)
                .accessibilityIdentifier("settings.widgetGroup")
            // Credits (plain strings on purpose, they are proper names and licences).
            Text(verbatim: "Solar Icon Set by 480 Design, CC BY 4.0")
                .textRole(.metadata)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Spacing.xs)
            Text(verbatim: "Fonts: Pally (Indian Type Foundry), Nunito (SIL OFL)")
                .textRole(.metadata)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Spacing.xs)
                .padding(.bottom, Spacing.m)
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
