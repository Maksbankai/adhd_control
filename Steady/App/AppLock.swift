import Foundation
import LocalAuthentication
import Observation

/// Optional Face ID / passcode lock. Off by default. Emergency Mode and crisis numbers
/// stay reachable on the lock screen.
@MainActor
@Observable
final class AppLock {
    static let defaultsKey = "appLockEnabled"

    private(set) var isLocked = false
    private(set) var isEnabled = false
    private var backgroundedAt: Date?
    private let disabled: Bool

    init(disabled: Bool) {
        self.disabled = disabled
        let stored = disabled ? false : UserDefaults.standard.bool(forKey: Self.defaultsKey)
        isEnabled = stored
        isLocked = stored
    }

    var isAvailable: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func setEnabled(_ on: Bool) {
        guard !disabled else { return }
        isEnabled = on
        UserDefaults.standard.set(on, forKey: Self.defaultsKey)
        if !on { isLocked = false }
    }

    func sceneDidEnterBackground(now: Date = Date()) {
        backgroundedAt = now
    }

    func sceneDidBecomeActive(now: Date = Date()) {
        guard isEnabled, !disabled else { return }
        if let t = backgroundedAt, now.timeIntervalSince(t) < 60 { return }   // 60 s grace
        if backgroundedAt != nil { isLocked = true }
        backgroundedAt = nil
    }

    func unlock() async {
        let context = LAContext()
        context.localizedCancelTitle = L10n.tr("common.notNow")
        do {
            let ok = try await context.evaluatePolicy(.deviceOwnerAuthentication,
                                                      localizedReason: L10n.tr("lock.reason"))
            isLocked = !ok
        } catch {
            isLocked = true
        }
    }
}
