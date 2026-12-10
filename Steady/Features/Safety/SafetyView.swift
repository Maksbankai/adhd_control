import SwiftData
import SwiftUI

enum Disclaimer {
    static let text = "Steady is a practice aid to use alongside care, not treatment. It is not a medical device, not a diagnosis and not an emergency service. It does not monitor you and cannot send help. If you are in danger, call your local emergency number. For ongoing support, talk to a doctor or therapist."
}

struct SafetyView: View {
    @State private var showCrisis = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Card {
                    Text("About this app")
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
                        navRow("My safety plan", symbol: "list.clipboard")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("safety.plan")

                    NavigationLink {
                        TrustedContactsView()
                    } label: {
                        navRow("Trusted people", symbol: "person.2")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("safety.contacts")
                }

                CrisisContentView(showPersonal: true)
            }
            .padding(Spacing.margin)
        }
        .background(Color.bgBase.ignoresSafeArea())
        .navigationTitle("Safety")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen()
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
        .navigationTitle("My safety plan")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SafetyPlanForm: View {
    @Bindable var plan: CrisisPlan
    @Environment(\.modelContext) private var context

    var body: some View {
        Form {
            Section {
                Text("This is your plan. It stays on this device. Fill in only what helps.")
                    .font(.callout)
            }
            field("What are your warning signs?", "Thoughts, feelings, situations", text: $plan.warningSigns, id: "plan.warningSigns")
            field("What can you do on your own to cope?", "For example: walk, music, cold water on hands", text: $plan.copingSteps, id: "plan.coping")
            field("Where can you go, or who can distract you?", "Places and people", text: $plan.distractions, id: "plan.distractions")
            field("Who can you ask for help?", "Names and numbers", text: $plan.peopleToAsk, id: "plan.people")
            field("Professionals or services you can call", "Names and numbers", text: $plan.professionals, id: "plan.professionals")
            field("How could you make your space safer?", "Steps you choose", text: $plan.saferSpace, id: "plan.saferSpace")
            field("Reasons to keep going", "Optional", text: $plan.reasonsToKeepGoing, id: "plan.reasons")
        }
        .onDisappear {
            plan.updatedAt = Date()
            try? context.save()
        }
    }

    private func field(_ title: String, _ prompt: String, text: Binding<String>, id: String) -> some View {
        Section(title) {
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(2...6)
                .accessibilityIdentifier(id)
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
                Text("Type a name and number yourself. Steady does not read your contacts and never sends messages for you.")
                    .font(.callout)
            }
            Section("Your trusted people") {
                if contacts.isEmpty {
                    Text("No one added yet.")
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
            }
            Section("Add someone") {
                TextField("Name", text: $name)
                    .textContentType(.name)
                    .accessibilityIdentifier("contact.name")
                TextField("Phone number", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .accessibilityIdentifier("contact.phone")
                Toggle("Can text this person", isOn: $canText)
                Button("Add") { add() }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || DialURL.tel(phone) == nil)
                    .accessibilityIdentifier("contact.add")
            }
        }
        .navigationTitle("Trusted people")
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
