import SwiftUI
import WidgetKit

@main
struct SteadyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PearlWidget()
        MiniWidget()
        WaitingWidget()
        QuickCalmWidget()
        MyToolkitWidget()
    }
}
