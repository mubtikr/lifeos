import ActivityKit
import SwiftUI
import WidgetKit

/// Dynamic Island + Lock Screen Live Activity for an active Laser Mode
/// session (Doc 01 §5-14-3, TASK-104): Dawn Gold countdown bar,
/// "Protecting Focus (42m left)" and Pause/Complete AppIntents.
struct LaserLiveActivityWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LaserActivityAttributes.self) { context in
      LaserLockScreenView(
        title: context.attributes.title,
        state: context.state
      )
      .activityBackgroundTint(LifeOSTokens.surfacesSurfaceDark)
      .activitySystemActionForegroundColor(LifeOSTokens.pillarHighlight)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Label {
            Text(LifeOSWidgetCopy.laserTitle)
              .font(.caption)
              .foregroundStyle(LifeOSTokens.textSecondaryDark)
          } icon: {
            Image(systemName: "scope")
              .foregroundStyle(LifeOSTokens.pillarHighlight)
          }
        }
        DynamicIslandExpandedRegion(.trailing) {
          LaserCountdownText(state: context.state)
            .font(.caption)
            .foregroundStyle(LifeOSTokens.textPrimaryDark)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: LifeOSTokens.spaceXs) {
            Text(context.attributes.title)
              .font(.headline)
              .lineLimit(1)
              .foregroundStyle(LifeOSTokens.textPrimaryDark)
            Text(
              context.state.paused
                ? "\(LifeOSWidgetCopy.protectingFocusTitle) · Paused"
                : LifeOSWidgetCopy.protectingFocus(
                  minutes: context.state.remainingMinutes(at: Date())
                )
            )
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(LifeOSTokens.textSecondaryDark)
            LaserProgressBar(state: context.state)
            LaserControlRow(state: context.state)
          }
          .padding(.horizontal, LifeOSTokens.spaceXs)
        }
      } compactLeading: {
        Image(systemName: "scope")
          .foregroundStyle(LifeOSTokens.pillarHighlight)
      } compactTrailing: {
        LaserCountdownText(state: context.state)
          .font(.caption2)
          .foregroundStyle(LifeOSTokens.textPrimaryDark)
      } minimal: {
        Image(systemName: context.state.paused ? "pause.circle" : "scope")
          .foregroundStyle(LifeOSTokens.pillarHighlight)
      }
    }
  }
}

/// Lock Screen Live Activity banner.
struct LaserLockScreenView: View {
  let title: String
  let state: LaserActivityAttributes.ContentState

  var body: some View {
    VStack(alignment: .leading, spacing: LifeOSTokens.spaceXs) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 0) {
          Text(title)
            .font(.headline)
            .lineLimit(1)
            .foregroundStyle(LifeOSTokens.textPrimaryDark)
          Text(
            state.paused
              ? "\(LifeOSWidgetCopy.protectingFocusTitle) · Paused"
              : LifeOSWidgetCopy.protectingFocus(
                minutes: state.remainingMinutes(at: Date())
              )
          )
          .font(.caption)
          .monospacedDigit()
          .foregroundStyle(LifeOSTokens.textSecondaryDark)
        }
        Spacer(minLength: LifeOSTokens.spaceXs)
        LaserCountdownText(state: state)
          .font(.headline)
          .foregroundStyle(LifeOSTokens.pillarHighlight)
      }
      LaserProgressBar(state: state)
      LaserControlRow(state: state)
    }
    .padding(LifeOSTokens.spaceSm)
  }
}

/// Dawn Gold linear progress bar; freezes while paused.
struct LaserProgressBar: View {
  let state: LaserActivityAttributes.ContentState

  var body: some View {
    if state.paused {
      ProgressView(value: state.elapsedFraction(at: Date()))
        .progressViewStyle(.linear)
        .tint(LifeOSTokens.pillarHighlight)
    } else {
      ProgressView(
        timerInterval: state.startedAt...max(state.endsAt, state.startedAt),
        countsDown: true
      )
      .progressViewStyle(.linear)
      .tint(LifeOSTokens.pillarHighlight)
      .labelsHidden()
    }
  }
}

/// Monospaced countdown digits (Doc 01 §4-2 tabular numerals).
struct LaserCountdownText: View {
  let state: LaserActivityAttributes.ContentState

  var body: some View {
    if state.paused {
      Text("\(state.remainingMinutes(at: Date()))m")
        .monospacedDigit()
    } else {
      Text(
        timerInterval: state.startedAt...max(state.endsAt, state.startedAt),
        countsDown: true
      )
      .monospacedDigit()
    }
  }
}

/// Pause / Complete AppIntent buttons with the 48pt token touch target
/// (Doc 01 §8-12).
struct LaserControlRow: View {
  let state: LaserActivityAttributes.ContentState

  var body: some View {
    HStack(spacing: LifeOSTokens.spaceXs) {
      Button(intent: PauseLaserIntent()) {
        Label(LifeOSWidgetCopy.pauseButton, systemImage: "pause.fill")
          .font(.caption.weight(.semibold))
          .frame(
            minWidth: LifeOSTokens.spaceTouchTarget,
            minHeight: LifeOSTokens.spaceTouchTarget
          )
      }
      .buttonStyle(.bordered)
      .tint(LifeOSTokens.pillarSpiritual)
      .disabled(state.paused)

      Button(intent: CompleteLaserIntent()) {
        Label(LifeOSWidgetCopy.completeButton, systemImage: "checkmark")
          .font(.caption.weight(.semibold))
          .frame(
            minWidth: LifeOSTokens.spaceTouchTarget,
            minHeight: LifeOSTokens.spaceTouchTarget
          )
      }
      .buttonStyle(.borderedProminent)
      .tint(LifeOSTokens.pillarHighlight)
    }
  }
}
