import SwiftData
import SwiftUI

/// The seven parts of a Stanley-Brown style safety plan.
enum SafetyPlanField: String, CaseIterable, Identifiable {
    case warningSigns, coping, distractions, people, professionals, saferSpace, reasons

    var id: String { rawValue }

    var question: String { L10n.tr("plan.q.\(rawValue)") }

    var shortTitle: String {
        self == .reasons ? L10n.tr("plan.q.reasons") : L10n.tr("plan.row.\(rawValue)")
    }

    var prompt: String {
        switch self {
        case .people, .professionals: return L10n.tr("plan.p.namesNumbers")
        case .reasons: return L10n.tr("plan.p.optional")
        default: return L10n.tr("plan.p.\(rawValue)")
        }
    }

    var keyPath: ReferenceWritableKeyPath<CrisisPlan, String> {
        switch self {
        case .warningSigns: return \.warningSigns
        case .coping: return \.copingSteps
        case .distractions: return \.distractions
        case .people: return \.peopleToAsk
        case .professionals: return \.professionals
        case .saferSpace: return \.saferSpace
        case .reasons: return \.reasonsToKeepGoing
        }
    }

    func value(in plan: CrisisPlan) -> String {
        plan[keyPath: keyPath].trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Written while calm. Every part is optional; tapping one opens a single large field.
struct SafetyPlanView: View {
    @Environment(\.modelContext) private var context
    @Query private var plans: [CrisisPlan]
    @State private var editing: SafetyPlanField?

    var body: some View {
        Screen(title: L10n.tr("safety.myPlan")) {
            Text(L10n.tr("plan.intro")).type(.body).fixedSize(horizontal: false, vertical: true)
            if let plan = plans.first {
                Panel {
                    ForEach(SafetyPlanField.allCases) { field in
                        let text = field.value(in: plan)
                        Button { editing = field } label: {
                            Row(field.shortTitle, subtitle: text, trailing: {
                                SolarIcon(text.isEmpty ? "add-circle-linear" : "pen-new-square-linear", size: 22)
                                    .foregroundStyle(Color.lab.inkSoft)
                            })
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityIdentifier("plan.\(field.rawValue).row")
                    }
                }
                .sheet(item: $editing) { SafetyPlanFieldEditor(plan: plan, field: $0) }
            }
        }
        .onAppear { if plans.isEmpty { _ = ProfileStore.crisisPlan(context) } }
    }
}

private struct SafetyPlanFieldEditor: View {
    let plan: CrisisPlan
    let field: SafetyPlanField
    @Environment(\.modelContext) private var context
    @FocusState private var focused: Bool

    var body: some View {
        EditorSheet(title: field.question, saveIdentifier: "plan.done", onSave: { true }) {
            TextField(field.prompt, text: text, axis: .vertical)
                .lineLimit(5...14)
                .labField()
                .focused($focused)
                .accessibilityIdentifier("plan.\(field.rawValue)")
        }
        .onAppear { focused = true }
        .onDisappear {
            plan.updatedAt = Date()
            try? context.save()
        }
    }

    private var text: Binding<String> {
        Binding(get: { plan[keyPath: field.keyPath] }, set: { plan[keyPath: field.keyPath] = $0 })
    }
}

/// Sheet for writing: title, content, one save button. `onSave` returns true when the sheet may close.
struct EditorSheet<Content: View>: View {
    let title: String
    var canSave = true
    var saveIdentifier = "editor.save"
    let onSave: () -> Bool
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                HStack(alignment: .top, spacing: Space.m) {
                    Text(title)
                        .type(.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(Color.lab.ink)
                            .frame(width: 44, height: 44)
                            .background(Color.lab.mist, in: Circle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel(L10n.tr("common.close"))
                    .accessibilityIdentifier("editor.close")
                }
                content
            }
            .padding(Space.margin)
            .padding(.top, Space.s)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button(L10n.tr("common.save")) { if onSave() { dismiss() } }
                .buttonStyle(MainButtonStyle())
                .disabled(!canSave)
                .accessibilityIdentifier(saveIdentifier)
                .padding(.horizontal, Space.margin)
                .padding(.vertical, Space.s)
                .background(Color.lab.paper.opacity(0.94))
        }
        .background(Color.lab.paper.ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }
}

struct TrustedPeopleView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TrustedContact.sortIndex) private var contacts: [TrustedContact]
    @State private var showAdd = false

    var body: some View {
        Screen(title: L10n.tr("safety.trustedPeople")) {
            Text(L10n.tr(contacts.isEmpty ? "contacts.empty" : "contacts.intro"))
                .type(.body)
                .fixedSize(horizontal: false, vertical: true)
            if !contacts.isEmpty {
                Panel {
                    ForEach(contacts) { contact in
                        Row(contact.name, subtitle: contact.phone, trailing: {
                            Menu {
                                Button(L10n.tr("common.delete"), role: .destructive) {
                                    context.delete(contact)
                                    try? context.save()
                                }
                            } label: {
                                SolarIcon("menu-dots-bold").foregroundStyle(Color.lab.inkSoft)
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel(L10n.f("common.moreFor", contact.name))
                        })
                    }
                }
            }
            Button(L10n.tr("contacts.addSomeone")) { showAdd = true }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("contact.new")
        }
        .sheet(isPresented: $showAdd) { ContactEditor(sortIndex: contacts.count) }
    }
}

private struct ContactEditor: View {
    let sortIndex: Int
    @Environment(\.modelContext) private var context
    @State private var name = ""
    @State private var phone = ""
    @State private var canText = true

    private var cleanName: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        EditorSheet(title: L10n.tr("contacts.addSomeone"),
                    canSave: !cleanName.isEmpty && DialURL.tel(phone) != nil,
                    saveIdentifier: "contact.add") {
            context.insert(TrustedContact(name: cleanName, phone: phone, canText: canText, sortIndex: sortIndex))
            try? context.save()
            return true
        } content: {
            VStack(alignment: .leading, spacing: Space.m) {
                TextField(L10n.tr("contacts.name"), text: $name)
                    .textContentType(.name)
                    .labField()
                    .accessibilityIdentifier("contact.name")
                TextField(L10n.tr("contacts.phone"), text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .labField()
                    .accessibilityIdentifier("contact.phone")
                Panel(note: L10n.tr("contacts.intro")) { SwitchRow(L10n.tr("contacts.canText"), isOn: $canText) }
            }
        }
    }
}

struct SwitchRow: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(title).type(.row).fixedSize(horizontal: false, vertical: true)
        }
        .tint(Color.lab.outline)
        .padding(.horizontal, Space.l)
        .padding(.vertical, Space.m)
        .frame(minHeight: 60)
    }
}
