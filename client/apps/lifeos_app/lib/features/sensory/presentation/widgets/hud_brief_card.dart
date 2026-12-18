/// Ultra-scannable 3-line pre-meeting / smart glasses HUD brief (TASK-505B;
/// Doc 02 §6.3, Doc 01 §5).
///
/// Designed to stay readable on an iPhone Lock Screen, a macOS popover and
/// future optical waveguide HUDs: (1) Person & role, (2) Last conversation,
/// (3) Open promises in both directions.
library;

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/sensory/application/sensory_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';
import 'package:lifeos_app/features/sensory/l10n/sensory_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Three-line brief card for one person.
class HudBriefCard extends StatelessWidget {
  /// Creates the 3-line brief card.
  const HudBriefCard({required this.brief, super.key});

  /// Brief payload from `GET /api/v1/people/{id}/brief`.
  final BriefDto brief;

  @override
  Widget build(BuildContext context) {
    final strings = SensoryStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final roleText = strings.roleLabel(brief.role, brief.roleLabel);
    final conversation = brief.lastConversation?.trim();
    final lastContact = brief.lastContactAt?.toLocal();
    final owed = [
      for (final promise in brief.openPromises)
        if (isOwedByMeCommitment(promise)) promise,
    ];
    final waiting = [
      for (final promise in brief.openPromises)
        if (isWaitingForCommitment(promise)) promise,
    ];
    final promiseChunks = <String>[
      if (owed.isNotEmpty)
        strings.hudYouOwe(
          owed
              .map((promise) => _bidiIsolate(promise.description.trim()))
              .join(' · '),
        ),
      if (waiting.isNotEmpty)
        strings.hudWaitingFor(
          waiting
              .map((promise) => _bidiIsolate(promise.description.trim()))
              .join(' · '),
        ),
    ];
    final conversationText = conversation == null || conversation.isEmpty
        ? strings.hudNoConversation
        : _bidiIsolate(conversation);
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final accent = dark
        ? LifeOSTokens.pillarInkHighlightDark
        : LifeOSTokens.pillarInkHighlightLight;
    return LifeOsSurface(
      key: const ValueKey<String>('hud-brief-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_outlined, size: 16, color: accent),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  strings.hudEyebrow,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: secondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _HudLine(
            key: const ValueKey<String>('hud-line-person-role'),
            icon: Icons.person_outline_rounded,
            label: strings.hudLinePersonRole,
            sunken: sunken,
            border: border,
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brief.personName,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: LifeOSTokens.space2xs),
                LifeOsTag(
                  label: roleText,
                  tone: LifeOsTagTone.info,
                  icon: Icons.badge_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _HudLine(
            key: const ValueKey<String>('hud-line-last-conversation'),
            icon: Icons.forum_outlined,
            label: strings.hudLineLastConversation,
            sunken: sunken,
            border: border,
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversationText,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: conversation == null || conversation.isEmpty
                        ? secondary
                        : null,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (lastContact != null) ...[
                  const SizedBox(height: LifeOSTokens.space2xs),
                  Text(
                    strings.hudLastContact(
                      LifeOsFormatters.date(context, lastContact),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _HudLine(
            key: const ValueKey<String>('hud-line-open-promises'),
            icon: Icons.handshake_outlined,
            label: strings.hudLineOpenPromises,
            sunken: sunken,
            border: border,
            accent: accent,
            child: Text(
              promiseChunks.isEmpty
                  ? strings.hudNoPromises
                  : promiseChunks.join('\n'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: promiseChunks.isEmpty ? secondary : null,
              ),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

String _bidiIsolate(String value) => '\u2068$value\u2069';

class _HudLine extends StatelessWidget {
  const _HudLine({
    required this.icon,
    required this.label,
    required this.sunken,
    required this.border,
    required this.accent,
    required this.child,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color sunken;
  final Color border;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sunken,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: LifeOSTokens.spaceLg,
              height: LifeOSTokens.spaceLg,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: LifeOSTokens.pillarTintAlpha),
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusControlSmall,
                ),
              ),
              child: Icon(icon, size: 18, color: accent),
            ),
            const SizedBox(width: LifeOSTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.space2xs),
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sheet/dialog body hosting the 3-line brief with loading, empty, populated,
/// offline and error states.
class HudBriefSheet extends ConsumerWidget {
  /// Creates the brief sheet.
  const HudBriefSheet({required this.personId, super.key});

  /// Relationship id passed to `GET /api/v1/people/{id}/brief`.
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = SensoryStrings.of(context);
    final async = ref.watch(personBriefProvider(personId));
    final brief = async.value;
    final error = async.error;
    void retry() => ref.invalidate(personBriefProvider(personId));
    final body = switch (brief) {
      final BriefDto value when !_briefIsEmpty(value) => HudBriefCard(
        brief: value,
      ),
      _ when async.isLoading => const Column(
        key: ValueKey<String>('hud-brief-loading'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoadingShimmer(height: LifeOSTokens.spaceLg),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
        ],
      ),
      _ when error != null && _isOfflineFailure(error) => Column(
        key: const ValueKey<String>('hud-brief-offline'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OfflineBanner(message: strings.hudOffline),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsSecondaryButton(
              label: strings.retry,
              leadingIcon: Icons.refresh_rounded,
              expanded: false,
              onPressed: retry,
            ),
          ),
        ],
      ),
      _ when error != null => ErrorStateView(
        key: const ValueKey<String>('hud-brief-error'),
        title: strings.hudErrorTitle,
        message: strings.hudErrorMessage,
        retryLabel: strings.retry,
        onRetry: retry,
        icon: Icons.cloud_off_outlined,
      ),
      _ => EmptyStateView(
        key: const ValueKey<String>('hud-brief-empty'),
        title: strings.hudEmptyTitle,
        message: strings.hudEmptyMessage,
        actionLabel: strings.close,
        primary: false,
        onAction: () => Navigator.of(context).maybePop(),
        icon: Icons.notes_outlined,
      ),
    };
    return FinanceSheetFrame(
      title: strings.hudTitle,
      closeTooltip: strings.close,
      onClose: () => Navigator.of(context).maybePop(),
      children: [body],
    );
  }

  bool _isOfflineFailure(Object error) =>
      error is SensoryFailure && error.kind == SensoryFailureKind.offline;

  bool _briefIsEmpty(BriefDto brief) {
    final conversation = brief.lastConversation?.trim() ?? '';
    return conversation.isEmpty &&
        brief.openPromises.isEmpty &&
        brief.recentFacts.isEmpty &&
        brief.lastContactAt == null;
  }
}

/// Opens the adaptive 3-line HUD brief sheet (bottom sheet on phones, dialog
/// popover on desktop).
Future<void> showHudBriefSheet(
  BuildContext context, {
  required String personId,
}) {
  return showFinanceSheet<void>(
    context: context,
    builder: (_) => HudBriefSheet(personId: personId),
  );
}
