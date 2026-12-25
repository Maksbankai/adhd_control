import Foundation

/// Launch arguments for deterministic UI tests. Honoured only in DEBUG builds.
///
/// -uiTesting            in-memory store, no haptics/voice, faster timers, no auto-advance,
///                       onboarding skipped unless -showOnboarding
/// -resetData            delete the on-disk store before opening
/// -showOnboarding       show onboarding even under -uiTesting
/// -skipOnboarding       mark onboarding complete
/// -profile adhd|bpd|both|none|preferNotToSay
/// -duration quick|standard|deep
/// -breathing avoid|neutral|likes
/// -region US|GB|UA|ZZ   crisis region override
/// -seed ifThenPlan,trustedContact,worseBreathing,journal,letterReady,letterWaiting,miniFavourites,thread
/// -timeScale N          speed-up for timed exercises
/// -countFeedback        shows UI tests how many sounds and vibrations were played in a mini activity
/// -openMini <id>        start with this mini activity open over Start
/// -widgetGallery        show the widgets side by side instead of the app
/// -autoAdvance          allow auto-advance under -uiTesting
struct LaunchConfig: Equatable {
    var isUITesting = false
    var isUnitTesting = false
    var resetData = false
    var showOnboarding = false
    var skipOnboarding = false
    var profile: ProfileKind?
    var duration: DurationVariant?
    var breathing: BreathingComfort?
    var region: String?
    var seed: Set<String> = []
    var timeScale = 1.0
    var autoAdvanceAllowed = true

    var showsWidgetGallery = false
    var countsFeedback = false
    var mini: MiniGameID?

    var useInMemoryStore: Bool { isUITesting || isUnitTesting }

    static func parse(_ args: [String], environment: [String: String] = [:]) -> LaunchConfig {
        var c = LaunchConfig()
        c.isUnitTesting = environment["XCTestConfigurationFilePath"] != nil
        #if DEBUG
        func value(_ key: String) -> String? {
            guard let i = args.firstIndex(of: key), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        c.isUITesting = args.contains("-uiTesting")
        c.resetData = args.contains("-resetData")
        c.countsFeedback = args.contains("-countFeedback")
        c.mini = value("-openMini").flatMap(MiniGameID.init(rawValue:))
        c.showsWidgetGallery = args.contains("-widgetGallery")
        c.showOnboarding = args.contains("-showOnboarding")
        c.skipOnboarding = args.contains("-skipOnboarding")
        c.profile = value("-profile").flatMap(ProfileKind.init(rawValue:))
        c.duration = value("-duration").flatMap(DurationVariant.init(rawValue:))
        c.breathing = value("-breathing").flatMap(BreathingComfort.init(rawValue:))
        c.region = value("-region")
        c.seed = Set((value("-seed") ?? "").split(separator: ",").map { String($0) })
        c.timeScale = value("-timeScale").flatMap(Double.init) ?? (c.isUITesting ? 20 : 1)
        c.autoAdvanceAllowed = !c.isUITesting || args.contains("-autoAdvance")
        #endif
        return c
    }
}
