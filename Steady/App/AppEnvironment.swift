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
    let sound: any MiniSounding
    let reminders: Reminders
    let appLock: AppLock
    var storeWarning: String?
    /// Tabs, stacks, root covers and deep links.
    let router = AppRouter()

    init(launch: LaunchConfig) {
        self.launch = launch
        VoiceNote.removeLeftovers()
        self.crisisDirectory = (try? CrisisDirectory.loadBundled()) ?? .builtInFallback
        // Set here, not later: a notification that launched the app is delivered right after launch.
        var system: SystemReminderCenter?
        if launch.isUITesting || launch.isUnitTesting {
            haptics = NoopHaptics()
            voice = NoopVoice()
            sound = NoopMiniSound()
            reminders = Reminders(center: FakeReminderCenter())
        } else {
            haptics = CoreHapticsPlayer()
            voice = SpeechGuide()
            sound = MiniSound()
            let center = SystemReminderCenter()
            reminders = Reminders(center: center)
            system = center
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
        GuessStore.removeOld(context)
        applyFeedbackSettings(profile)
        refreshWidgets()

        system?.onOpen = { [weak self] ids in
            self?.router.incoming = ids.count == 1 ? .waitingItem(ids[0]) : .waiting
        }
        system?.onSnooze = { [weak self] ids in
            guard let self else { return }
            self.reminders.snooze(ids, context: self.container.mainContext)
            self.refreshWidgets()
        }
        system?.isShowing = { [weak self] ids in
            guard let shown = self?.router.mini?.itemID else { return false }
            return ids == [shown]
        }
    }

    // MARK: - Mini activities

    /// Opens an activity over the tabs. `origin` is the centre of what was tapped, in global coordinates.
    func openMini(_ start: MiniFlow.Start, origin: CGPoint = .zero, size: CGFloat = 60) {
        // Something half-written is never thrown away by a link or a notification.
        guard router.mini?.draftAtRisk != true else { return }
        closeMini()
        router.mini = MiniFlow(start, context: container.mainContext, origin: origin, originSize: size)
    }

    func closeMini() {
        guard let flow = router.mini else { return }
        if flow.dropsItemOnClose, let id = flow.itemID, let item = MiniStore.item(id, container.mainContext) {
            MiniStore.remove(item, container.mainContext)
            reminders.sync(container.mainContext)
        }
        router.mini = nil
    }

    /// Navigation for a link that is allowed now.
    func open(_ link: DeepLink) {
        guard router.mini?.draftAtRisk != true else { return }
        switch link {
        case .mini(let id):
            openMini(.game(id))
        case .miniRandom:
            openMini(.draw)
        case .waitingItem(let id) where MiniStore.item(id, container.mainContext)?.gameID != nil:
            openMini(.item(id))
        case .waiting, .waitingItem:
            closeMini()
            router.showMini()
        default:
            closeMini()
            router.navigate(link)
        }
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
        router.mini = nil
        try DataEraser.deleteAll(in: container.mainContext)
        let language = LanguageStore.shared.language
        if let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        // The language is a display preference, not personal data: keep the current choice.
        LanguageStore.shared.set(language)
        reminders.removeAll()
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
        // The clock, the time zone or the permission may have changed meanwhile.
        reminders.sync(container.mainContext)
        Task { await reminders.refreshPermission() }
    }

    func sceneWentToBackground() {
        haptics.stop()
        voice.stop()
        sound.stop()
        try? container.mainContext.save()
        refreshWidgets()
        appLock.sceneDidEnterBackground()
    }
}
