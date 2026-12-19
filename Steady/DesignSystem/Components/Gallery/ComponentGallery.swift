import SwiftUI

/// Every design-system component in one scroll view. Previews only; never shown in the app.
struct ComponentGallery: View {
    var longText = false
    @State private var intensity: Int? = 6
    @State private var chipOn = true
    @State private var fav = true
    @State private var text = ""

    private var t: (String, String) {
        longText
            ? ("Natychmiastowa pomoc w sytuacji kryzysowej i zagrożenia",
               "Przeprowadzimy cię krok po kroku przez najważniejsze rzeczy do zrobienia teraz")
            : ("I need help now", "Short steps, one at a time")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sectionGap) {
                SectionHeader(title: "Cards")
                HeroCard(title: t.0, subtitle: t.1, identifier: "g.hero") {}
                SafetyPlanCard(title: t.0, status: t.1, identifier: "g.safety") {}
                Card {
                    Text(t.0).textRole(.cardTitle).foregroundStyle(Color.steady.textPrimary)
                    Text(t.1).textRole(.body).foregroundStyle(Color.steady.textSecondary)
                }
                ExerciseCard(title: t.0, metadata: t.1, systemImage: "wind", isFavourite: fav,
                             favouriteLabel: "Favourite", identifier: "g.ex",
                             action: {}, onToggleFavourite: { fav.toggle() })
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                    ToolkitTile(title: t.0, systemImage: "lungs", identifier: "g.t1") {}
                    ToolkitTile(title: "Grounding", systemImage: "leaf", identifier: "g.t2") {}
                }

                SectionHeader(title: "Buttons")
                Button(t.0) {}.buttonStyle(PrimaryButtonStyle())
                Button(t.0) {}.buttonStyle(PrimaryButtonStyle(tint: Color.steady.danger, textColor: Color.steady.onDanger))
                Button(t.0) {}.buttonStyle(SecondaryButtonStyle())
                Button(t.0) {}.buttonStyle(TertiaryButtonStyle())
                Button("Chrome") {}.buttonStyle(ChromeButtonStyle())
                InDangerButton(identifier: "g.d1") {}
                InDangerButton(identifier: "g.d2", style: .outline) {}
                InDangerButton(identifier: "g.d3", compact: true) {}
                DangerToolbarItem(identifier: "g.d4") {}

                SectionHeader(title: "Inputs")
                FlowRows(items: ["Calm", "Anxious", t.0], perRow: 2) { item in
                    ChipButton(title: item, isSelected: chipOn && item == "Calm", identifier: "g.chip.\(item)") {
                        chipOn.toggle()
                    }
                }
                IntensityPicker(selection: $intensity, idPrefix: "g.int", previous: 3)
                TextField("Text field", text: $text).steadyField()

                SectionHeader(title: "Navigation and feedback")
                NavigationRow(title: t.0, subtitle: t.1, systemImage: "gearshape", showsChevron: true)
                ProgressDots(count: 5, index: 2)
                EmptyState(systemImage: "tray", title: t.0, message: t.1, actionTitle: "Add", action: {})
            }
            .padding(Spacing.margin)
        }
        .background(Color.steady.backgroundPrimary)
    }
}

#Preview("Light") {
    ComponentGallery()
}

#Preview("Dark") {
    ComponentGallery().preferredColorScheme(.dark)
}

#Preview("AX5") {
    ComponentGallery().dynamicTypeSize(.accessibility5)
}

#Preview("Long Polish strings") {
    ComponentGallery(longText: true)
}
