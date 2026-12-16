/// Route constants and entry points for the Health & Habits surfaces.
///
/// The router registration and the Pulse tab wiring live in
/// `lib/core/router/app_router.dart` and `lib/features/today/` — outside the
/// TASK-303B Allowed PR Scope (Doc 08 §4-1), so this PR exports the constants
/// and screens only; follow-up F7 wires them into the shell.
library;

/// Health & Habits route paths (follow-up F7 registers them with go_router).
abstract final class HealthHabitsRoutes {
  /// Health & Habits Deep View path.
  static const String deepViewPath = '/health-habits';
}
