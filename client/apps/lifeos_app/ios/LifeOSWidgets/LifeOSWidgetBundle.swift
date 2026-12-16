import SwiftUI
import WidgetKit

/// The LifeOS widget extension entry point (Doc 01 §5-14, TASK-104):
/// Circular + Rectangular Lock Screen widgets and the Laser Mode Live
/// Activity with its Dynamic Island presentation.
@main
struct LifeOSWidgetBundle: WidgetBundle {
  var body: some Widget {
    HighlightCircularWidget()
    HighlightRectangularWidget()
    LaserLiveActivityWidget()
    RegimenBufferLiveActivityWidget()
  }
}
