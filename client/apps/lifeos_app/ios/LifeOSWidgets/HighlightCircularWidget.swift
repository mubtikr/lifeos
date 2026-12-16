import SwiftUI
import WidgetKit

/// Circular Lock Screen widget: Day Remaining % ring + Next Prayer countdown
/// (Doc 01 §5-14-1, TASK-104). Tokens only — zero hardcoded colors or spacing.
struct HighlightCircularWidget: Widget {
  private let kind = "LifeOSHighlightCircular"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: HighlightWidgetProvider()) { entry in
      HighlightCircularWidgetView(entry: entry)
    }
    .configurationDisplayName("Day Remaining")
    .description("Today's remaining day ring and the next prayer countdown.")
    .supportedFamilies([.accessoryCircular])
  }
}

/// The five-state view content of the circular widget.
struct HighlightCircularWidgetView: View {
  let entry: HighlightWidgetEntry

  private let ringWidth = LifeOSTokens.spaceUnit / 2

  var body: some View {
    Group {
      if entry.highlight != nil {
        populated
      } else {
        empty
      }
    }
    .containerBackground(for: .widget) {
      LifeOSTokens.surfacesCanvasDark
    }
  }

  private var populated: some View {
    ZStack {
      Circle()
        .stroke(
          LifeOSTokens.pillarSpiritual.opacity(LifeOSTokens.pillarTintAlpha),
          lineWidth: ringWidth
        )
      Circle()
        .trim(from: 0, to: entry.ringFraction)
        .stroke(
          LifeOSTokens.pillarHighlight,
          style: StrokeStyle(lineWidth: ringWidth, lineCap: .round)
        )
        .rotationEffect(.degrees(-90))
      VStack(spacing: 0) {
        Text(entry.percentText)
          .font(.headline)
          .monospacedDigit()
          .foregroundStyle(LifeOSTokens.textPrimaryDark)
        if let prayer = entry.nextPrayerName {
          Text(prayer)
            .font(.caption2)
            .foregroundStyle(LifeOSTokens.pillarSpiritual)
            .lineLimit(1)
          if let prayerDate = entry.nextPrayerDate, prayerDate > entry.date {
            Text(timerInterval: entry.date...prayerDate, countsDown: true)
              .font(.caption2)
              .monospacedDigit()
              .foregroundStyle(LifeOSTokens.textSecondaryDark)
              .lineLimit(1)
              .minimumScaleFactor(0.5)
          }
        }
      }
      .multilineTextAlignment(.center)
      .padding(LifeOSTokens.spaceUnit / 2)
      .minimumScaleFactor(0.6)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "\(entry.percentText) of today remaining, next prayer \(entry.nextPrayerName ?? "")"
    )
  }

  /// Empty state: purposeful guidance instead of a blank dial (Doc 01 §8-3).
  private var empty: some View {
    ZStack {
      Circle()
        .stroke(
          LifeOSTokens.textMutedDark.opacity(LifeOSTokens.pillarTintAlpha),
          lineWidth: ringWidth
        )
      Text(LifeOSWidgetCopy.emptyHighlight)
        .font(.caption2)
        .foregroundStyle(LifeOSTokens.textSecondaryDark)
        .multilineTextAlignment(.center)
        .lineLimit(3)
        .minimumScaleFactor(0.5)
        .padding(LifeOSTokens.spaceUnit / 2)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(LifeOSWidgetCopy.emptyHighlight)
  }
}

// TASK-014 gate proof (temporary): deliberate warning to prove the zero-warning gate fails.
func task014GateProofWarning() {
  let unusedProofValue = 1
}
