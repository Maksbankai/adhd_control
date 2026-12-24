import Foundation
import Testing
@testable import Steady

@Suite("Crisis resolver and data")
struct CrisisResolverTests {
    let directory: CrisisDirectory
    let resolver: CrisisResolver

    init() throws {
        directory = try CrisisDirectory.loadBundled(Bundle.main)
        resolver = CrisisResolver(directory: directory)
    }

    @Test func usShows911And988() {
        let info = resolver.resolve(regionOverride: nil, regionCode: "US")
        #expect(info.isFallback == false)
        #expect(info.emergency.first?.number == "911")
        #expect(info.lines.first?.call == "988")
        #expect(info.lines.first?.text == "988")
    }

    @Test func gbShows999AndSamaritans() {
        let info = resolver.resolve(regionOverride: nil, regionCode: "GB")
        #expect(info.emergency.first?.number == "999")
        #expect(info.lines.contains { $0.call == "116 123" })
        // Shout is verified (giveusashout.org) and shown with its text body.
        let shout = info.lines.first { $0.text == "85258" }
        #expect(shout?.textBody == "SHOUT")
    }

    /// Checked on the operators' own pages on 2026-12-24.
    @Test func violenceLinesStandApartFromTheCrisisLines() {
        let numbers = ["PL": "800 120 002", "US": "800 799 7233", "GB": "0808 2000 247"]
        for (region, number) in numbers {
            let info = resolver.resolve(regionOverride: region, regionCode: nil)
            #expect(info.violence.map(\.call) == [number])
            #expect(info.violence.allSatisfy { $0.status == .verified })
            #expect(!info.lines.contains { $0.call == number })
        }
        #expect(resolver.resolve(regionOverride: "UA", regionCode: nil).violence.isEmpty)
        #expect(resolver.resolve(regionOverride: nil, regionCode: "ZZ").violence.isEmpty)
    }

    @Test func ukraineHidesPausedLifelineAndFallsBackToDirectory() {
        let info = resolver.resolve(regionOverride: "UA", regionCode: nil)
        #expect(info.emergency.first?.number == "112")
        #expect(!info.lines.contains { $0.call == "7333" })
        #expect(info.lines.isEmpty)
        #expect(info.note != nil)
        #expect(info.directoryURL.absoluteString.contains("findahelpline.com"))
    }

    @Test(arguments: ["ZZ", ""])
    func unknownRegionFallsBackTo112(code: String) {
        let info = resolver.resolve(regionOverride: nil, regionCode: code.isEmpty ? nil : code)
        #expect(info.isFallback)
        #expect(info.emergency.first?.number == "112")
        #expect(info.lines.isEmpty)
        #expect(info.directoryURL.absoluteString == "https://findahelpline.com")
    }

    @Test func overrideBeatsDeviceRegion() {
        let info = resolver.resolve(regionOverride: "gb", regionCode: "US")
        #expect(info.region == "GB")
        #expect(info.emergency.first?.number == "999")
    }

    @Test func directoryOnlyLinesAreMarked() {
        let info = resolver.resolve(regionOverride: "BY", regionCode: nil)
        #expect(!info.lines.isEmpty)
        #expect(info.lines.allSatisfy { $0.status == .directory })
        #expect(info.note != nil)   // no officially verified line
    }

    @Test func builtInFallbackWorksWithoutJSON() {
        let info = CrisisResolver(directory: .builtInFallback).resolve(regionOverride: nil, regionCode: "US")
        #expect(info.isFallback)
        #expect(info.emergency.first?.number == "112")
    }

    // MARK: - Data validation (release gate)

    @Test func bundledDataIsValid() throws {
        let codes = directory.countries.map(\.region)
        #expect(Set(codes).count == codes.count, "duplicate regions")
        for code in codes {
            #expect(code.count == 2 && code == code.uppercased(), "bad region \(code)")
        }
        for country in directory.countries {
            for number in country.emergency {
                #expect(DialURL.tel(number.number) != nil, "\(country.region) \(number.number)")
            }
            for line in country.lines {
                if let call = line.call { #expect(DialURL.tel(call) != nil, "\(country.region) \(call)") }
                if let text = line.text { #expect(DialURL.sms(text) != nil, "\(country.region) \(text)") }
                // Shown lines must be verified or directory; paused lines must not be active.
                if line.active {
                    #expect(line.status != .paused)
                }
            }
            for source in country.sources {
                #expect(source.hasPrefix("https://"), "\(country.region) \(source)")
            }
            if country.lines.contains(where: CrisisResolver.isShown) {
                #expect(!country.sources.isEmpty, "\(country.region) has shown lines but no source")
            }
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.locale = Locale(identifier: "en_US_POSIX")
            #expect(formatter.date(from: country.verifiedOn) != nil, "\(country.region) verifiedOn")
        }
        // All 19 rows of the research table are present.
        for code in ["US", "CA", "GB", "IE", "DE", "FR", "ES", "IT", "NL", "AU", "NZ",
                     "RU", "UA", "PL", "KZ", "BY", "IN", "JP", "BR"] {
            #expect(codes.contains(code), "missing \(code)")
        }
    }

    // MARK: - DialURL

    @Test func dialURLStripsFormatting() {
        #expect(DialURL.tel("116 123")?.absoluteString == "tel:116123")
        #expect(DialURL.tel("+7 (495) 989-50-50")?.absoluteString == "tel:+74959895050")
        #expect(DialURL.tel("") == nil)
        #expect(DialURL.tel("1") == nil)
    }

    @Test func smsBodyIsEncoded() {
        let url = DialURL.sms("50808", body: "HELLO there")
        #expect(url?.absoluteString == "sms:50808&body=HELLO%20there")
        #expect(DialURL.sms("988")?.absoluteString == "sms:988")
    }
}

@Suite("Breathing and policies")
struct BreathingPatternTests {
    @Test func phaseBoundaries() {
        let p = BreathingPattern(inhale: 4, exhale: 6, cycles: 3)
        #expect(p.position(at: 0).phase == .inhale)
        #expect(p.position(at: 3.99).phase == .inhale)
        #expect(p.position(at: 4.0).phase == .exhale)
        #expect(p.position(at: 9.99).phase == .exhale)
        #expect(p.position(at: 10.0).phase == .inhale)
        #expect(p.position(at: 10.0).cycle == 1)
        #expect(p.totalDuration == 30)
        #expect(p.isFinished(at: 30))
        #expect(!p.isFinished(at: 29.9))
    }

    @Test func noHoldsByDefault() {
        let p = BreathingPattern(pace: .medium, variant: .standard)
        #expect(p.phases.count == 2)
        #expect(p.exhale > p.inhale)
        #expect(p.cycles == 9)
    }

    @Test func pacerClockPauses() {
        let start = Date(timeIntervalSince1970: 1_000)
        var clock = PacerClock(startedAt: start, timeScale: 1)
        #expect(clock.elapsed(at: start.addingTimeInterval(5)) == 5)
        clock.pause(at: start.addingTimeInterval(5))
        #expect(clock.elapsed(at: start.addingTimeInterval(50)) == 5)
        clock.resume(at: start.addingTimeInterval(50))
        #expect(clock.elapsed(at: start.addingTimeInterval(52)) == 7)
        var fast = PacerClock(startedAt: start, timeScale: 20)
        #expect(fast.elapsed(at: start.addingTimeInterval(1)) == 20)
        fast.pause(at: start)
        #expect(fast.isPaused)
    }

    @Test func autoAdvanceOffForAssistiveTech() {
        #expect(AutoAdvancePolicy.isEnabled(userSetting: true, voiceOverRunning: false, switchControlRunning: false))
        #expect(!AutoAdvancePolicy.isEnabled(userSetting: true, voiceOverRunning: true, switchControlRunning: false))
        #expect(!AutoAdvancePolicy.isEnabled(userSetting: true, voiceOverRunning: false, switchControlRunning: true))
        #expect(!AutoAdvancePolicy.isEnabled(userSetting: false, voiceOverRunning: false, switchControlRunning: false))
    }

    @Test func safetyNudgeAfterRepeatedDanger() {
        let now = Date(timeIntervalSince1970: 2_000_000)
        let day: TimeInterval = 86_400
        let danger = (0..<3).map {
            SafetyNudgePolicy.SessionSummary(startedAt: now.addingTimeInterval(-Double($0) * day),
                                             dangerAnswer: .yes, finalIntensity: nil)
        }
        #expect(SafetyNudgePolicy.shouldNudge(danger, now: now))
        #expect(!SafetyNudgePolicy.shouldNudge(Array(danger.prefix(2)), now: now))
        let old = danger.map {
            SafetyNudgePolicy.SessionSummary(startedAt: $0.startedAt.addingTimeInterval(-30 * day),
                                             dangerAnswer: .yes, finalIntensity: nil)
        }
        #expect(!SafetyNudgePolicy.shouldNudge(old, now: now))
    }
}
