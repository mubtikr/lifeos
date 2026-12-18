/// Seam over the TASK-204A Pigeon `FinanceCaptureService` (Doc 07 §3.2-9).
///
/// The wizard's template share sheet and the triage consumer's review-action
/// drain talk to the native host through this interface so widget tests and
/// goldens run on every platform without a native plugin channel.
library;

import 'package:native_bridge/native_bridge.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_capture_host.g.dart';

/// Native finance capture capabilities consumed by the Flutter feature.
abstract interface class FinanceCaptureHost {
  /// Registers AppIntents metadata and the review notification category.
  Future<String> registerAppIntents();

  /// Drains offline-queued shortcut events and pending review actions.
  Future<List<String>> fetchPendingShortcutEvents();

  /// Returns the file URL of the bundled template config for [type].
  Future<String> exportShortcutTemplateUrl(String type);

  /// Presents the native share sheet for the bundled template of [type] and
  /// returns the shared file's name.
  Future<String> shareShortcutTemplate(String type);
}

/// Pigeon-backed host implementation (iOS FinanceIntents host).
class PigeonFinanceCaptureHost implements FinanceCaptureHost {
  /// Creates the host wrapper.
  PigeonFinanceCaptureHost([FinanceCaptureService? service])
    : _service = service ?? FinanceCaptureService();

  final FinanceCaptureService _service;

  @override
  Future<String> registerAppIntents() => _service.registerAppIntents();

  @override
  Future<List<String>> fetchPendingShortcutEvents() =>
      _service.fetchPendingShortcutEvents();

  @override
  Future<String> exportShortcutTemplateUrl(String type) =>
      _service.exportShortcutTemplateUrl(type);

  @override
  Future<String> shareShortcutTemplate(String type) =>
      _service.shareShortcutTemplate(type);
}

/// The host seam provider.
@Riverpod(keepAlive: true)
FinanceCaptureHost financeCaptureHost(Ref ref) => PigeonFinanceCaptureHost();
