import SwiftData
import SwiftUI

/// Emergency number first, then crisis lines, then the user's own safety plan.
/// Calls and texts go through tel:/sms: links; the app never calls or texts by itself.
struct CrisisContentView: View {
    var showPersonal = true
    @Environment(AppEnvironment.self) private var env
    @Environment(\.openURL) private var openURL
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrustedContact.sortIndex) private var contacts: [TrustedContact]
    @Query private var plans: [CrisisPlan]
    @State private var showCountryPicker = false

    private var info: ResolvedCrisisInfo {
        env.crisisInfo(regionOverride: profiles.first?.regionOverride)
    }

    private var personalVisible: Bool { showPersonal && !env.appLock.isLocked }

    var body: some View {
        let info = self.info
        VStack(alignment: .leading, spacing: Spacing.l) {
            // 1. Emergency number
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("If you or someone else is in immediate danger")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let first = info.emergency.first {
                    callButton(title: "Call \(first.number)", number: first.number,
                               identifier: "crisis.emergency.call", prominent: true)
                    if first.status == .unverified {
                        Text("Check this is your local emergency number.")
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                ForEach(Array(info.emergency.dropFirst().enumerated()), id: \.offset) { index, number in
                    callButton(title: "\(number.label): \(number.number)", number: number.number,
                               identifier: "crisis.emergency.other.\(index)", prominent: false)
                }
                Text("If the danger is to someone else, put distance between you and the other person if you can do so safely.")
                    .font(.callout)
                    .foregroundStyle(Color.textPrimary)
                Text("Calls go straight from your phone. This app does not contact anyone or send help.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }

            // 2. Crisis lines
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Talk to someone now")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(info.lines.enumerated()), id: \.offset) { index, line in
                    lineCard(line, index: index)
                }
                if let note = info.note {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(Color.textSecondary)
                }
                Button {
                    openURL(info.directoryURL)
                } label: {
                    Label("Find a helpline: findahelpline.com (needs internet)", systemImage: "globe")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("crisis.findAHelpline")

                HStack {
                    Text(regionText(info))
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                    Button("Change country") { showCountryPicker = true }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("crisis.changeCountry")
                }
            }

            // 3. Safety plan
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Your safety plan")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if !personalVisible {
                    Text("Unlock Steady to see your plan and trusted people.")
                        .font(.callout)
                        .foregroundStyle(Color.textSecondary)
                } else {
                    personalPlan
                }
            }
        }
        .sheet(isPresented: $showCountryPicker) {
            NavigationStack {
                CountryPickerView()
            }
            .environment(env)
        }
    }

    @ViewBuilder
    private var personalPlan: some View {
        if let plan = plans.first, !plan.isEmpty {
            planRow("Warning signs", plan.warningSigns)
            planRow("Things I can do on my own", plan.copingSteps)
            planRow("Places and people that distract me", plan.distractions)
            planRow("People I can ask for help", plan.peopleToAsk)
            planRow("Professionals and services", plan.professionals)
            planRow("Making my space safer", plan.saferSpace)
            planRow("Reasons to keep going", plan.reasonsToKeepGoing)
        } else {
            Text("No plan yet. You can write one in Safety when you feel calmer.")
                .font(.callout)
                .foregroundStyle(Color.textSecondary)
        }
        ForEach(Array(contacts.enumerated()), id: \.element.id) { index, contact in
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text(contact.name)
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                HStack(spacing: Spacing.s) {
                    Button {
                        if let url = DialURL.tel(contact.phone) { openURL(url) }
                    } label: {
                        Label("Call", systemImage: "phone.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityLabel("Call \(contact.name)")
                    .accessibilityIdentifier("crisis.contact.call.\(index)")
                    if contact.canText {
                        Button {
                            if let url = DialURL.sms(contact.phone, body: ChooseCopy.supportText) { openURL(url) }
                        } label: {
                            Label("Text", systemImage: "message.fill")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityLabel("Text \(contact.name)")
                        .accessibilityIdentifier("crisis.contact.text.\(index)")
                    }
                }
            }
            .padding(Spacing.m)
            .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
    }

    @ViewBuilder
    private func planRow(_ title: String, _ value: String) -> some View {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.textSecondary)
                Text(trimmed)
                    .font(.body)
                    .foregroundStyle(Color.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func regionText(_ info: ResolvedCrisisInfo) -> String {
        guard let code = info.region else { return "Showing general numbers." }
        let name = Locale.current.localizedString(forRegionCode: code) ?? code
        if info.isFallback { return "No saved numbers for \(name). Showing general numbers." }
        return "Numbers for \(name). Checked \(info.verifiedOn ?? "")."
    }

    private func callButton(title: String, number: String, identifier: String, prominent: Bool) -> some View {
        Button {
            if let url = DialURL.tel(number) { openURL(url) }
        } label: {
            Label(title, systemImage: "phone.fill")
                .font(prominent ? Font.title2.weight(.bold) : Font.body.weight(.semibold))
                .foregroundStyle(prominent ? Color.dangerText : Color.textPrimary)
                .frame(maxWidth: .infinity, minHeight: prominent ? 72 : 52)
                .background(prominent ? Color.dangerBg : Color.bgSurface,
                            in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(number)
        .accessibilityIdentifier(identifier)
    }

    private func lineCard(_ line: CrisisDirectory.Line, index: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(line.name)
                .font(.headline)
                .foregroundStyle(Color.textPrimary)
            let details = [line.hours, line.note].compactMap { $0 }.joined(separator: " · ")
            if !details.isEmpty {
                Text(details)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            if line.status == .directory {
                Text("Listed by findahelpline.com. Not yet confirmed on an official page.")
                    .font(.footnote)
                    .foregroundStyle(Color.accentWarm)
            }
            HStack(spacing: Spacing.s) {
                if let call = line.call {
                    Button {
                        if let url = DialURL.tel(call) { openURL(url) }
                    } label: {
                        Label("Call \(call)", systemImage: "phone.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityValue(call)
                    .accessibilityIdentifier("crisis.line.call.\(index)")
                }
                if let text = line.text {
                    Button {
                        if let url = DialURL.sms(text, body: line.textBody) { openURL(url) }
                    } label: {
                        Label("Text \(text)", systemImage: "message.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityValue(text)
                    .accessibilityIdentifier("crisis.line.text.\(index)")
                }
            }
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

/// Stand-alone crisis screen (from Home, Safety or the lock screen).
struct CrisisScreen: View {
    var showPersonal = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                CrisisContentView(showPersonal: showPersonal)
                    .padding(Spacing.margin)
            }
            .background(Color.bgBase.ignoresSafeArea())
            .navigationTitle("Get help now")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("crisis.close")
                }
            }
        }
    }
}

struct CountryPickerView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]

    private var sortedRegions: [String] {
        env.crisisDirectory.regionCodes.sorted { name(for: $0) < name(for: $1) }
    }

    var body: some View {
        List {
            Section {
                Button {
                    select(nil)
                } label: {
                    row(title: "Automatic (device region)", selected: profiles.first?.regionOverride == nil)
                }
                .accessibilityIdentifier("country.automatic")
            }
            Section("Countries") {
                ForEach(sortedRegions, id: \.self) { code in
                    Button {
                        select(code)
                    } label: {
                        row(title: name(for: code), selected: profiles.first?.regionOverride == code)
                    }
                    .accessibilityIdentifier("country.\(code)")
                }
            }
            Section {
                Text("Not listed? 112 works in many countries, and findahelpline.com lists lines worldwide.")
                    .font(.footnote)
            }
        }
        .navigationTitle("Country for numbers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private func name(for code: String) -> String {
        Locale.current.localizedString(forRegionCode: code) ?? code
    }

    private func row(title: String, selected: Bool) -> some View {
        HStack {
            Text(title).foregroundStyle(Color.textPrimary)
            Spacer()
            if selected {
                Image(systemName: "checkmark").foregroundStyle(Color.calmPrimary)
            }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func select(_ code: String?) {
        let profile = profiles.first ?? ProfileStore.current(context)
        profile.regionOverride = code
        try? context.save()
        dismiss()
    }
}
