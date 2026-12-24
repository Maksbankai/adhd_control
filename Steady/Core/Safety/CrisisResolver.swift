import Foundation

struct ResolvedCrisisInfo: Sendable, Equatable {
    var region: String?
    var emergency: [CrisisDirectory.Number]
    /// Active lines with status verified or directory. Paused and unverified are never shown.
    var lines: [CrisisDirectory.Line]
    /// Lines for violence at home. Only officially verified ones.
    var violence: [CrisisDirectory.Line] = []
    /// findahelpline.com, always shown as the last option.
    var directoryURL: URL
    var isFallback: Bool
    var verifiedOn: String?
    var sources: [String]
    var note: String?
    var notePl: String? = nil

    func displayNote(_ lang: AppLanguage? = nil) -> String? {
        (lang ?? AppLanguage.current) == .pl ? (notePl ?? note) : note
    }

    var primaryEmergencyNumber: String { emergency.first?.number ?? "112" }
}

struct CrisisResolver: Sendable {
    let directory: CrisisDirectory

    /// Priority: user override in Settings, then device region, then fallback
    /// (112 + findahelpline.com). No location permission is used.
    func resolve(regionOverride: String?, regionCode: String?) -> ResolvedCrisisInfo {
        let trimmedOverride = regionOverride?.trimmingCharacters(in: .whitespaces)
        let chosen = (trimmedOverride?.isEmpty == false) ? trimmedOverride : regionCode
        let code = chosen?.uppercased()
        let directoryURL = URL(string: directory.fallback.directoryURL) ?? URL(string: "https://findahelpline.com")!

        if let code, let country = directory.countries.first(where: { $0.region == code }) {
            let shown = country.lines.filter { Self.isShown($0) }
            let hasVerified = shown.contains { $0.status == .verified }
            var info = ResolvedCrisisInfo(
                region: code,
                emergency: country.emergency.isEmpty ? directory.fallback.emergency : country.emergency,
                lines: shown,
                directoryURL: directoryURL,
                isFallback: false,
                verifiedOn: country.verifiedOn,
                sources: country.sources,
                note: hasVerified ? nil : directory.fallback.note)
            if !hasVerified { info.notePl = directory.fallback.notePl }
            info.violence = (country.violence ?? []).filter { $0.active && $0.status == .verified }
            return info
        }
        var info = ResolvedCrisisInfo(region: code,
                                  emergency: directory.fallback.emergency,
                                  lines: [],
                                  directoryURL: directoryURL,
                                  isFallback: true,
                                  verifiedOn: nil,
                                  sources: [],
                                  note: directory.fallback.note)
        info.notePl = directory.fallback.notePl
        return info
    }

    func resolve(regionOverride: String?, locale: Locale) -> ResolvedCrisisInfo {
        resolve(regionOverride: regionOverride, regionCode: locale.region?.identifier)
    }

    static func isShown(_ line: CrisisDirectory.Line) -> Bool {
        line.active && (line.status == .verified || line.status == .directory)
    }
}

enum DialURL {
    static func digits(_ raw: String) -> String {
        raw.filter { "+0123456789".contains($0) }
    }

    static func tel(_ raw: String) -> URL? {
        let d = digits(raw)
        guard d.count >= 2 else { return nil }
        return URL(string: "tel:\(d)")
    }

    static func sms(_ raw: String, body: String? = nil) -> URL? {
        let d = digits(raw)
        guard d.count >= 2 else { return nil }
        guard let body, !body.isEmpty,
              let encoded = body.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else {
            return URL(string: "sms:\(d)")
        }
        return URL(string: "sms:\(d)&body=\(encoded)")
    }
}
