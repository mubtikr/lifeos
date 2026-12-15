/// Guided iOS Shortcuts Setup Wizard state (TASK-204B plan D3, D15).
///
/// Holds the selected source step, the 1-tap template download feedback and
/// the live Test SMS Parser sandbox state machine.
library;

import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shortcuts_wizard_controller.g.dart';

/// The sandbox box lifecycle.
enum SandboxPhase {
  /// Nothing tested yet — idle hint.
  idle,

  /// Waiting for the capture response.
  testing,

  /// A parsed result is on screen.
  parsed,

  /// The device is offline; the request never reached the API.
  offline,

  /// The message could not be parsed / saved.
  failed,
}

/// Parsed sandbox result ready for display.
class SandboxResult {
  /// Creates a parsed sandbox result.
  const SandboxResult({
    required this.transaction,
    required this.replayed,
    this.walletLabel,
  });

  /// Parsed transaction from the capture pipeline.
  final FinanceTransaction transaction;

  /// True when the deterministic key replayed an earlier capture.
  final bool replayed;

  /// Resolved wallet name when the account is known.
  final String? walletLabel;
}

/// The five notification sources plus Apple Pay (instructions only).
const List<String> wizardSourceTypes = [
  'apple_pay',
  'banque_misr',
  'cib',
  'nbe',
  'instapay',
  'vodafone_cash',
];

/// Wizard screen state.
class ShortcutsWizardState {
  /// Creates the wizard state.
  const ShortcutsWizardState({
    this.selectedSource,
    this.sandboxPhase = SandboxPhase.idle,
    this.sandboxText = '',
    this.sandboxResult,
    this.downloadedTemplateName,
    this.downloadFailed = false,
  });

  /// Selected source detail, or null for the sources list.
  final String? selectedSource;

  /// Sandbox box lifecycle phase.
  final SandboxPhase sandboxPhase;

  /// Current sandbox text field value.
  final String sandboxText;

  /// Parsed result when [sandboxPhase] is [SandboxPhase.parsed].
  final SandboxResult? sandboxResult;

  /// File name of the last exported template, if any.
  final String? downloadedTemplateName;

  /// True when the last export failed on this device.
  final bool downloadFailed;

  /// Returns a copy with selected fields replaced.
  ShortcutsWizardState copyWith({
    String? selectedSource,
    bool clearSelectedSource = false,
    SandboxPhase? sandboxPhase,
    String? sandboxText,
    SandboxResult? sandboxResult,
    bool clearSandboxResult = false,
    String? downloadedTemplateName,
    bool clearDownload = false,
    bool? downloadFailed,
  }) => ShortcutsWizardState(
    selectedSource: clearSelectedSource
        ? null
        : (selectedSource ?? this.selectedSource),
    sandboxPhase: sandboxPhase ?? this.sandboxPhase,
    sandboxText: sandboxText ?? this.sandboxText,
    sandboxResult: clearSandboxResult
        ? null
        : (sandboxResult ?? this.sandboxResult),
    downloadedTemplateName: clearDownload
        ? null
        : (downloadedTemplateName ?? this.downloadedTemplateName),
    downloadFailed: !clearDownload && (downloadFailed ?? this.downloadFailed),
  );
}

/// Drives the wizard navigation, template export and the live sandbox.
@Riverpod(keepAlive: true)
class ShortcutsWizardController extends _$ShortcutsWizardController {
  @override
  ShortcutsWizardState build() => const ShortcutsWizardState();

  /// Opens a source step, or returns to the sources list with null.
  void selectSource(String? type) {
    state = state.copyWith(
      selectedSource: type,
      clearSelectedSource: type == null,
      clearDownload: true,
    );
  }

  /// Updates the sandbox text.
  void updateSandboxText(String text) {
    state = state.copyWith(sandboxText: text);
  }

  /// Runs the pasted SMS through the real capture pipeline (plan D3).
  Future<void> runSandbox() async {
    final text = state.sandboxText.trim();
    if (text.isEmpty) {
      state = state.copyWith(
        sandboxPhase: SandboxPhase.failed,
        clearSandboxResult: true,
      );
      return;
    }
    state = state.copyWith(
      sandboxPhase: SandboxPhase.testing,
      clearSandboxResult: true,
    );
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final outcome = await repository.testParseSms(text);
      String? wallet;
      try {
        final accounts = await repository.listAccounts();
        for (final account in accounts) {
          if (account.id == outcome.transaction.accountId) {
            wallet = account.name;
          }
        }
      } on FinanceFailure {
        // The wallet name is a nicety; the card falls back to Needs Review.
      }
      state = state.copyWith(
        sandboxPhase: SandboxPhase.parsed,
        sandboxResult: SandboxResult(
          transaction: outcome.transaction,
          replayed: outcome.replayed,
          walletLabel: wallet,
        ),
      );
    } on FinanceFailure catch (failure) {
      state = state.copyWith(
        sandboxPhase: failure.kind == FinanceFailureKind.offline
            ? SandboxPhase.offline
            : SandboxPhase.failed,
        clearSandboxResult: true,
      );
    } on Object {
      state = state.copyWith(
        sandboxPhase: SandboxPhase.failed,
        clearSandboxResult: true,
      );
    }
  }

  /// Exports the bundled template config for [type] (1-tap download).
  Future<void> downloadTemplate(String type) async {
    state = state.copyWith(clearDownload: true);
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final url = await repository.exportShortcutTemplateUrl(type);
      final name = url.split('/').last;
      state = state.copyWith(
        downloadedTemplateName: name.isEmpty ? type : name,
      );
    } on Object {
      state = state.copyWith(downloadFailed: true);
    }
  }
}
