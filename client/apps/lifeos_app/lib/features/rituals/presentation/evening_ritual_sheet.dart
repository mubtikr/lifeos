/// The 60-second Evening Shutdown & Memory Anchor sheet (TASK-103B, D11;
/// Doc 01 §5-20).
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/anchor_slider.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/blocker_tag_picker.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/memory_photo_row.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/sheet_chrome.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Evening Shutdown sheet, optionally jumping to [step].
Future<void> showEveningRitual(
  BuildContext context, {
  EveningStep step = EveningStep.outcome,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => EveningRitualSheet(initialStep: step),
  );
}

/// The Evening ritual's four steps plus its outcome faces.
class EveningRitualSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const EveningRitualSheet({this.initialStep = EveningStep.outcome, super.key});

  /// The step to open on (the FAB jumps straight to the memory step).
  final EveningStep initialStep;

  @override
  ConsumerState<EveningRitualSheet> createState() => _EveningRitualSheetState();
}

class _EveningRitualSheetState extends ConsumerState<EveningRitualSheet> {
  final _sentenceController = TextEditingController();
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialStep != EveningStep.outcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(eveningRitualProvider.notifier).goTo(widget.initialStep);
      });
    }
  }

  @override
  void dispose() {
    _sentenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(eveningRitualProvider);
    final body = switch (async) {
      AsyncData(:final value) => _content(context, l10n, value),
      AsyncError() => ErrorStateView(
        title: l10n.errorTitle,
        message: l10n.eveningErrorNote,
        retryLabel: l10n.retry,
        onRetry: () => ref.invalidate(eveningRitualProvider),
      ),
      _ => const Column(
        children: [
          LoadingShimmer(height: 24),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: 96),
        ],
      ),
    };
    return RitualSheetSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.eveningTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.ritualBack,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body,
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l10n,
    EveningRitualState value,
  ) {
    if (!_seeded) {
      _seeded = true;
      _sentenceController.text = value.sentence;
    }
    if (value.status == EveningStatus.done) return _done(context, l10n, value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (value.status == EveningStatus.submitting)
          const Padding(
            padding: EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceSm,
            ),
            child: LoadingShimmer(height: 16),
          ),
        if (value.status == EveningStatus.offline) ...[
          OfflineBanner(message: l10n.eveningOfflineNote),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (value.status == EveningStatus.conflict) ...[
          _note(context, l10n.eveningConflictNote),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (value.status == EveningStatus.error) ...[
          _note(context, l10n.eveningErrorNote),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        ...switch (value.step) {
          EveningStep.outcome => _stepOutcome(context, l10n, value),
          EveningStep.feelings => _stepFeelings(context, l10n, value),
          EveningStep.memory => _stepMemory(context, l10n, value),
          EveningStep.review => _stepReview(context, l10n, value),
        },
      ],
    );
  }

  List<Widget> _stepOutcome(
    BuildContext context,
    AppLocalizations l10n,
    EveningRitualState value,
  ) {
    final theme = Theme.of(context);
    return [
      Text(l10n.eveningOutcomeQuestion, style: theme.textTheme.titleSmall),
      const SizedBox(height: LifeOSTokens.spaceSm),
      OutcomePicker(
        selected: value.outcome,
        onSelected: (outcome) => unawaited(
          ref.read(eveningRitualProvider.notifier).chooseOutcome(outcome),
        ),
      ),
      if (value.outcome == HighlightOutcome.partial ||
          value.outcome == HighlightOutcome.no) ...[
        const SizedBox(height: LifeOSTokens.spaceMd),
        Text(l10n.eveningBlockersTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        BlockerTagPicker(
          selected: value.blocker,
          onSelected: (tag) => unawaited(
            ref.read(eveningRitualProvider.notifier).setBlocker(tag),
          ),
        ),
      ],
      const SizedBox(height: LifeOSTokens.spaceMd),
      LifeOsButton(
        label: l10n.ritualContinue,
        onPressed: value.outcome == null
            ? null
            : () => ref
                  .read(eveningRitualProvider.notifier)
                  .goTo(EveningStep.feelings),
      ),
    ];
  }

  List<Widget> _stepFeelings(
    BuildContext context,
    AppLocalizations l10n,
    EveningRitualState value,
  ) {
    final notifier = ref.read(eveningRitualProvider.notifier);
    return [
      Text(
        l10n.eveningFeelingsTitle,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      AnchorSlider(
        label: l10n.eveningEnergy,
        value: value.energy,
        onChanged: (rating) => unawaited(notifier.setEnergy(rating)),
      ),
      AnchorSlider(
        label: l10n.eveningFocus,
        value: value.focus,
        onChanged: (rating) => unawaited(notifier.setFocus(rating)),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      Row(
        children: [
          Flexible(
            child: LifeOsTextButton(
              label: l10n.ritualBack,
              onPressed: () => notifier.goTo(EveningStep.outcome),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: LifeOsButton(
              label: l10n.ritualContinue,
              onPressed: () => notifier.goTo(EveningStep.memory),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _stepMemory(
    BuildContext context,
    AppLocalizations l10n,
    EveningRitualState value,
  ) {
    final theme = Theme.of(context);
    final notifier = ref.read(eveningRitualProvider.notifier);
    return [
      Text(l10n.eveningMemoryTitle, style: theme.textTheme.titleSmall),
      const SizedBox(height: LifeOSTokens.spaceXs),
      TextField(
        controller: _sentenceController,
        maxLines: 3,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(hintText: l10n.eveningMemoryHint),
        onChanged: (text) => unawaited(notifier.setSentence(text)),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      const MemoryPhotoRow(),
      const SizedBox(height: LifeOSTokens.spaceSm),
      Row(
        children: [
          Flexible(
            child: LifeOsTextButton(
              label: l10n.ritualBack,
              onPressed: () => notifier.goTo(EveningStep.feelings),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: LifeOsButton(
              label: l10n.ritualContinue,
              onPressed: value.canSubmit
                  ? () => notifier.goTo(EveningStep.review)
                  : null,
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _stepReview(
    BuildContext context,
    AppLocalizations l10n,
    EveningRitualState value,
  ) {
    final theme = Theme.of(context);
    final notifier = ref.read(eveningRitualProvider.notifier);
    final busy = value.status == EveningStatus.submitting;
    final outcome = switch (value.outcome) {
      HighlightOutcome.yes => l10n.eveningOutcomeYes,
      HighlightOutcome.partial => l10n.eveningOutcomePartial,
      HighlightOutcome.no => l10n.eveningOutcomeNo,
      null => '',
    };
    final blocker = switch (value.blocker) {
      BlockerTag.lowEnergy => l10n.blockerLowEnergy,
      BlockerTag.unplannedWork => l10n.blockerUnplannedWork,
      BlockerTag.distraction => l10n.blockerDistraction,
      null => null,
    };
    return [
      Text(
        '${l10n.eveningOutcomeQuestion} $outcome',
        style: theme.textTheme.titleSmall,
      ),
      if (blocker != null)
        Text(
          blocker,
          style: theme.textTheme.bodySmall?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
      const SizedBox(height: LifeOSTokens.spaceXs),
      LifeOsTabularText(
        '${l10n.eveningEnergy} ${value.energy} · '
        '${l10n.eveningFocus} ${value.focus}',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: LifeOSTokens.spaceXs),
      Text(value.sentence, style: theme.textTheme.bodyMedium),
      const SizedBox(height: LifeOSTokens.spaceMd),
      Row(
        children: [
          Flexible(
            child: LifeOsTextButton(
              label: l10n.ritualBack,
              onPressed: busy ? null : () => notifier.goTo(EveningStep.memory),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: LifeOsButton(
              label: l10n.eveningCloseCta,
              onPressed: busy
                  ? null
                  : () {
                      // Medium impact on the day close (Doc 01 §8-10.1).
                      HapticFeedback.mediumImpact();
                      unawaited(notifier.submit());
                    },
            ),
          ),
        ],
      ),
    ];
  }

  Widget _done(
    BuildContext context,
    AppLocalizations l10n,
    EveningRitualState value,
  ) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.eveningDoneTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          l10n.eveningDoneMessage,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        if (value.photoFailed)
          Text(
            l10n.eveningPhotoFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
        const SizedBox(height: LifeOSTokens.spaceMd),
        LifeOsButton(
          label: l10n.ritualContinue,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }

  Widget _note(BuildContext context, String message) => Text(
    message,
    style: Theme.of(context).textTheme.bodySmall,
  );
}
