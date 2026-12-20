import Foundation
import Observation
import SwiftData
import SwiftUI

/// Service container injected with .environment(_:).
@MainActor
@Observable
final class AppEnvironment {
    let launch: LaunchConfig
    let container: ModelContainer
    let crisisDirectory: CrisisDirectory
    let haptics: any HapticsPlaying
    let voice: any VoiceGuiding
    let appLock: AppLock
    var storeWarning: String?
    /// Tabs, stacks, root covers and deep links.
    let router = AppRouter()

    init(launch: LaunchConfig) {
        self.launch = launch
        self.crisisDirectory = (try? CrisisDirectory.loadBundled()) ?? .builtInFallback
        if launch.isUITesting || launch.isUnitTesting {
            haptics = NoopHaptics()
            voice = NoopVoice()
        } else {
            haptics = CoreHapticsPlayer()
            voice = SpeechGuide()
        }
        appLock = AppLock(disabled: launch.isUITesting || launch.isUnitTesting)

        var made: ModelContainer
        var warning: String?
        do {
            if launch.resetData { try? PersistenceController.removeStoreFiles() }
            made = try PersistenceController.makeContainer(inMemory: launch.useInMemoryStore)
        } catch {
            // Emergency Mode and crisis numbers must still work: fall back to memory.
            warning = L10n.tr("app.storeWarning")
            do {
                made = try PersistenceController.makeContainer(inMemory: true)
            } catch {
                fatalError("Could not create even an in-memory store: \(error)")
            }
        }
        container = made
        storeWarning = warning

        let context = container.mainContext
        let profile = ProfileStore.current(context)
        if launch.isUITesting {
            TestSeeder.seed(context, profile: profile, launch: launch)
        } else if launch.isUnitTesting {
            profile.onboardingCompleted = true
            try? context.save()
        }
        applyFeedbackSettings(profile)
        refreshWidgets()
    }

    /// Hands the small, non-sensitive widget snapshot to the widget extension.
    func refreshWidgets() {
        guard !launch.isUITesting && !launch.isUnitTesting else { return }
        WidgetSnapshotWriter.write(context: container.mainContext)
    }

    func crisisInfo(regionOverride: String?) -> ResolvedCrisisInfo {
        CrisisResolver(directory: crisisDirectory)
            .resolve(regionOverride: regionOverride, locale: Locale.current)
    }

    func applyFeedbackSettings(_ profile: UserProfile) {
        // Sensory mode keeps only selection and crisis haptics; breathing pulses are off.
        haptics.enabled = profile.hapticsEnabled && !profile.sensoryMode
        haptics.strength = Float(min(max(profile.hapticStrength, 0.2), 1.0))
        voice.enabled = profile.voiceGuidance && !profile.sensoryMode
    }

    func deleteAllData() throws {
        haptics.stop()
        voice.stop()
        try DataEraser.deleteAll(in: container.mainContext)
        let language = LanguageStore.shared.language
        if let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        // The language is a display preference, not personal data: keep the current choice.
        LanguageStore.shared.set(language)
        appLock.setEnabled(false)
        refreshWidgets()
        if launch.isUITesting {
            // Keep UI tests on the Home screen after deleting.
            let profile = ProfileStore.current(container.mainContext)
            profile.onboardingCompleted = !launch.showOnboarding
            try? container.mainContext.save()
        }
    }

    func sceneBecameActive() {
        if !launch.useInMemoryStore { PersistenceController.protectStoreFiles() }
        try? container.mainContext.save()
        appLock.sceneDidBecomeActive()
    }

    func sceneWentToBackground() {
        haptics.stop()
        voice.stop()
        try? container.mainContext.save()
        refreshWidgets()
        appLock.sceneDidEnterBackground()
    }
}
