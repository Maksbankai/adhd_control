import SwiftData
import SwiftUI

enum Disclaimer {
    static var text: String { text(nil) }
    static func text(_ lang: AppLanguage?) -> String { L10n.tr("disclaimer.text", lang) }
}

struct SafetyView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var showCrisis = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Card {
                    Text(L10n.tr("safety.about"))
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    Text(Disclaimer.text)
                        .font(.body)
                        .foregroundStyle(Color.textPrimary)
                        .accessibilityIdentifier("safety.disclaimer")
                }

                InDangerButton(identifier: "safety.inDanger") { showCrisis = true }

                VStack(spacing: Spacing.s) {
                    NavigationLink {
                        SafetyPlanEditor()
                    } label: {
                        navRow(L10n.tr("safety.myPlan"), symbol: "list.clipboard")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("safety.plan")

                    NavigationLink {
                        TrustedContactsView()
                    } label: {
                        navRow(L10n.tr("safety.trustedPeople"), symbol: "person.2")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("safety.contacts")
                }

                CrisisContentView(showPersonal: true)
            }
            .padding(Spacing.margin)
        }
        .background(Color.bgBase.ignoresSafeArea())
        .navigationTitle(L10n.tr("home.dest.safety"))
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showCrisis) {
            // Explicit injection, like every other crisis presentation site (audit finding 2).
            CrisisScreen()
                .environment(env)
                .modelContainer(env.container)
        }
    }

    private func navRow(_ title: String, symbol: String) -> some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: symbol)
                .frame(width: 28)
                .foregroundStyle(Color.calmPrimary)
                .accessibilityHidden(true)
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(Color.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Spacing.m)
        .frame(minHeight: 52)
        .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Stanley-Brown style safety plan, written when calm. Every field is optional.
struct SafetyPlanEditor: View {
    @Environment(\.modelContext) private var context
    @Query private var plans: [CrisisPlan]

    var body: some View {
        Group {
            if let plan = plans.first {
                SafetyPlanForm(plan: plan)
            } else {
                ProgressView()
                    .onAppear { _ = ProfileStore.crisisPlan(context) }
            }
        }
        .navigationTitle(L10n.tr("safety.myPlan"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SafetyPlanForm: View {
    @Bindable var plan: CrisisPlan
    @Environment(\.modelContext) private var context

    var body: some View {
        Form {
            Section {
                Text(L10n.tr("plan.intro"))
                    .font(.callout)
            }
            field(L10n.tr("plan.q.warningSigns"), L10n.tr("plan.p.warningSigns"), text: $plan.warningSigns, id: "plan.warningSigns")
            field(L10n.tr("plan.q.coping"), L10n.tr("plan.p.coping"), text: $plan.copingSteps, id: "plan.coping")
            field(L10n.tr("plan.q.distractions"), L10n.tr("plan.p.distractions"), text: $plan.distractions, id: "plan.distractions")
            field(L10n.tr("plan.q.people"), L10n.tr("plan.p.namesNumbers"), text: $plan.peopleToAsk, id: "plan.people")
            field(L10n.tr("plan.q.professionals"), L10n.tr("plan.p.namesNumbers"), text: $plan.professionals, id: "plan.professionals")
            field(L10n.tr("plan.q.saferSpace"), L10n.tr("plan.p.saferSpace"), text: $plan.saferSpace, id: "plan.saferSpace")
            field(L10n.tr("plan.q.reasons"), L10n.tr("plan.p.optional"), text: $plan.reasonsToKeepGoing, id: "plan.reasons")
        }
        .onDisappear {
            plan.updatedAt = Date()
            try? context.save()
        }
    }

    private func field(_ title: String, _ prompt: String, text: Binding<String>, id: String) -> some View {
        Section {
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(2...6)
                .accessibilityIdentifier(id)
        } header: {
            Text(title)
        }
    }
}

struct TrustedContactsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TrustedContact.sortIndex) private var contacts: [TrustedContact]
    @State private var name = ""
    @State private var phone = ""
    @State private var canText = true

    var body: some View {
        Form {
            Section {
                Text(L10n.tr("contacts.intro"))
                    .font(.callout)
            }
            Section {
                if contacts.isEmpty {
                    Text(L10n.tr("contacts.empty"))
                        .foregroundStyle(Color.textSecondary)
                }
                ForEach(contacts) { contact in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(contact.name).font(.body.weight(.semibold))
                        Text(contact.phone).font(.footnote).foregroundStyle(Color.textSecondary)
                    }
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(contacts[index]) }
                    try? context.save()
                }
            } header: {
                Text(L10n.tr("contacts.yours"))
            }
            Section {
                TextField(L10n.tr("contacts.name"), text: $name)
                    .textContentType(.name)
                    .accessibilityIdentifier("contact.name")
                TextField(L10n.tr("contacts.phone"), text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .accessibilityIdentifier("contact.phone")
                Toggle(L10n.tr("contacts.canText"), isOn: $canText)
                Button(L10n.tr("common.add")) { add() }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || DialURL.tel(phone) == nil)
                    .accessibilityIdentifier("contact.add")
            } header: {
                Text(L10n.tr("contacts.addSomeone"))
            }
        }
        .navigationTitle(L10n.tr("safety.trustedPeople"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func add() {
        let contact = TrustedContact(name: name.trimmingCharacters(in: .whitespaces),
                                     phone: phone, canText: canText, sortIndex: contacts.count)
        context.insert(contact)
        try? context.save()
        name = ""
        phone = ""
        canText = true
    }
}
