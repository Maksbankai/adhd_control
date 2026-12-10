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
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let first = info.emergency.first {
                    callButton(title: L10n.f("crisis.call", first.number), number: first.number,
                               identifier: "crisis.emergency.call", prominent: true)
                    if first.status == .unverified {
                        Text(L10n.tr("crisis.checkNumber"))
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                ForEach(Array(info.emergency.dropFirst().enumerated()), id: \.offset) { index, number in
                    callButton(title: L10n.f("crisis.labelledNumber", number.displayLabel(), number.number), number: number.number,
                               identifier: "crisis.emergency.other.\(index)", prominent: false)
                }
                Text(L10n.tr("crisis.distance"))
                    .font(.callout)
                    .foregroundStyle(Color.textPrimary)
                Text(L10n.tr("crisis.callsFromPhone"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }

            // 2. Crisis lines
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text(L10n.tr("crisis.talkNow"))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(info.lines.enumerated()), id: \.offset) { index, line in
                    lineCard(line, index: index)
                }
                if let note = info.displayNote() {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(Color.textSecondary)
                }
                Button {
                    openURL(info.directoryURL)
                } label: {
                    Label(L10n.tr("crisis.findHelpline"), systemImage: "globe")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("crisis.findAHelpline")

                HStack {
                    Text(regionText(info))
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                    Button(L10n.tr("crisis.changeCountry")) { showCountryPicker = true }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("crisis.changeCountry")
                }
            }

            // 3. Safety plan
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text(L10n.tr("crisis.yourPlan"))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if !personalVisible {
                    Text(L10n.tr("crisis.unlockToSee"))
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
            planRow(L10n.tr("plan.row.warningSigns"), plan.warningSigns)
            planRow(L10n.tr("plan.row.coping"), plan.copingSteps)
            planRow(L10n.tr("plan.row.distractions"), plan.distractions)
            planRow(L10n.tr("plan.row.people"), plan.peopleToAsk)
            planRow(L10n.tr("plan.row.professionals"), plan.professionals)
            planRow(L10n.tr("plan.row.saferSpace"), plan.saferSpace)
            planRow(L10n.tr("plan.q.reasons"), plan.reasonsToKeepGoing)
        } else {
            Text(L10n.tr("crisis.noPlan"))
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
        guard let code = info.region else { return L10n.tr("crisis.region.general") }
        let name = L10n.regionName(code)
        if info.isFallback { return L10n.f("crisis.region.none", name) }
        return L10n.f("crisis.region.numbersFor", name, info.verifiedOn ?? "")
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
            Text(line.displayName())
                .font(.headline)
                .foregroundStyle(Color.textPrimary)
            let details = [line.hours, line.displayNote()].compactMap { $0 }.joined(separator: " · ")
            if !details.isEmpty {
                Text(details)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            if line.status == .directory {
                Text(L10n.tr("crisis.directoryOnly"))
                    .font(.footnote)
                    .foregroundStyle(Color.accentWarm)
            }
            HStack(spacing: Spacing.s) {
                if let call = line.call {
                    Button {
                        if let url = DialURL.tel(call) { openURL(url) }
                    } label: {
                        Label(L10n.f("crisis.call", call), systemImage: "phone.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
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
            .navigationTitle(L10n.tr("crisis.title"))
            .navigationBarTitleDisplayMode(.inline)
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
            }
            Section(L10n.tr("country.countries")) {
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
                Text(L10n.tr("country.notListed"))
                    .font(.footnote)
            }
        }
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
