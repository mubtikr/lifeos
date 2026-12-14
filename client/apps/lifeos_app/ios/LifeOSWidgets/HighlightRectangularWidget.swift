import SwiftUI
import WidgetKit

/// Rectangular Lock Screen widget: Today's Highlight title + status
/// checkbox (Doc 01 §5-14-2, TASK-104). Tokens only.
struct HighlightRectangularWidget: Widget {
  private let kind = "LifeOSHighlightRectangular"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: HighlightWidgetProvider()) { entry in
      HighlightRectangularWidgetView(entry: entry)
    }
    .configurationDisplayName("Today's Highlight")
    .description("Today's Highlight and its status at a glance.")
    .supportedFamilies([.accessoryRectangular])
  }
}

/// The five-state view content of the rectangular widget.
struct HighlightRectangularWidgetView: View {
  let entry: HighlightWidgetEntry

  var body: some View {
    Group {
      if let highlight = entry.highlight {
        populated(highlight)
      } else {
        empty
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .containerBackground(for: .widget) {
      LifeOSTokens.surfacesCanvasDark
    }
  }

  private func populated(_ highlight: HighlightSnapshot.Highlight) -> some View {
    VStack(alignment: .leading, spacing: LifeOSTokens.spaceXs) {
      HStack(alignment: .firstTextBaseline, spacing: LifeOSTokens.spaceXs) {
        Image(
          systemName: highlight.isCompleted
            ? "checkmark.circle.fill"
            : "circle"
        )
        .foregroundStyle(
          highlight.isCompleted
            ? LifeOSTokens.statusPositive
            : LifeOSTokens.pillarHighlight
        )
        Text(highlight.title)
          .font(.headline)
          .lineLimit(2)
          .foregroundStyle(LifeOSTokens.textPrimaryDark)
      }
      HStack(spacing: LifeOSTokens.spaceXs) {
        Text(entry.statusLabel)
          .font(.caption)
          .foregroundStyle(
            highlight.isCompleted
              ? LifeOSTokens.statusPositive
              : LifeOSTokens.textSecondaryDark
          )
        if
          let prayer = entry.nextPrayerName,
          let prayerDate = entry.nextPrayerDate,
          prayerDate > entry.date
        {
          Text(prayer)
            .font(.caption)
            .foregroundStyle(LifeOSTokens.pillarSpiritual)
          Text(timerInterval: entry.date...prayerDate, countsDown: true)
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(LifeOSTokens.textSecondaryDark)
        }
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(highlight.title), \(entry.statusLabel)")
  }

  /// Empty state: purposeful guidance instead of an empty card (Doc 01 §8-3).
  private var empty: some View {
    VStack(alignment: .leading, spacing: LifeOSTokens.spaceXs) {
      Image(systemName: "scope")
        .foregroundStyle(LifeOSTokens.pillarHighlight)
      Text(LifeOSWidgetCopy.emptyHighlight)
        .font(.headline)
        .foregroundStyle(LifeOSTokens.textPrimaryDark)
        .lineLimit(2)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(LifeOSWidgetCopy.emptyHighlight)
  }
}
