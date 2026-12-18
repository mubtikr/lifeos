/// Parse-preview sandbox box for the Shortcuts wizard (T-P5-07, T-W2-04).
///
/// Pastes an Arabic/English SMS and runs the no-write dry-run endpoint
/// (`POST /api/v1/finance/capture/dry-run`), rendering the parser preview
/// (amount, direction, parties, institution, wallet guess and predicted
/// category) without adding anything to the ledger.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Sandbox box: helper text once, a labeled SMS field and the dry-run preview.
class SmsSandboxBox extends ConsumerStatefulWidget {
  /// Creates the sandbox box.
  const SmsSandboxBox({super.key});

  @override
  ConsumerState<SmsSandboxBox> createState() => _SmsSandboxBoxState();
}

class _SmsSandboxBoxState extends ConsumerState<SmsSandboxBox> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: ref.read(shortcutsWizardControllerProvider).sandboxText,
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final state = ref.watch(shortcutsWizardControllerProvider);
    final controller = ref.read(shortcutsWizardControllerProvider.notifier);
    final busy = state.sandboxPhase == SandboxPhase.testing;

    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.sandboxTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.sandboxHint,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: secondary,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  strings.sandboxDryRunNote,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: _textController,
            minLines: 3,
            maxLines: 5,
            onChanged: controller.updateSandboxText,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              labelText: strings.sandboxFieldLabel,
              alignLabelWithHint: true,
              hintText: strings.sandboxHintExample,
              hintMaxLines: 2,
              hintStyle: theme.textTheme.bodyMedium?.copyWith(color: muted),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardIos,
                ),
              ),
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
                vertical: LifeOSTokens.spaceXs,
              ),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            label: strings.sandboxTest,
            onPressed: busy ? null : controller.runSandbox,
          ),
          _SandboxFace(state: state, strings: strings),
        ],
      ),
    );
  }
}

class _SandboxFace extends StatelessWidget {
  const _SandboxFace({required this.state, required this.strings});

  final ShortcutsWizardState state;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final errorColor = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final Widget face;
    switch (state.sandboxPhase) {
      case SandboxPhase.idle:
        face = const SizedBox.shrink();
      case SandboxPhase.invalid:
        face = ErrorStateView(
          title: strings.sandboxEmptyTitle,
          message: strings.sandboxEmptyMessage,
        );
      case SandboxPhase.testing:
        face = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.sandboxTesting,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            const LoadingShimmer(height: 96),
          ],
        );
      case SandboxPhase.offline:
        face = OfflineBanner(message: strings.sandboxOffline);
      case SandboxPhase.unparseable:
        face = ErrorStateView(
          title: strings.sandboxUnparseableTitle,
          message: strings.sandboxUnparseableMessage,
        );
      case SandboxPhase.failed:
        face = ErrorStateView(
          title: strings.sandboxFailedTitle,
          message: strings.sandboxFailedMessage,
          retryLabel: strings.retry,
          onRetry: () => ProviderScope.containerOf(
            context,
          ).read(shortcutsWizardControllerProvider.notifier).runSandbox(),
        );
      case SandboxPhase.parsed:
        final preview = state.sandboxPreview;
        if (preview == null) {
          face = const SizedBox.shrink();
        } else {
          face = _DryRunPreviewCard(
            preview: preview,
            templates: state.templates,
            strings: strings,
            errorColor: errorColor,
          );
        }
    }
    if (state.sandboxPhase == SandboxPhase.idle) return face;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: LifeOSTokens.spaceSm,
      ),
      child: Semantics(liveRegion: true, child: face),
    );
  }
}

class _DryRunPreviewCard extends StatelessWidget {
  const _DryRunPreviewCard({
    required this.preview,
    required this.templates,
    required this.strings,
    required this.errorColor,
  });

  final CaptureDryRunPreview preview;
  final List<ShortcutTemplate> templates;
  final FinanceStrings strings;
  final Color errorColor;

  String? _institutionLabel() {
    final raw = preview.institution?.trim();
    if (raw == null || raw.isEmpty) return null;
    final lower = raw.toLowerCase();
    for (final template in templates) {
      if (template.type == lower ||
          template.displayNameEn.toLowerCase() == lower) {
        return template.localizedName(
          arabic: strings.isArabic,
          fallback: strings.sourceName(template.type),
        );
      }
    }
    final builtIn = builtInShortcutTemplate(lower);
    if (builtIn != null) {
      return builtIn.localizedName(
        arabic: strings.isArabic,
        fallback: strings.sourceName(builtIn.type),
      );
    }
    final mapped = strings.sourceName(lower);
    return mapped == lower ? raw : mapped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final amount = preview.amount;
    final currency = preview.currency?.trim();
    final amountText = amount == null
        ? '—'
        : [
            amount.format(),
            if (currency != null && currency.isNotEmpty) currency,
          ].join(' ');
    final direction = preview.direction?.toLowerCase();
    final directionLabel = switch (direction) {
      'debit' => strings.sandboxDirectionDebit,
      'credit' => strings.sandboxDirectionCredit,
      _ => null,
    };
    final directionColor = direction == 'credit'
        ? LifeOSTokens.statusPositive
        : LifeOSTokens.statusWarning;
    final merchant = preview.merchant?.trim();
    final counterparty = preview.counterparty?.trim();
    final institution = _institutionLabel();
    final accountName = preview.accountName?.trim();
    final bucket = preview.intentBucket;

    return Container(
      padding: const EdgeInsets.all(LifeOSTokens.spaceSm),
      decoration: BoxDecoration(
        color: elevated,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.sandboxAmountLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: LifeOsTabularText(
                          amountText,
                          style: theme.textTheme.titleLarge,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (directionLabel != null) ...[
                const SizedBox(width: LifeOSTokens.spaceXs),
                FinancePill(
                  label: directionLabel,
                  color: directionColor,
                  selected: true,
                ),
              ],
            ],
          ),
          if (merchant != null && merchant.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _PreviewField(
              label: strings.sandboxMerchantLabel,
              value: merchant,
            ),
          ],
          if (counterparty != null && counterparty.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _PreviewField(
              label: strings.sandboxCounterpartyLabel,
              value: counterparty,
            ),
          ],
          if (institution != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _PreviewField(
              label: strings.sandboxInstitutionLabel,
              value: institution,
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          _PreviewField(
            label: strings.sandboxAccountLabel,
            value: (accountName != null && accountName.isNotEmpty)
                ? accountName
                : strings.sandboxAccountUnmatched,
            mutedValue: accountName == null || accountName.isEmpty,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.sandboxBucketLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FinancePill(
              label: bucket == null
                  ? strings.sandboxUnclassified
                  : strings.bucketLabel(bucket),
              color: bucket == null
                  ? LifeOSTokens.textSecondaryDark
                  : bucketColor(bucket),
              selected: bucket != null,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewField extends StatelessWidget {
  const _PreviewField({
    required this.label,
    required this.value,
    this.mutedValue = false,
  });

  final String label;
  final String value;
  final bool mutedValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: mutedValue ? secondary : null,
          ),
        ),
      ],
    );
  }
}
