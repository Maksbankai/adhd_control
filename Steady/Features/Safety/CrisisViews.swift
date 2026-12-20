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
                Text(L10n.tr("crisis.immediateDanger"))
                    .textRole(.stepInstruction)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let first = info.emergency.first {
                    callButton(title: L10n.f("crisis.call", first.number), number: first.number,
                               identifier: "crisis.emergency.call", prominent: true)
                    if first.status == .unverified {
                        Text(L10n.tr("crisis.checkNumber"))
                            .textRole(.warning)
                            .foregroundStyle(Color.steady.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                ForEach(Array(info.emergency.dropFirst().enumerated()), id: \.offset) { index, number in
                    callButton(title: L10n.f("crisis.labelledNumber", number.displayLabel(), number.number), number: number.number,
                               identifier: "crisis.emergency.other.\(index)", prominent: false)
                }
                Text(L10n.tr("crisis.distance"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.tr("crisis.callsFromPhone"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // 2. Crisis lines
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text(L10n.tr("crisis.talkNow"))
                    .textRole(.sectionTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(info.lines.enumerated()), id: \.offset) { index, line in
                    lineCard(line, index: index)
                }
                if let note = info.displayNote() {
                    Text(note)
                        .textRole(.warning)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    openURL(info.directoryURL)
                } label: {
                    Label(L10n.tr("crisis.findHelpline"), systemImage: "globe")
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("crisis.findAHelpline")

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(regionText(info))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(L10n.tr("crisis.changeCountry")) { showCountryPicker = true }
                        .buttonStyle(TertiaryButtonStyle())
                        .accessibilityIdentifier("crisis.changeCountry")
                }
            }

            // 3. Safety plan
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text(L10n.tr("crisis.yourPlan"))
                    .textRole(.sectionTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if !personalVisible {
                    Text(L10n.tr("crisis.unlockToSee"))
                        .textRole(.warning)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    personalPlan
                }
            }
        }
        .tint(Color.steady.accentStrong)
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
            Card {
                VStack(alignment: .leading, spacing: Spacing.m) {
                    planRow(L10n.tr("plan.row.warningSigns"), plan.warningSigns)
                    planRow(L10n.tr("plan.row.coping"), plan.copingSteps)
                    planRow(L10n.tr("plan.row.distractions"), plan.distractions)
                    planRow(L10n.tr("plan.row.people"), plan.peopleToAsk)
                    planRow(L10n.tr("plan.row.professionals"), plan.professionals)
                    planRow(L10n.tr("plan.row.saferSpace"), plan.saferSpace)
                    planRow(L10n.tr("plan.q.reasons"), plan.reasonsToKeepGoing)
                }
            }
        } else {
            Text(L10n.tr("crisis.noPlan"))
                .textRole(.warning)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        ForEach(Array(contacts.enumerated()), id: \.element.id) { index, contact in
            Card {
                Text(contact.name)
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: Spacing.s) {
                    Button {
                        if let url = DialURL.tel(contact.phone) { openURL(url) }
                    } label: {
                        Label(L10n.tr("crisis.callShort"), systemImage: "phone.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityLabel(L10n.f("crisis.callPerson", contact.name))
                    .accessibilityIdentifier("crisis.contact.call.\(index)")
                    if contact.canText {
                        Button {
                            if let url = DialURL.sms(contact.phone, body: ChooseCopy.supportText) { openURL(url) }
                        } label: {
                            Label(L10n.tr("crisis.textShort"), systemImage: "message.fill")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityLabel(L10n.f("choose.textContact", contact.name))
                        .accessibilityIdentifier("crisis.contact.text.\(index)")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func planRow(_ title: String, _ value: String) -> some View {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(title)
                    .textRole(.secondary)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(trimmed)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func regionText(_ info: ResolvedCrisisInfo) -> String {
        guard let code = info.region else { return L10n.tr("crisis.region.general") }
        let name = L10n.regionName(code)
        if info.isFallback { return L10n.f("crisis.region.none", name) }
        return L10n.f("crisis.region.numbersFor", name, info.verifiedOn ?? "")
    }

    @ViewBuilder
    private func callButton(title: String, number: String, identifier: String, prominent: Bool) -> some View {
        let action = {
            if let url = DialURL.tel(number) { openURL(url) }
        }
        if prominent {
            Button(action: action) {
                Label(title, systemImage: "phone.fill")
                    .font(.title2.weight(.bold))
            }
            .buttonStyle(PrimaryButtonStyle(tint: Color.steady.danger, textColor: Color.steady.onDanger))
            .accessibilityLabel(title)
            .accessibilityValue(number)
            .accessibilityIdentifier(identifier)
        } else {
            Button(action: action) {
                Label(title, systemImage: "phone.fill")
            }
            .buttonStyle(SecondaryButtonStyle())
            .labelStyle(DangerIconLabelStyle())
            .accessibilityLabel(title)
            .accessibilityValue(number)
            .accessibilityIdentifier(identifier)
        }
    }

    private func lineCard(_ line: CrisisDirectory.Line, index: Int) -> some View {
        Card {
            Text(line.displayName())
                .textRole(.cardTitle)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            let details = [line.hours, line.displayNote()].compactMap { $0 }.joined(separator: " · ")
            if !details.isEmpty {
                Text(details)
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if line.status == .directory {
                Text(L10n.tr("crisis.directoryOnly"))
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.accentWarmText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: Spacing.s) {
                if let call = line.call {
                    Button {
                        if let url = DialURL.tel(call) { openURL(url) }
                    } label: {
                        Label(L10n.f("crisis.call", call), systemImage: "phone.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .labelStyle(DangerIconLabelStyle())
                    .frame(minHeight: HitTarget.primary)
                    .accessibilityValue(call)
                    .accessibilityIdentifier("crisis.line.call.\(index)")
                }
                if let text = line.text {
                    Button {
                        if let url = DialURL.sms(text, body: line.textBody) { openURL(url) }
                    } label: {
                        Label(L10n.f("crisis.text", text), systemImage: "message.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .labelStyle(DangerIconLabelStyle())
                    .frame(minHeight: HitTarget.primary)
                    .accessibilityValue(text)
                    .accessibilityIdentifier("crisis.line.text.\(index)")
                }
            }
        }
    }
}

/// Icon in `dangerOnSurface`, title in primary text, for call/text buttons that sit on a surface.
private struct DangerIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.s) {
            configuration.icon
                .foregroundStyle(Color.steady.dangerOnSurface)
            configuration.title
                .foregroundStyle(Color.steady.textPrimary)
        }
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
            .background(Color.steady.backgroundPrimary.ignoresSafeArea())
            .navigationTitle(L10n.tr("crisis.title"))
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.steady.accentStrong)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.close")) { dismiss() }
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
                    row(title: L10n.tr("country.automatic"), selected: profiles.first?.regionOverride == nil)
                }
                .accessibilityIdentifier("country.automatic")
                .listRowBackground(Color.steady.surfacePrimary)
            }
            Section {
                ForEach(sortedRegions, id: \.self) { code in
                    Button {
                        select(code)
                    } label: {
                        row(title: name(for: code), selected: profiles.first?.regionOverride == code)
                    }
                    .accessibilityIdentifier("country.\(code)")
                    .listRowBackground(Color.steady.surfacePrimary)
                }
            } header: {
                Text(L10n.tr("country.countries"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .textCase(nil)
            }
            Section {
                Text(L10n.tr("country.notListed"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowBackground(Color.clear)
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .tint(Color.steady.accentStrong)
        .navigationTitle(L10n.tr("country.title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.tr("common.done")) { dismiss() }
            }
        }
    }

    private func name(for code: String) -> String {
        L10n.regionName(code)
    }

    private func row(title: String, selected: Bool) -> some View {
        HStack {
            Text(title)
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if selected {
                Image(systemName: "checkmark").foregroundStyle(Color.steady.accentStrong)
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
