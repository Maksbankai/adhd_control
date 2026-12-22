import SwiftData
import SwiftUI

/// Emergency number first, then crisis lines, then the person's own plan and people.
/// Calls and texts go through tel:/sms: links; the app never calls or texts by itself.
struct CrisisContentView: View {
    var showPersonal = true
    @Environment(AppEnvironment.self) private var env
    @Environment(\.openURL) private var openURL
    @Query private var profiles: [UserProfile]
    @Query(sort: \TrustedContact.sortIndex) private var contacts: [TrustedContact]
    @Query private var plans: [CrisisPlan]
    @State private var showCountryPicker = false

    private var personalVisible: Bool { showPersonal && !env.appLock.isLocked }

    var body: some View {
        let info = env.crisisInfo(regionOverride: profiles.first?.regionOverride)
        VStack(alignment: .leading, spacing: Space.xl) {
            emergency(info)
            lines(info)
            VStack(alignment: .leading, spacing: Space.m) {
                heading(L10n.tr("crisis.yourPlan"))
                if personalVisible { personal } else { Note(L10n.tr("crisis.unlockToSee")) }
            }
        }
        .sheet(isPresented: $showCountryPicker) {
            NavigationStack { CountryPickerView() }.environment(env)
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .type(.heading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Emergency number

    private func emergency(_ info: ResolvedCrisisInfo) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(L10n.tr("crisis.immediateDanger"))
                .type(.row)
                .fixedSize(horizontal: false, vertical: true)
            if let first = info.emergency.first {
                Button { call(first.number) } label: {
                    HStack(spacing: Space.m) {
                        SolarIcon("phone-bold", size: 34)
                        Text(L10n.f("crisis.call", first.number))
                            .type(.title, .lab.onDanger)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(Color.lab.onDanger)
                    .padding(Space.xl)
                    .frame(maxWidth: .infinity, minHeight: 104)
                    .background(Color.lab.danger, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(L10n.f("crisis.call", first.number))
                .accessibilityValue(first.number)
                .accessibilityIdentifier("crisis.emergency.call")
                if first.status == .unverified { Note(L10n.tr("crisis.checkNumber")) }
            }
            ForEach(Array(info.emergency.dropFirst().enumerated()), id: \.offset) { index, number in
                Button { call(number.number) } label: {
                    label("phone-bold", L10n.f("crisis.labelledNumber", number.displayLabel(), number.number))
                }
                .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.card))
                .accessibilityValue(number.number)
                .accessibilityIdentifier("crisis.emergency.other.\(index)")
            }
            Note(L10n.tr("crisis.distance"))
            Note(L10n.tr("crisis.callsFromPhone"))
        }
    }

    // MARK: Lines

    private func lines(_ info: ResolvedCrisisInfo) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            heading(L10n.tr("crisis.talkNow"))
            ForEach(Array(info.lines.enumerated()), id: \.offset) { index, line in
                lineCard(line, index: index)
            }
            if let note = info.displayNote() { Note(note) }
            Button { openURL(info.directoryURL) } label: {
                label("global-linear", L10n.tr("crisis.findHelpline"))
            }
            .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.card))
            .accessibilityIdentifier("crisis.findAHelpline")
            Note(regionText(info))
            Button(L10n.tr("crisis.changeCountry")) { showCountryPicker = true }
                .buttonStyle(TextButtonStyle())
                .padding(.leading, -Space.m)
                .accessibilityIdentifier("crisis.changeCountry")
        }
    }

    private func lineCard(_ line: CrisisDirectory.Line, index: Int) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(line.displayName()).type(.row).fixedSize(horizontal: false, vertical: true)
            let details = [line.hours, line.displayNote()].compactMap { $0 }.joined(separator: " · ")
            if !details.isEmpty { Note(details) }
            if line.status == .directory { Note(L10n.tr("crisis.directoryOnly")) }
            if let number = line.call {
                Button { call(number) } label: { label("phone-bold", L10n.f("crisis.call", number)) }
                    .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.mist))
                    .accessibilityValue(number)
                    .accessibilityIdentifier("crisis.line.call.\(index)")
            }
            if let number = line.text {
                Button { text(number, body: line.textBody) } label: {
                    label("chat-round-dots-bold", L10n.f("crisis.text", number))
                }
                .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.mist))
                .accessibilityValue(number)
                .accessibilityIdentifier("crisis.line.text.\(index)")
            }
        }
        .padding(Space.l)
        .background(Color.lab.card, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }

    private func label(_ icon: String, _ title: String) -> some View {
        HStack(spacing: Space.s) {
            SolarIcon(icon, size: 20)
            Text(title)
        }
    }

    // MARK: Own plan and people

    @ViewBuilder
    private var personal: some View {
        ForEach(Array(contacts.enumerated()), id: \.element.id) { index, contact in
            HStack(spacing: Space.s) {
                Text(contact.name)
                    .type(.row)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                RoundIconButton(icon: "phone-bold", label: L10n.f("crisis.callPerson", contact.name),
                                identifier: "crisis.contact.call.\(index)", fill: .lab.mist) { call(contact.phone) }
                if contact.canText {
                    RoundIconButton(icon: "chat-round-dots-bold", label: L10n.f("choose.textContact", contact.name),
                                    identifier: "crisis.contact.text.\(index)", fill: .lab.mist) {
                        text(contact.phone, body: ChooseCopy.supportText)
                    }
                }
            }
            .padding(Space.l)
            .background(Color.lab.card, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
        }
        if let plan = plans.first, !plan.isEmpty {
            Panel {
                ForEach(SafetyPlanField.allCases.filter { !$0.value(in: plan).isEmpty }) { field in
                    Row(field.shortTitle, subtitle: field.value(in: plan))
                }
            }
        } else {
            Note(L10n.tr("crisis.noPlan"))
        }
    }

    private func call(_ number: String) {
        if let url = DialURL.tel(number) { openURL(url) }
    }

    private func text(_ number: String, body: String?) {
        if let url = DialURL.sms(number, body: body) { openURL(url) }
    }

    private func regionText(_ info: ResolvedCrisisInfo) -> String {
        guard let code = info.region else { return L10n.tr("crisis.region.general") }
        let name = L10n.regionName(code)
        if info.isFallback { return L10n.f("crisis.region.none", name) }
        return L10n.f("crisis.region.numbersFor", name, info.verifiedOn ?? "")
    }
}

/// Stand-alone crisis screen behind every SOS button.
struct CrisisScreen: View {
    var showPersonal = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(alignment: .top) {
                    Text(L10n.tr("crisis.title"))
                        .type(.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(Color.lab.ink)
                            .frame(width: 48, height: 48)
                            .background(Color.lab.card, in: Circle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel(L10n.tr("common.close"))
                    .accessibilityIdentifier("crisis.close")
                }
                CrisisContentView(showPersonal: showPersonal)
            }
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
            .padding(Space.margin)
        }
        .background(Color.lab.paper.ignoresSafeArea())
        .statusBarShade(.lab.paper)
        .accessibilityAction(.escape) { dismiss() }
    }
}

struct CountryPickerView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]

    private var regions: [String] {
        env.crisisDirectory.regionCodes.sorted { L10n.regionName($0) < L10n.regionName($1) }
    }

    var body: some View {
        Screen(title: L10n.tr("country.title")) {
            Panel(note: L10n.tr("country.notListed")) {
                option(L10n.tr("country.automatic"), code: nil)
                ForEach(regions, id: \.self) { option(L10n.regionName($0), code: $0) }
            }
        }
    }

    private func option(_ title: String, code: String?) -> some View {
        let on = profiles.first?.regionOverride == code
        return Button {
            (profiles.first ?? ProfileStore.current(context)).regionOverride = code
            try? context.save()
            dismiss()
        } label: {
            Row(title, trailing: {
                if on { Image(systemName: "checkmark").type(.row) }
            })
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("country.\(code ?? "automatic")")
    }
}
