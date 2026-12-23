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
                ScreenHeader(title: L10n.tr("home.dest.safety"))
                    .padding(.bottom, 0)

                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(L10n.tr("safety.about"))
                        .textRole(.listItem)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(Disclaimer.text)
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("safety.disclaimer")
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                InDangerButton(identifier: "safety.inDanger") {
                    env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                }

                VStack(alignment: .leading, spacing: 0) {
                    EditorialDivider()
                    NavigationLink {
                        SafetyPlanEditor()
                    } label: {
                        EditorialRow(title: L10n.tr("safety.myPlan"), showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("safety.plan")
                    EditorialDivider()
                    NavigationLink {
                        TrustedContactsView()
                    } label: {
                        EditorialRow(title: L10n.tr("safety.trustedPeople"), showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("safety.contacts")
                    EditorialDivider()
                }

                CrisisContentView(showPersonal: true)
            }
            .padding(.horizontal, Spacing.margin)
        }
        .editorialScreen(title: L10n.tr("home.dest.safety"))
        .persistentDangerAccess()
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
        .editorialScreen(title: L10n.tr("safety.myPlan"))
        .persistentDangerAccess()
    }
}

private struct SafetyPlanForm: View {
    @Bindable var plan: CrisisPlan
    @Environment(\.modelContext) private var context

    private struct Field: Identifiable {
        let id: String
        let title: String
        let prompt: String
        let text: Binding<String>
    }

    private var fields: [Field] {
        [
            Field(id: "plan.warningSigns", title: L10n.tr("plan.q.warningSigns"),
                  prompt: L10n.tr("plan.p.warningSigns"), text: $plan.warningSigns),
            Field(id: "plan.coping", title: L10n.tr("plan.q.coping"),
                  prompt: L10n.tr("plan.p.coping"), text: $plan.copingSteps),
            Field(id: "plan.distractions", title: L10n.tr("plan.q.distractions"),
                  prompt: L10n.tr("plan.p.distractions"), text: $plan.distractions),
            Field(id: "plan.people", title: L10n.tr("plan.q.people"),
                  prompt: L10n.tr("plan.p.namesNumbers"), text: $plan.peopleToAsk),
            Field(id: "plan.professionals", title: L10n.tr("plan.q.professionals"),
                  prompt: L10n.tr("plan.p.namesNumbers"), text: $plan.professionals),
            Field(id: "plan.saferSpace", title: L10n.tr("plan.q.saferSpace"),
                  prompt: L10n.tr("plan.p.saferSpace"), text: $plan.saferSpace),
            Field(id: "plan.reasons", title: L10n.tr("plan.q.reasons"),
                  prompt: L10n.tr("plan.p.optional"), text: $plan.reasonsToKeepGoing)
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: L10n.tr("safety.myPlan"), kicker: L10n.tr("plan.kicker"))
                Text(L10n.tr("plan.intro"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, Spacing.m)

                EditorialDivider()
                ForEach(Array(fields.enumerated()), id: \.element.id) { index, field in
                    NavigationLink {
                        SafetyPlanFieldEditor(title: field.title, prompt: field.prompt,
                                              text: field.text, identifier: field.id)
                    } label: {
                        EditorialRow(leading: .number(index + 1), title: field.title,
                                     subtitle: preview(field.text.wrappedValue), showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("\(field.id).row")
                    EditorialDivider()
                }
            }
            .padding(.horizontal, Spacing.margin)
        }
        .tint(Color.steady.accentStrong)
        .onDisappear {
            plan.updatedAt = Date()
            try? context.save()
        }
    }

    /// One line of what is filled in, or a quiet hint when the field is still empty.
    private func preview(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return L10n.tr("plan.row.empty") }
        return trimmed.components(separatedBy: .newlines).first ?? trimmed
    }
}

/// Editing screen for one safety-plan field.
private struct SafetyPlanFieldEditor: View {
    let title: String
    let prompt: String
    @Binding var text: String
    let identifier: String
    @Environment(\.modelContext) private var context

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                ScreenHeader(title: title)
                TextField(prompt, text: $text, axis: .vertical)
                    .lineLimit(4...12)
                    .textRole(.body)
                    .steadyField()
                    .accessibilityIdentifier(identifier)
            }
            .padding(.horizontal, Spacing.margin)
        }
        .scrollDismissesKeyboard(.interactively)
        .tint(Color.steady.accentStrong)
        .editorialScreen(title: title)
        .persistentDangerAccess()
        .onDisappear { try? context.save() }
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
