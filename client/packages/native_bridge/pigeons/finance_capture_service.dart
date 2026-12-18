// Pigeon contract: iOS Apple Pay + bank SMS Shortcuts capture
// (Doc 07 §3.2-9, Doc 03 §4.2, Doc 06 §2.3-5, TASK-204A).
//
// The Swift host lives in client/apps/lifeos_app/ios/FinanceIntents/ and is
// compiled into the Runner target like HealthBridge, LifeOSWidgets and
// FocusShieldExtensions. The interface stays platform-neutral so a future
// Android NotificationListenerService + SMS broadcast receiver host
// (Doc 03 §4.2-10) implements the same Doc 07 §3.2-9 methods verbatim, plus
// the share-sheet helper added for T-P5-07 / T-W2-04.
//
// Payloads travel as plain JSON strings, mirroring the
// `updateStatusSnapshot(statusJson)` / `updateHighlightSnapshot(snapshotJson)`
// precedent, so the Swift host can keep its App Group queue schema decoupled
// from generated Pigeon datatypes.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/finance_capture_service.g.dart',
    swiftOut: '../../apps/lifeos_app/ios/FinanceIntents/Generated/FinanceCaptureService.g.swift',
    // Distinct error class name: Runner already compiles the other generated
    // service Swift files in the same module, and Pigeon emits one top-level
    // error class per generated file.
    swiftOptions: SwiftOptions(errorClassName: 'FinanceCaptureError'),
  ),
)
/// Apple Pay / SMS Shortcuts capture bridge (Doc 07 §3.2-9, TASK-204A).
@HostApi()
abstract class FinanceCaptureService {
  /// Registers the Shortcuts AppIntents metadata and the interactive
  /// Confirm/Edit review notification category; returns a JSON status.
  @async
  String registerAppIntents();

  /// Drains the App Group SQLite queue: posts pending captures to
  /// `POST /api/v1/finance/capture` idempotently and returns each JSON event
  /// record (including pending review actions recorded from notifications).
  @async
  List<String> fetchPendingShortcutEvents();

  /// Returns the file URL string of the bundled downloadable shortcut
  /// template configuration for [type]: `banque_misr`, `cib`, `nbe`, `qnb`,
  /// `instapay` or `vodafone_cash`.
  @async
  String exportShortcutTemplateUrl(String type);

  /// Resolves the bundled shortcut template configuration for [type] and
  /// presents the native share sheet; returns the shared file's name.
  @async
  String shareShortcutTemplate(String type);
}
