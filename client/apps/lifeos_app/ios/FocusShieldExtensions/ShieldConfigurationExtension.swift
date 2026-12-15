import Foundation
import ManagedSettings
import ManagedSettingsUI
import UIKit

/// ShieldConfiguration extension: renders the system-displayed frosted
/// Obsidian Shield quoting Today's Highlight, remaining focus time and the
/// Pattern Interrupt question (Doc 01 §5-19, Doc 02 §2.2-11, TASK-105).
///
/// The system shield only accepts a `ShieldConfiguration`, so this data
/// source feeds it the same copy and `LifeOSTokens` colors that
/// `ShieldSurfaceView` renders in SwiftUI.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
  private let snapshotStore = HighlightSnapshotStore()

  override func configuration(shielding application: Application)
    -> ShieldConfiguration
  {
    makeConfiguration()
  }

  override func configuration(
    shielding application: Application,
    in category: ActivityCategory
  ) -> ShieldConfiguration {
    makeConfiguration()
  }

  override func configuration(shielding webDomain: WebDomain)
    -> ShieldConfiguration
  {
    makeConfiguration()
  }

  override func configuration(
    shielding webDomain: WebDomain,
    in category: ActivityCategory
  ) -> ShieldConfiguration {
    makeConfiguration()
  }

  /// Builds the shield configuration from the App Group snapshot. Tolerant:
  /// an absent snapshot yields the calm fallback title + question only.
  func makeConfiguration(now: Date = Date()) -> ShieldConfiguration {
    let snapshot = snapshotStore.readSnapshot()
    let copy = ShieldConfigurationBuilder.copy(snapshot: snapshot, now: now)
    let accent = UIColor(LifeOSTokens.pillarHighlight)
    return ShieldConfiguration(
      backgroundBlurStyle: .systemUltraThinMaterialDark,
      backgroundColor: UIColor(LifeOSTokens.surfacesCanvasDark),
      icon: UIImage(systemName: "scope")?.withTintColor(
        accent,
        renderingMode: .alwaysOriginal
      ),
      title: .init(
        text: copy.title,
        color: UIColor(LifeOSTokens.textPrimaryDark)
      ),
      subtitle: .init(
        text: copy.subtitle,
        color: UIColor(LifeOSTokens.textSecondaryDark)
      ),
      primaryButtonLabel: .init(
        text: copy.primaryLabel,
        color: UIColor(LifeOSTokens.textOnAccentDark)
      ),
      primaryButtonBackgroundColor: accent,
      secondaryButtonLabel: .init(
        text: copy.secondaryLabel,
        color: UIColor(LifeOSTokens.textSecondaryDark)
      )
    )
  }
}
