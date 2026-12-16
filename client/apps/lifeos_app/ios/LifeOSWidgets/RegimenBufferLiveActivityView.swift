import ActivityKit
import SwiftUI
import WidgetKit

/// Lock Screen + Dynamic Island Live Activity for a running Fasted
/// Coffee/Meal Buffer (Doc 07 §6.7-60, TASK-304B plan D8): Vitality Emerald
/// countdown bar and "Fasted window · Coffee/meal safe in 38m" driven by
/// ActivityKit's system timer text so it keeps ticking on the Lock Screen.
struct RegimenBufferLiveActivityWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: RegimenBufferActivityAttributes.self) { context in
      RegimenBufferLockScreenView(
        regimenName: context.attributes.regimenName,
        state: context.state
      )
      .activityBackgroundTint(LifeOSTokens.surfacesSurfaceDark)
      .activitySystemActionForegroundColor(LifeOSTokens.pillarHealth)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Label {
            Text(LifeOSWidgetCopy.fastedWindowTitle)
              .font(.caption)
              .foregroundStyle(LifeOSTokens.textSecondaryDark)
          } icon: {
            Image(systemName: "cup.and.saucer.fill")
              .foregroundStyle(LifeOSTokens.pillarHealth)
          }
        }
        DynamicIslandExpandedRegion(.trailing) {
          RegimenBufferCountdownText(state: context.state)
            .font(.caption)
            .foregroundStyle(LifeOSTokens.textPrimaryDark)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: LifeOSTokens.spaceXs) {
            Text(context.attributes.regimenName)
              .font(.headline)
              .lineLimit(1)
              .foregroundStyle(LifeOSTokens.textPrimaryDark)
            Text(LifeOSWidgetCopy.fastedWindowBody)
              .font(.caption)
              .foregroundStyle(LifeOSTokens.textSecondaryDark)
            RegimenBufferProgressBar(state: context.state)
          }
          .padding(.horizontal, LifeOSTokens.spaceXs)
        }
      } compactLeading: {
        Image(systemName: "cup.and.saucer.fill")
          .foregroundStyle(LifeOSTokens.pillarHealth)
      } compactTrailing: {
        RegimenBufferCountdownText(state: context.state)
          .font(.caption2)
          .foregroundStyle(LifeOSTokens.textPrimaryDark)
      } minimal: {
        Image(systemName: "cup.and.saucer.fill")
          .foregroundStyle(LifeOSTokens.pillarHealth)
      }
    }
  }
}

/// Lock Screen Live Activity banner.
struct RegimenBufferLockScreenView: View {
  let regimenName: String
  let state: RegimenBufferActivityAttributes.ContentState

  var body: some View {
    VStack(alignment: .leading, spacing: LifeOSTokens.spaceXs) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 0) {
          Text(regimenName)
            .font(.headline)
            .lineLimit(1)
            .foregroundStyle(LifeOSTokens.textPrimaryDark)
          Text(LifeOSWidgetCopy.fastedWindowBody)
            .font(.caption)
            .foregroundStyle(LifeOSTokens.textSecondaryDark)
        }
        Spacer(minLength: LifeOSTokens.spaceXs)
        RegimenBufferCountdownText(state: state)
          .font(.headline)
          .foregroundStyle(LifeOSTokens.pillarHealth)
      }
      RegimenBufferProgressBar(state: state)
    }
    .padding(LifeOSTokens.spaceSm)
  }
}

/// Vitality Emerald linear progress bar for the buffer window.
struct RegimenBufferProgressBar: View {
  let state: RegimenBufferActivityAttributes.ContentState

  var body: some View {
    ProgressView(
      timerInterval: state.takenAt...max(state.safeAt, state.takenAt),
      countsDown: true
    )
    .progressViewStyle(.linear)
    .tint(LifeOSTokens.pillarHealth)
    .labelsHidden()
  }
}

/// Monospaced countdown digits (Doc 01 §4-2 tabular numerals).
struct RegimenBufferCountdownText: View {
  let state: RegimenBufferActivityAttributes.ContentState

  var body: some View {
    Text(
      timerInterval: state.takenAt...max(state.safeAt, state.takenAt),
      countsDown: true
    )
    .monospacedDigit()
  }
}
