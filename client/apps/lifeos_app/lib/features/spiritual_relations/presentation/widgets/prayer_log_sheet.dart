/// One-tap prayer logging sheet (Doc 02 §6.2-4, TASK-401): choose one of the
/// four execution states for a prayer. The buttons lock while the request is
/// in flight so a double-tap can never submit twice.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the prayer-log sheet for [prayer].
Future<void> showPrayerLogSheet(
  BuildContext context, {
  required PrayerName prayer,
  required Future<bool> Function(PrayerLogStatus status) onSelect,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => PrayerLogSheet(prayer: prayer, onSelect: onSelect),
);

/// The sheet body rendered inside the modal bottom sheet.
class PrayerLogSheet extends ConsumerStatefulWidget {
  /// Creates the prayer-log sheet.
  const PrayerLogSheet({
    required this.prayer,
    required this.onSelect,
    super.key,
  });

  /// Which prayer is being logged.
  final PrayerName prayer;

  /// Persists the chosen status; `true` closes the sheet.
  final Future<bool> Function(PrayerLogStatus status) onSelect;

  @override
  ConsumerState<PrayerLogSheet> createState() => _PrayerLogSheetState();
}

class _PrayerLogSheetState extends ConsumerState<PrayerLogSheet> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _select(PrayerLogStatus status) async {
    if (_busy) return;
    if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
      // Best-effort feedback; never block the tap on the platform channel.
      unawaited(
        HapticFeedback.lightImpact().then<void>(
          (_) {},
          onError: (Object _) {},
        ),
      );
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await widget.onSelect(status);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SpiritualRelationsStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.logPrayerTitle(widget.prayer),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              for (final status in PrayerLogStatus.values)
                LifeOsTextButton(
                  label: strings.statusLabel(status),
                  onPressed: _busy ? null : () => _select(status),
                ),
              if (_failed) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.saveFailed,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: dark
                        ? LifeOSTokens.statusUrgent
                        : LifeOSTokens.textPrimaryLight,
                  ),
                ),
              ],
              LifeOsTextButton(
                label: strings.cancel,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
