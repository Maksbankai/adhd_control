import SwiftData
import SwiftUI

struct SettingsView: View {
    @Query private var profiles: [UserProfile]

    var body: some View {
        Group {
            if let profile = profiles.first {
                SettingsForm(profile: profile)
            } else {
                Text("Settings are not available right now.")
            }
        }
        .navigationTitle("Settings")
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

    var body: some View {
        Form {
            Section {
                Picker("Describes me", selection: $profile.profileKindRaw) {
                    ForEach(ProfileKind.allCases, id: \.self) { kind in
                        Text(kind.title).tag(kind.rawValue)
                    }
                }
                .accessibilityIdentifier("settings.profile")
                Text("Optional. This only changes how the app is set up for you. It isn't a diagnosis.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text("About you")
            }

            Section {
                Toggle("Breathing exercises feel comfortable", isOn: breathingComfortable)
                    .accessibilityIdentifier("settings.breathingComfortable")
                Picker("Breathing pace", selection: $profile.breathingPaceRaw) {
                    ForEach(BreathingPace.allCases, id: \.self) { pace in
                        Text(pace.title).tag(pace.rawValue)
                    }
                }
                Toggle("Sensory overload or dissociation mode", isOn: $profile.sensoryMode)
                    .accessibilityIdentifier("settings.sensoryMode")
                Text("Suggests outside anchors first, avoids body-focused steps, and turns off breathing pulses.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                Picker("Default length", selection: $profile.preferredVariantRaw) {
                    ForEach(DurationVariant.allCases, id: \.self) { v in
                        Text("\(v.title) (\(v.subtitle))").tag(v.rawValue)
                    }
                }
                Toggle("Move on automatically", isOn: $profile.autoAdvance)
                Text("Off means every step waits for you. It is always off while VoiceOver is running.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text("Calming steps")
            }

            Section {
                Toggle("Haptics", isOn: $profile.hapticsEnabled)
                    .accessibilityIdentifier("settings.haptics")
                if profile.hapticsEnabled {
                    VStack(alignment: .leading) {
                        Text("Haptic strength")
                        Slider(value: $profile.hapticStrength, in: 0.2...1.0)
                            .accessibilityLabel("Haptic strength")
                    }
                    Button("Try it") {
                        env.applyFeedbackSettings(profile)
                        env.haptics.play(.tap)
                    }
                }
                Toggle("Voice guidance", isOn: $profile.voiceGuidance)
                    .accessibilityIdentifier("settings.voice")
                Text("Uses the voice on this iPhone. Text is always shown too.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text("Haptics and voice")
            }

            Section {
                NavigationLink {
                    CountryPickerView()
                } label: {
                    HStack {
                        Text("Country for emergency numbers")
                        Spacer()
                        Text(countryName)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                .accessibilityIdentifier("settings.country")
                NavigationLink("Trusted people") { TrustedContactsView() }
                    .accessibilityIdentifier("settings.contacts")
                NavigationLink("My safety plan") { SafetyPlanEditor() }
                if profile.coldCautionAccepted {
                    Button("Show the cold-exposure health check again") {
                        profile.coldCautionAccepted = false
                    }
                }
            } header: {
                Text("Safety")
            }

            Section {
                Toggle("Keep my history on this device", isOn: $profile.storeHistory)
                    .accessibilityIdentifier("settings.storeHistory")
                Toggle("Offer a note after calming down", isOn: $profile.journalPromptEnabled)
                Toggle("Lock with Face ID or passcode", isOn: appLockBinding)
                    .disabled(!lockAvailable && !env.appLock.isEnabled)
                    .accessibilityIdentifier("settings.appLock")
                if !lockAvailable {
                    Text("Set a device passcode to use the lock.")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                Text("Everything stays on this iPhone. No accounts, no tracking, no network. Emergency Mode and crisis numbers work while locked.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                Button("Delete all data", role: .destructive) {
                    confirmDelete = true
                }
                .accessibilityIdentifier("settings.deleteAll")
                if let deleteError {
                    Text(deleteError)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            } header: {
                Text("Privacy")
            }

            Section {
                Text(Disclaimer.text)
                    .font(.footnote)
                Text("Version 0.1.0. Crisis numbers checked \(env.crisisDirectory.dataVersion).")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text("About")
            }
        }
        .onAppear { lockAvailable = env.appLock.isAvailable }
        .onDisappear {
            try? context.save()
            env.applyFeedbackSettings(profile)
        }
        .alert("Delete all data?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { deleteAll() }
                .accessibilityIdentifier("settings.deleteAll.confirm")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes everything stored by Steady on this iPhone. It can't be undone.")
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
        guard let code = profile.regionOverride else { return "Automatic" }
        return Locale.current.localizedString(forRegionCode: code) ?? code
    }

    private func deleteAll() {
        do {
            try env.deleteAllData()
            deleteError = nil
        } catch {
            deleteError = "Something went wrong while deleting. Please try again."
        }
    }
}
