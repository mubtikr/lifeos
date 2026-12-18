/// Export file persistence + platform share sheet seam (T-W7-01).
///
/// The account export is written to the app's documents directory with a
/// Windows-safe timestamped filename, then handed to the OS share sheet via
/// a small `lifeos/export_share` method channel (implemented natively on
/// Android, iOS and macOS). When no native sharer is registered the seam
/// reports [ExportShareUnavailable] so the UI can show calm localized copy
/// while still confirming the saved path.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:path_provider/path_provider.dart';

/// A written export file.
class ExportFile {
  /// Creates the handle.
  const ExportFile({required this.path});

  /// Absolute path of the JSON file.
  final String path;
}

/// Raised when the OS share sheet is unavailable on this platform/build.
class ExportShareUnavailable implements Exception {
  /// Creates the signal.
  const ExportShareUnavailable();
}

/// Seam for writing and sharing the export.
abstract interface class ExportDelivery {
  /// Writes [data] to a JSON file and returns its handle.
  Future<ExportFile> save(Object? data);

  /// Opens the platform share sheet for [file].
  Future<void> share(ExportFile file);
}

/// Default delivery: app documents + `lifeos/export_share` channel.
class FileExportDelivery implements ExportDelivery {
  /// Creates the delivery.
  const FileExportDelivery();

  static const _channel = MethodChannel('lifeos/export_share');

  @override
  Future<ExportFile> save(Object? data) async {
    final dir = await getApplicationDocumentsDirectory();
    // Windows forbids ':' in filenames — the ISO timestamp (with colons)
    // crashed the export on Windows builds (Doc 09 v3.8 platform rule).
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    final file = File('${dir.path}/lifeos-export-$stamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    return ExportFile(path: file.path);
  }

  @override
  Future<void> share(ExportFile file) async {
    try {
      await _channel.invokeMethod<void>('shareFile', {'path': file.path});
    } on MissingPluginException {
      throw const ExportShareUnavailable();
    } on PlatformException {
      throw const ExportShareUnavailable();
    }
  }
}

/// Raised when an export gateway call fails; carries the RFC 7807 code.
class ExportFailure implements Exception {
  /// Creates the failure.
  const ExportFailure(this.code, {this.detail});

  /// Structured server code when present.
  final String? code;

  /// Human-readable server detail when present.
  final String? detail;
}

/// Overridable export delivery (tests substitute an in-memory fake).
final exportDeliveryProvider = Provider<ExportDelivery>(
  (ref) => const FileExportDelivery(),
);

/// Formats bytes as a short human size (`1.2 MB`, `48 KB`).
String formatByteSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KB';
  final mb = kb / 1024;
  return '${mb.toStringAsFixed(1)} MB';
}

/// Maps an arbitrary export error to [SettingsFailure] when possible.
SettingsFailure classifySettingsError(Object error) {
  if (error is SettingsFailure) return error;
  if (error is ExportFailure) {
    return SettingsFailure(
      error.code ?? 'export_failed',
      code: error.code,
      detail: error.detail,
    );
  }
  return const SettingsFailure('unexpected');
}
