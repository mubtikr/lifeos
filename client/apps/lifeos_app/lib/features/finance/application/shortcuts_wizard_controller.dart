/// Guided iOS Shortcuts Setup Wizard state (T-P5-07, T-W2-04).
///
/// Holds the stepped setup flow (source → automation → preview), template
/// metadata with the bundled fallback catalog, native share-sheet feedback and
/// the no-write dry-run sandbox state machine.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shortcuts_wizard_controller.g.dart';

/// Whether this build can run the iOS Shortcuts setup flow (T-P5-07 platform
/// gate: iOS only; Android/macOS/Windows get an honest unavailable state).
final iosShortcutsSupportedProvider = Provider<bool>((ref) {
  final capabilities = ref.watch(platformCapabilitiesProvider);
  return capabilities.platform == TargetPlatform.iOS;
});

/// Wizard setup step.
enum WizardStep {
  /// Pick a bank / wallet / Apple Pay source.
  source,

  /// Configure the Personal Automation and share the template.
  automation,

  /// Preview the parser through the dry-run sandbox.
  test,
}

/// Template metadata loading lifecycle.
enum TemplatesPhase {
  /// Bundled fallback metadata is showing; the fetch has not completed.
  idle,

  /// Fetching template metadata from the API.
  loading,

  /// API metadata (merged with bundled fallbacks) is ready.
  loaded,

  /// The fetch failed; bundled fallback metadata stays visible with retry.
  failed,
}

/// Native template share-sheet lifecycle.
enum TemplateSharePhase {
  /// Nothing shared yet.
  idle,

  /// The share sheet is opening / the host call is in flight.
  sharing,

  /// The host presented the share sheet for the template.
  shared,

  /// The host could not open the share sheet.
  failed,
}

/// The sandbox box lifecycle.
enum SandboxPhase {
  /// Nothing tested yet.
  idle,

  /// The message field was empty; local validation error.
  invalid,

  /// Waiting for the dry-run response.
  testing,

  /// A dry-run preview is on screen.
  parsed,

  /// The server rejected the text as unparseable (`422 unparseable_sms`).
  unparseable,

  /// The device is offline; the request never reached the API.
  offline,

  /// The dry-run failed for a non-parse reason.
  failed,
}

/// Notification sources plus Apple Pay (instructions only).
const List<String> wizardSourceTypes = [
  'apple_pay',
  'banque_misr',
  'cib',
  'nbe',
  'qnb',
  'instapay',
  'vodafone_cash',
];

/// Wizard screen state.
class ShortcutsWizardState {
  /// Creates the wizard state.
  const ShortcutsWizardState({
    this.step = WizardStep.source,
    this.selectedSource,
    this.templatesPhase = TemplatesPhase.idle,
    this.templates = builtInShortcutTemplates,
    this.templateSharePhase = TemplateSharePhase.idle,
    this.sharedTemplateName,
    this.sandboxPhase = SandboxPhase.idle,
    this.sandboxText = '',
    this.sandboxPreview,
  });

  /// Current setup step.
  final WizardStep step;

  /// Selected source detail, or null before a source is chosen.
  final String? selectedSource;

  /// Template metadata fetch status.
  final TemplatesPhase templatesPhase;

  /// Template metadata (bundled fallback merged with API metadata).
  final List<ShortcutTemplate> templates;

  /// Native share-sheet status for the selected source's template.
  final TemplateSharePhase templateSharePhase;

  /// File name shared by the native host, when [templateSharePhase] is
  /// [TemplateSharePhase.shared].
  final String? sharedTemplateName;

  /// Sandbox box lifecycle phase.
  final SandboxPhase sandboxPhase;

  /// Current sandbox text field value.
  final String sandboxText;

  /// Dry-run preview when [sandboxPhase] is [SandboxPhase.parsed].
  final CaptureDryRunPreview? sandboxPreview;

  /// Looks up template metadata for [type], falling back to the bundled copy.
  ShortcutTemplate? templateFor(String type) {
    for (final template in templates) {
      if (template.type == type) return template;
    }
    return builtInShortcutTemplate(type);
  }

  /// Extra template types supplied by the API beyond the built-in catalog.
  List<ShortcutTemplate> get extraTemplates => [
    for (final template in templates)
      if (!wizardSourceTypes.contains(template.type)) template,
  ];

  /// Returns a copy with selected fields replaced.
  ShortcutsWizardState copyWith({
    WizardStep? step,
    String? selectedSource,
    bool clearSelectedSource = false,
    TemplatesPhase? templatesPhase,
    List<ShortcutTemplate>? templates,
    TemplateSharePhase? templateSharePhase,
    String? sharedTemplateName,
    bool clearSharedTemplateName = false,
    SandboxPhase? sandboxPhase,
    String? sandboxText,
    CaptureDryRunPreview? sandboxPreview,
    bool clearSandboxPreview = false,
  }) => ShortcutsWizardState(
    step: step ?? this.step,
    selectedSource: clearSelectedSource
        ? null
        : (selectedSource ?? this.selectedSource),
    templatesPhase: templatesPhase ?? this.templatesPhase,
    templates: templates ?? this.templates,
    templateSharePhase: templateSharePhase ?? this.templateSharePhase,
    sharedTemplateName: clearSharedTemplateName
        ? null
        : (sharedTemplateName ?? this.sharedTemplateName),
    sandboxPhase: sandboxPhase ?? this.sandboxPhase,
    sandboxText: sandboxText ?? this.sandboxText,
    sandboxPreview: clearSandboxPreview
        ? null
        : (sandboxPreview ?? this.sandboxPreview),
  );
}

/// Drives the wizard steps, template metadata/share flow and dry-run sandbox.
@Riverpod(keepAlive: true)
class ShortcutsWizardController extends _$ShortcutsWizardController {
  bool _initialized = false;
  int _sandboxRequest = 0;

  @override
  ShortcutsWizardState build() => const ShortcutsWizardState();

  /// One-time iOS bootstrap: register AppIntents + review category, flush the
  /// native queue to `/finance/shortcuts/events`, then load template metadata.
  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      try {
        await repository.registerAppIntents();
      } on Object {
        // AppIntents registration is best effort; the wizard still renders.
      }
      try {
        await repository.syncPendingShortcutEvents();
      } on Object {
        // Queued review actions stay in the persisted outbox for the next try.
      }
    } on Object {
      // Missing repository seam: loadTemplates falls back to bundled copy.
    }
    await loadTemplates();
  }

  /// Fetches template metadata, falling back to the bundled catalog on error.
  Future<void> loadTemplates() async {
    state = state.copyWith(templatesPhase: TemplatesPhase.loading);
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final fetched = await repository.listShortcutTemplates();
      state = state.copyWith(
        templatesPhase: TemplatesPhase.loaded,
        templates: _mergeTemplates(fetched),
      );
    } on Object {
      state = state.copyWith(
        templatesPhase: TemplatesPhase.failed,
        templates: builtInShortcutTemplates,
      );
    }
  }

  List<ShortcutTemplate> _mergeTemplates(List<ShortcutTemplate> fetched) {
    final byType = {for (final template in fetched) template.type: template};
    final merged = <ShortcutTemplate>[];
    for (final type in wizardSourceTypes) {
      if (type == 'apple_pay') continue;
      final template = byType[type] ?? builtInShortcutTemplate(type);
      if (template != null) merged.add(template);
    }
    for (final template in fetched) {
      if (!wizardSourceTypes.contains(template.type)) merged.add(template);
    }
    return List.unmodifiable(merged);
  }

  /// Opens a source's automation step, or returns to the sources list with
  /// null.
  void selectSource(String? type) {
    if (type == null) {
      state = state.copyWith(
        step: WizardStep.source,
        clearSelectedSource: true,
        templateSharePhase: TemplateSharePhase.idle,
        clearSharedTemplateName: true,
      );
      return;
    }
    state = state.copyWith(
      selectedSource: type,
      step: WizardStep.automation,
      templateSharePhase: TemplateSharePhase.idle,
      clearSharedTemplateName: true,
    );
  }

  /// Moves to [step]; automation requires a selected source.
  void goToStep(WizardStep step) {
    if (step == WizardStep.automation && state.selectedSource == null) return;
    state = state.copyWith(step: step);
  }

  /// Updates the sandbox text and clears any stale result.
  void updateSandboxText(String text) {
    if (text == state.sandboxText) return;
    _sandboxRequest += 1;
    state = state.copyWith(
      sandboxText: text,
      sandboxPhase: SandboxPhase.idle,
      clearSandboxPreview: true,
    );
  }

  /// Runs the pasted SMS through the no-write dry-run endpoint.
  Future<void> runSandbox() async {
    final text = state.sandboxText.trim();
    final request = ++_sandboxRequest;
    if (text.isEmpty) {
      state = state.copyWith(
        sandboxPhase: SandboxPhase.invalid,
        clearSandboxPreview: true,
      );
      return;
    }
    state = state.copyWith(
      sandboxPhase: SandboxPhase.testing,
      clearSandboxPreview: true,
    );
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final preview = await repository.previewCapture(text);
      if (request != _sandboxRequest) return;
      if (preview.hasErrors) {
        state = state.copyWith(
          sandboxPhase: SandboxPhase.unparseable,
          sandboxPreview: preview,
        );
        return;
      }
      var resolved = preview;
      if (resolved.accountName == null && resolved.accountId != null) {
        try {
          final accounts = await repository.listAccounts();
          if (request != _sandboxRequest) return;
          for (final account in accounts) {
            if (account.id == resolved.accountId) {
              resolved = resolved.withAccountName(account.name);
              break;
            }
          }
        } on Object {
          // The wallet name is a nicety; the preview still shows the guess.
        }
      }
      state = state.copyWith(
        sandboxPhase: SandboxPhase.parsed,
        sandboxPreview: resolved,
      );
    } on FinanceFailure catch (failure) {
      if (request != _sandboxRequest) return;
      final SandboxPhase phase;
      if (failure.kind == FinanceFailureKind.offline) {
        phase = SandboxPhase.offline;
      } else if (failure.isUnparseableSms) {
        phase = SandboxPhase.unparseable;
      } else {
        phase = SandboxPhase.failed;
      }
      state = state.copyWith(
        sandboxPhase: phase,
        clearSandboxPreview: true,
      );
    } on Object {
      if (request != _sandboxRequest) return;
      state = state.copyWith(
        sandboxPhase: SandboxPhase.failed,
        clearSandboxPreview: true,
      );
    }
  }

  /// Opens the native share sheet for the source's template via the host.
  Future<void> shareTemplate(String type) async {
    if (type == 'apple_pay' ||
        state.templateSharePhase == TemplateSharePhase.sharing) {
      return;
    }
    state = state.copyWith(
      templateSharePhase: TemplateSharePhase.sharing,
      clearSharedTemplateName: true,
    );
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final name = await repository.shareShortcutTemplate(type);
      if (state.selectedSource != type) return;
      final trimmed = name.trim();
      state = state.copyWith(
        templateSharePhase: TemplateSharePhase.shared,
        sharedTemplateName: trimmed.isEmpty ? '$type.json' : trimmed,
      );
    } on Object {
      if (state.selectedSource != type) return;
      state = state.copyWith(
        templateSharePhase: TemplateSharePhase.failed,
        clearSharedTemplateName: true,
      );
    }
  }
}
