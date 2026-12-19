import SwiftData
import SwiftUI

enum Disclaimer {
    static var text: String { text(nil) }
    static func text(_ lang: AppLanguage?) -> String { L10n.tr("disclaimer.text", lang) }
}

struct SafetyView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Card {
                    Text(L10n.tr("safety.about"))
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(Disclaimer.text)
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("safety.disclaimer")
                }

                InDangerButton(identifier: "safety.inDanger") {
                    env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                }

                VStack(spacing: Spacing.s) {
                    Card {
                        NavigationLink {
                            SafetyPlanEditor()
                        } label: {
                            NavigationRow(title: L10n.tr("safety.myPlan"), systemImage: "list.clipboard", showsChevron: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("safety.plan")
                    }

                    Card {
                        NavigationLink {
                            TrustedContactsView()
                        } label: {
                            NavigationRow(title: L10n.tr("safety.trustedPeople"), systemImage: "person.2", showsChevron: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("safety.contacts")
                    }
                }

                CrisisContentView(showPersonal: true)
            }
            .padding(Spacing.margin)
        }
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(L10n.tr("home.dest.safety"))
        .persistentDangerAccess()
        .navigationBarTitleDisplayMode(.inline)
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
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(L10n.tr("safety.myPlan"))
        .persistentDangerAccess()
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
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
            }
            field(L10n.tr("plan.q.warningSigns"), L10n.tr("plan.p.warningSigns"), text: $plan.warningSigns, id: "plan.warningSigns")
            field(L10n.tr("plan.q.coping"), L10n.tr("plan.p.coping"), text: $plan.copingSteps, id: "plan.coping")
            field(L10n.tr("plan.q.distractions"), L10n.tr("plan.p.distractions"), text: $plan.distractions, id: "plan.distractions")
            field(L10n.tr("plan.q.people"), L10n.tr("plan.p.namesNumbers"), text: $plan.peopleToAsk, id: "plan.people")
            field(L10n.tr("plan.q.professionals"), L10n.tr("plan.p.namesNumbers"), text: $plan.professionals, id: "plan.professionals")
            field(L10n.tr("plan.q.saferSpace"), L10n.tr("plan.p.saferSpace"), text: $plan.saferSpace, id: "plan.saferSpace")
            field(L10n.tr("plan.q.reasons"), L10n.tr("plan.p.optional"), text: $plan.reasonsToKeepGoing, id: "plan.reasons")
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary)
        .tint(Color.steady.accentStrong)
        .onDisappear {
            plan.updatedAt = Date()
            try? context.save()
        }
    }

    private func field(_ title: String, _ prompt: String, text: Binding<String>, id: String) -> some View {
        Section {
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(2...6)
                .textRole(.body)
                .steadyField()
                .accessibilityIdentifier(id)
                .listRowBackground(Color.clear)
        } header: {
            SectionHeader(title: title)
        }
    }
}

struct TrustedContactsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TrustedContact.sortIndex) private var contacts: [TrustedContact]
    @State private var name = ""
    @State private var phone = ""
    @State private var canText = true

    private var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && DialURL.tel(phone) != nil
    }

    var body: some View {
        Form {
            Section {
                Text(L10n.tr("contacts.intro"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.steady.surfacePrimary)
            }
            Section {
                if contacts.isEmpty {
                    Text(L10n.tr("contacts.empty"))
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                }
                ForEach(contacts) { contact in
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(contact.name)
                            .textRole(.bodyEmphasis)
                            .foregroundStyle(Color.steady.textPrimary)
                        Text(contact.phone)
                            .textRole(.secondary)
                            .foregroundStyle(Color.steady.textSecondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                    .listRowBackground(Color.steady.surfacePrimary)
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(contacts[index]) }
                    try? context.save()
                }
            } header: {
                SectionHeader(title: L10n.tr("contacts.yours"))
            }
            Section {
                TextField(L10n.tr("contacts.name"), text: $name)
                    .textContentType(.name)
                    .textRole(.body)
                    .steadyField()
                    .accessibilityIdentifier("contact.name")
                    .listRowBackground(Color.clear)
                TextField(L10n.tr("contacts.phone"), text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .textRole(.body)
                    .steadyField()
                    .accessibilityIdentifier("contact.phone")
                    .listRowBackground(Color.clear)
                Toggle(isOn: $canText) {
                    Text(L10n.tr("contacts.canText"))
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .tint(Color.steady.accentStrong)
                .frame(minHeight: HitTarget.minimum)
                .listRowBackground(Color.steady.surfacePrimary)
                Button(L10n.tr("common.add")) { add() }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(!canAdd)
                    .opacity(canAdd ? 1 : 0.5)
                    .accessibilityIdentifier("contact.add")
                    .listRowBackground(Color.clear)
            } header: {
                SectionHeader(title: L10n.tr("contacts.addSomeone"))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .tint(Color.steady.accentStrong)
        .navigationTitle(L10n.tr("safety.trustedPeople"))
        .persistentDangerAccess()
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
