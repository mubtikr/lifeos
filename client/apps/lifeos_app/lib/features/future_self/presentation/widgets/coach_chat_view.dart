/// Interactive Future Self Coach chat: streaming replies, threads, stop,
/// draft preservation, inline cards, weekly review and the composer
/// (TASK-404; Doc 07 §6.4; T-P2-02 / T-W5-03).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/coach_threads_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_card_slot.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_history_sheet.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_message_bubble.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/future_self_time.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the coach chat thread and input bar.
class CoachChatView extends ConsumerStatefulWidget {
  /// Creates the chat view.
  const CoachChatView({super.key});

  @override
  ConsumerState<CoachChatView> createState() => _CoachChatViewState();
}

class _CoachChatViewState extends ConsumerState<CoachChatView> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  CoachQuotaView? _quota;
  bool _weeklyReviewRunning = false;
  bool _weeklyReviewFailed = false;
  WeeklyReviewRunResult? _weeklyReviewResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_loadQuota());
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadQuota() async {
    try {
      final quota = await ref.read(futureSelfGatewayProvider).fetchQuota();
      if (!mounted) return;
      if (quota != _quota) setState(() => _quota = quota);
    } on FutureSelfFailure {
      // Quota is supplementary context; a failed read keeps the last value.
    }
  }

  Future<void> _submit(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || ref.read(coachThreadProvider).sending) return;
    final notifier = ref.read(coachThreadProvider.notifier);
    _controller.clear();
    final ok = await notifier.send(text);
    if (!mounted) return;
    final thread = ref.read(coachThreadProvider);
    if (!ok && thread.failed && _controller.text.trim().isEmpty) {
      // Preserve the failed draft so the user can edit or resend it.
      _controller.text = text;
      _controller.selection = TextSelection.collapsed(offset: text.length);
    }
    unawaited(_loadQuota());
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || ref.read(coachThreadProvider).sending) return;
    unawaited(_submit(text));
  }

  void _sendStarter(String prompt) {
    if (ref.read(coachThreadProvider).sending) return;
    _controller.text = prompt;
    _send();
  }

  Future<void> _retry() async {
    final notifier = ref.read(coachThreadProvider.notifier);
    await notifier.retryLast();
    if (mounted) unawaited(_loadQuota());
  }

  Future<void> _regenerate() async {
    final notifier = ref.read(coachThreadProvider.notifier);
    await notifier.regenerateLast();
    if (mounted) unawaited(_loadQuota());
  }

  void _stop() => ref.read(coachThreadProvider.notifier).stop();

  void _startNewConversation() {
    final notifier = ref.read(coachThreadProvider.notifier);
    if (ref.read(coachThreadProvider).sending) notifier.stop();
    notifier.newConversation();
    ref.read(coachThreadsProvider.notifier).reset();
    _controller.clear();
  }

  Future<void> _runWeeklyReview() async {
    if (_weeklyReviewRunning) return;
    setState(() {
      _weeklyReviewRunning = true;
      _weeklyReviewFailed = false;
      _weeklyReviewResult = null;
    });
    try {
      final result = await ref
          .read(futureSelfGatewayProvider)
          .runWeeklyReview();
      if (!mounted) return;
      setState(() {
        _weeklyReviewRunning = false;
        _weeklyReviewResult = result;
      });
    } on FutureSelfFailure {
      if (!mounted) return;
      setState(() {
        _weeklyReviewRunning = false;
        _weeklyReviewFailed = true;
      });
    }
    if (mounted) unawaited(_loadQuota());
  }

  String? _quotaLabel(BuildContext context, FutureSelfStrings strings) {
    final quota = _quota;
    if (quota == null) return null;
    final remaining = quota.remaining;
    final limit = quota.limit;
    final String? base;
    if (remaining != null && limit != null) {
      base = strings.quotaRemaining(remaining, limit);
    } else if (quota.usedPercent != null) {
      base = strings.quotaUsed(quota.usedPercent!.round().toString());
    } else {
      base = null;
    }
    if (base == null) return null;
    final resetsAt = quota.resetsAt;
    if (resetsAt == null) return base;
    final resetClock = formatFutureSelfClock(context, resetsAt);
    return '$base · ${strings.quotaResets(resetClock)}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final urgent = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final thread = ref.watch(coachThreadProvider);
    final futureSelf = ref.watch(futureSelfControllerProvider);
    final season = switch (futureSelf) {
      AsyncData(value: final FutureSelfData data) =>
        data.snapshot.activeSeasonName.trim(),
      _ => '',
    };
    final quotaLabel = _quotaLabel(context, strings);
    final last = thread.messages.isEmpty ? null : thread.messages.last;
    final hasUser = thread.messages.any(
      (message) => message.role == CoachRole.user,
    );
    final canRegenerate =
        !thread.sending &&
        !thread.failed &&
        last?.role == CoachRole.coach &&
        hasUser;
    final canRetryStopped =
        !thread.sending && thread.stopped && last?.role == CoachRole.user;

    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.coachTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: const ValueKey<String>('future-self-coach-weekly-review'),
                tooltip: strings.runWeeklyReview,
                onPressed: _weeklyReviewRunning
                    ? null
                    : () => unawaited(_runWeeklyReview()),
                icon: const Icon(Icons.auto_awesome_outlined),
              ),
              IconButton(
                key: const ValueKey<String>('future-self-coach-history'),
                tooltip: strings.historyTooltip,
                onPressed: () => unawaited(showCoachHistorySheet(context)),
                icon: const Icon(Icons.history_rounded),
              ),
              IconButton(
                key: const ValueKey<String>('future-self-coach-new'),
                tooltip: strings.newConversation,
                onPressed: _startNewConversation,
                icon: const Icon(Icons.add_comment_outlined),
              ),
            ],
          ),
          if (season.isNotEmpty ||
              quotaLabel != null ||
              thread.threadId != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs / 2,
                children: [
                  if (season.isNotEmpty)
                    _InfoChip(
                      key: const ValueKey<String>('future-self-coach-context'),
                      label: strings.contextSeason(season),
                    ),
                  if (quotaLabel != null)
                    _InfoChip(
                      key: const ValueKey<String>('future-self-coach-quota'),
                      label: quotaLabel,
                    ),
                  if (thread.threadId != null)
                    _InfoChip(
                      key: const ValueKey<String>('future-self-coach-saved'),
                      label: strings.conversationSaved,
                    ),
                ],
              ),
            ),
          if (_weeklyReviewRunning) ...[
            const LoadingShimmer(height: LifeOSTokens.spaceXl),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.weeklyReviewRunning,
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ],
          if (_weeklyReviewResult != null) ...[
            _WeeklyReviewPanel(
              result: _weeklyReviewResult!,
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (_weeklyReviewFailed) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.surfacesElevatedDark
                    : LifeOSTokens.surfacesElevatedLight,
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardMacos,
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(
                  LifeOSTokens.spaceXs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.weeklyReviewError,
                      key: const ValueKey<String>(
                        'future-self-weekly-review-error',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: urgent,
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        key: const ValueKey<String>(
                          'future-self-coach-weekly-review-retry',
                        ),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            LifeOSTokens.spaceTouchTarget,
                            LifeOSTokens.spaceTouchTarget,
                          ),
                          foregroundColor: theme.colorScheme.onSurface,
                        ),
                        onPressed: () => unawaited(_runWeeklyReview()),
                        child: Text(strings.retry),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (thread.messages.isEmpty && !thread.sending) ...[
            Text(
              strings.coachEmptyHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                for (
                  var index = 0;
                  index < strings.starterPrompts.length;
                  index += 1
                )
                  ActionChip(
                    key: ValueKey<String>('future-self-starter-$index'),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(strings.starterPrompts[index]),
                    onPressed: () =>
                        _sendStarter(strings.starterPrompts[index]),
                  ),
              ],
            ),
          ] else ...[
            if (thread.nextCursor != null || thread.historyFailed) ...[
              if (thread.historyFailed)
                Text(
                  strings.coachErrorFor(FutureSelfFailureKind.server),
                  style: theme.textTheme.bodySmall?.copyWith(color: urgent),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const ValueKey<String>(
                    'future-self-coach-load-earlier',
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      LifeOSTokens.spaceTouchTarget,
                      LifeOSTokens.spaceTouchTarget,
                    ),
                    foregroundColor: theme.colorScheme.onSurface,
                  ),
                  onPressed:
                      thread.loadingEarlier ||
                          thread.sending ||
                          thread.nextCursor == null
                      ? null
                      : () => unawaited(
                          ref.read(coachThreadProvider.notifier).loadEarlier(),
                        ),
                  child: Text(strings.loadEarlier),
                ),
              ),
            ],
            if (thread.awaitingFirstToken) ...[
              // The placeholder bubble already renders the thinking hint.
            ],
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: thread.messages.length,
              itemBuilder: (context, index) {
                final message = thread.messages[index];
                return Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: LifeOSTokens.spaceXs,
                  ),
                  child: CoachMessageBubble(
                    key: ValueKey<String>('${message.id}-$index'),
                    message: message,
                  ),
                );
              },
            ),
            if (thread.stopped && last?.role == CoachRole.coach)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: Text(
                  strings.stoppedNote,
                  key: const ValueKey<String>('future-self-coach-stopped'),
                  style: theme.textTheme.labelSmall?.copyWith(color: secondary),
                ),
              ),
            if (canRetryStopped)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: Text(
                  strings.stoppedNote,
                  style: theme.textTheme.labelSmall?.copyWith(color: secondary),
                ),
              ),
          ],
          if (thread.failed)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: DecoratedBox(
                key: const ValueKey<String>('future-self-coach-error'),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.surfacesElevatedDark
                      : LifeOSTokens.surfacesElevatedLight,
                  borderRadius: BorderRadius.circular(
                    LifeOSTokens.radiusCardMacos,
                  ),
                  border: Border.all(
                    color: theme.brightness == Brightness.dark
                        ? LifeOSTokens.surfacesBorderSubtleDark
                        : LifeOSTokens.surfacesBorderSubtleLight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    LifeOSTokens.spaceXs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.coachErrorTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs / 2),
                      Text(
                        strings.coachErrorFor(
                          thread.failureKind,
                          retryAfterSeconds: thread.retryAfterSeconds,
                          resetsAt: thread.resetsAt,
                          retryAtLabel: thread.resetsAt == null
                              ? null
                              : formatFutureSelfClock(
                                  context,
                                  thread.resetsAt!,
                                ),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs / 2),
                      TextButton(
                        key: const ValueKey<String>(
                          'future-self-coach-retry',
                        ),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            LifeOSTokens.spaceTouchTarget,
                            LifeOSTokens.spaceTouchTarget,
                          ),
                          foregroundColor: theme.colorScheme.onSurface,
                        ),
                        onPressed: () => unawaited(_retry()),
                        child: Text(strings.retry),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (canRegenerate)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey<String>('future-self-coach-regenerate'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  foregroundColor: theme.colorScheme.onSurface,
                ),
                onPressed: () => unawaited(_regenerate()),
                child: Text(strings.regenerate),
              ),
            ),
          if (canRetryStopped)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey<String>('future-self-coach-retry'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  foregroundColor: theme.colorScheme.onSurface,
                ),
                onPressed: () => unawaited(_retry()),
                child: Text(strings.retry),
              ),
            ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('future-self-coach-input'),
                  controller: _controller,
                  focusNode: _focusNode,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: strings.coachInputHint,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardMacos,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              if (thread.sending)
                SizedBox(
                  width: LifeOSTokens.spaceTouchTarget,
                  height: LifeOSTokens.spaceTouchTarget,
                  child: IconButton(
                    key: const ValueKey<String>('future-self-coach-stop'),
                    tooltip: strings.stop,
                    onPressed: _stop,
                    icon: const Icon(Icons.stop_circle_outlined),
                  ),
                ),
              SizedBox(
                width: LifeOSTokens.spaceTouchTarget,
                height: LifeOSTokens.spaceTouchTarget,
                child: IconButton(
                  key: const ValueKey<String>('future-self-coach-send'),
                  tooltip: strings.send,
                  onPressed: thread.sending ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: secondary),
        ),
      ),
    );
  }
}

class _WeeklyReviewPanel extends StatelessWidget {
  const _WeeklyReviewPanel({required this.result, required this.strings});

  final WeeklyReviewRunResult result;
  final FutureSelfStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final dark = theme.brightness == Brightness.dark;
    final message = result.message?.trim() ?? '';
    return DecoratedBox(
      key: const ValueKey<String>('future-self-weekly-review-panel'),
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  result.completed
                      ? Icons.check_circle_outline_rounded
                      : Icons.schedule_rounded,
                  size: LifeOSTokens.spaceSm,
                  color: result.completed
                      ? LifeOSTokens.statusPositive
                      : secondary,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    result.completed
                        ? strings.weeklyReviewReady
                        : strings.weeklyReviewDeferred,
                    key: const ValueKey<String>(
                      'future-self-weekly-review-status',
                    ),
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
            if (!result.completed) ...[
              if (_deferredRetryLabel(context) case final retry?)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: LifeOSTokens.spaceXs / 2,
                  ),
                  child: Text(
                    retry,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ),
              if (result.quotaUsedPct != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: LifeOSTokens.spaceXs / 2,
                  ),
                  child: Text(
                    strings.weeklyReviewQuota(
                      result.quotaUsedPct!.round().toString(),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ),
            ],
            if (result.completed && message.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(message, style: theme.textTheme.bodyMedium),
            ],
            if (result.completed)
              for (final card in result.cards) CoachCardSlot(card: card),
          ],
        ),
      ),
    );
  }

  String? _deferredRetryLabel(BuildContext context) {
    final retryAfter = result.retryAfterSeconds;
    if (retryAfter != null && retryAfter > 0) {
      return strings.retryInMinutes((retryAfter / 60).ceil());
    }
    final resetsAt = result.resetsAt;
    if (resetsAt != null) {
      return strings.retryAt(formatFutureSelfClock(context, resetsAt));
    }
    return null;
  }
}
