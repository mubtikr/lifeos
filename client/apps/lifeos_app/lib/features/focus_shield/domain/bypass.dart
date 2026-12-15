/// Laser Mode bypass channel vocabulary and validation (Doc 02 §2.3,
/// TASK-105).
library;

/// The three bypass channels offered when a Laser Mode shield blocks a
/// distraction (Doc 02 §2.3).
enum BypassChannel {
  /// Channel A — 180-second Thermal Delay: a blank timer.
  thermalDelay,

  /// Channel B — Intentionality Friction Audit: type the statement.
  frictionAudit,

  /// Channel C — Emergency 5-Minute Pass: immediate unlock with a reason.
  emergencyPass,
}

/// The mandatory Emergency pass reason categories (Doc 02 §2.3 channel C).
enum BypassReason {
  /// Family.
  family('family'),

  /// Urgent Work.
  urgentWork('urgent_work'),

  /// Financial.
  financial('financial'),

  /// Boredom/Bypass — named honestly so the Sunday audit can see it.
  boredomBypass('boredom_bypass');

  const BypassReason(this.wireCode);

  /// The wire value persisted in the bypass log and sent to the native host.
  final String wireCode;
}

/// Channel A thermal delay length (Doc 02 §2.3).
const thermalDelayDuration = Duration(seconds: 180);

/// Channel C emergency pass length (Doc 02 §2.3, AC2: 300 s).
const emergencyPassDuration = Duration(minutes: 5);

/// The exact opening clause the Intentionality Friction Audit requires
/// (Doc 02 §2.3 channel B).
const frictionStatementPrefix = 'I am actively breaking focus on ';

/// Connector between the Highlight name and the application name.
const frictionStatementConnector = ' in order to open ';

/// Connector before the user's own reason.
const frictionStatementBecause = ' because ';

/// The full sentence pattern shown as guidance (Doc 02 §2.3 channel B).
const frictionStatementTemplate =
    'I am actively breaking focus on [Highlight Name] in order to open '
    '[Application Name] because [Reason].';

/// Validates the Intentionality Friction statement.
///
/// The user must type the mandated sentence with a non-empty Highlight name,
/// application name and reason; the bracketed template placeholders are
/// rejected so the template itself can never be submitted (Doc 02 §2.3).
bool isValidFrictionStatement(String raw) {
  final statement = raw.trim();
  if (!statement.startsWith(frictionStatementPrefix)) {
    return false;
  }
  final rest = statement.substring(frictionStatementPrefix.length);
  final openIndex = rest.indexOf(frictionStatementConnector);
  if (openIndex <= 0) {
    return false;
  }
  if (_containsPlaceholder(rest.substring(0, openIndex))) {
    return false;
  }
  final afterOpen = rest.substring(
    openIndex + frictionStatementConnector.length,
  );
  final becauseIndex = afterOpen.indexOf(frictionStatementBecause);
  if (becauseIndex <= 0) {
    return false;
  }
  if (_containsPlaceholder(afterOpen.substring(0, becauseIndex))) {
    return false;
  }
  final reason = afterOpen
      .substring(becauseIndex + frictionStatementBecause.length)
      .trim();
  if (reason.isEmpty || _containsPlaceholder(reason)) {
    return false;
  }
  return true;
}

bool _containsPlaceholder(String segment) {
  final trimmed = segment.trim();
  return trimmed.isEmpty || trimmed.contains('[') || trimmed.contains(']');
}
