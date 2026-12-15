import Foundation

/// Copy rendered by the frosted Obsidian Shield (Doc 01 §5-19, TASK-105).
struct ShieldCopy: Equatable, Sendable {
  let title: String
  let subtitle: String
  let remainingText: String?
  let question: String
  let primaryLabel: String
  let secondaryLabel: String
}

/// Pure mapping from the App Group highlight snapshot to the shield copy.
/// Shared by the ShieldConfiguration extension, the SwiftUI preview surface
/// and the Swift test suite.
enum ShieldConfigurationBuilder {
  /// Pattern Interrupt question quoted verbatim from the TASK-105 spec
  /// (Doc 01 §5-19.2).
  static let patternInterruptQuestion =
    "Does opening this move you toward your 3-Year Vision?"
  static let fallbackTitle = "Stay with your Highlight"
  static let primaryLabel = "Return to Highlight"
  static let secondaryLabel = "Emergency 5-Min Unlock"

  static func copy(snapshot: HighlightSnapshot?, now: Date) -> ShieldCopy {
    let remaining = remainingFocusText(snapshot: snapshot, now: now)
    let subtitle: String
    if let remaining {
      subtitle = "\(remaining) · \(patternInterruptQuestion)"
    } else {
      subtitle = patternInterruptQuestion
    }
    return ShieldCopy(
      title: displayTitle(snapshot: snapshot),
      subtitle: subtitle,
      remainingText: remaining,
      question: patternInterruptQuestion,
      primaryLabel: primaryLabel,
      secondaryLabel: secondaryLabel
    )
  }

  /// Today's Highlight title, falling back to the Laser title and then a calm
  /// guidance line when no snapshot is stored (Doc 01 §8-3 empty state).
  static func displayTitle(snapshot: HighlightSnapshot?) -> String {
    let highlight =
      snapshot?.highlight?.title.trimmingCharacters(in: .whitespacesAndNewlines)
      ?? ""
    if !highlight.isEmpty {
      return highlight
    }
    let laser =
      snapshot?.laser?.title.trimmingCharacters(in: .whitespacesAndNewlines)
      ?? ""
    if !laser.isEmpty {
      return laser
    }
    return fallbackTitle
  }

  /// "42m left" / "1h 05m left" / "Focus time complete"; nil when no Laser
  /// end instant is stored.
  static func remainingFocusText(
    snapshot: HighlightSnapshot?,
    now: Date
  ) -> String? {
    guard
      let endsIso = snapshot?.laser?.endsAtIso,
      let ends = LifeOSWidgetDate.parse(endsIso)
    else {
      return nil
    }
    let seconds = ends.timeIntervalSince(now)
    guard seconds > 0 else {
      return "Focus time complete"
    }
    let minutes = Int((seconds + 59) / 60)
    if minutes >= 60 {
      let hours = minutes / 60
      let rest = minutes % 60
      return "\(hours)h \(String(format: "%02d", rest))m left"
    }
    return "\(minutes)m left"
  }
}
