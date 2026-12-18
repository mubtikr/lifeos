/// Live "Test SMS Parser" Sandbox Box (Doc 07 §6.2-42, plan D3).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Pastes an Arabic/English SMS, runs the real capture parser and renders the
/// exact parsed amount, source wallet and predicted bucket with RTL safety.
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
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: _textController,
            minLines: 3,
            maxLines: 5,
            onChanged: controller.updateSandboxText,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.sandboxHint,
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
          const SizedBox(height: LifeOSTokens.spaceSm),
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
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    switch (state.sandboxPhase) {
      case SandboxPhase.idle:
        return Text(
          strings.sandboxHint,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        );
      case SandboxPhase.testing:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.sandboxTesting,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            const LoadingShimmer(height: 48),
          ],
        );
      case SandboxPhase.offline:
        return OfflineBanner(message: strings.sandboxOffline);
      case SandboxPhase.failed:
        return ErrorStateView(
          title: strings.sandboxFailedTitle,
          message: strings.sandboxFailedMessage,
        );
      case SandboxPhase.parsed:
        final result = state.sandboxResult;
        if (result == null) {
          return Text(
            strings.sandboxHint,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          );
        }
        final tx = result.transaction;
        final bucket = tx.effectiveBucket;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.amountLabel,
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTabularText(
              '${tx.amount.format()} ${tx.currency}',
              style: theme.textTheme.titleLarge,
              maxLines: 1,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.walletLabel,
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              result.walletLabel ?? strings.needsReview,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.sandboxBucketLabel,
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FinancePill(
                label: bucket == null
                    ? strings.needsReview
                    : strings.bucketLabel(bucket),
                color: bucket == null
                    ? LifeOSTokens.textSecondaryDark
                    : bucketColor(bucket),
                selected: bucket != null,
              ),
            ),
            if (result.replayed) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FinancePill(
                  label: strings.sandboxAlreadyCaptured,
                  color: LifeOSTokens.pillarFinance,
                  selected: true,
                ),
              ),
            ],
          ],
        );
    }
  }
}
