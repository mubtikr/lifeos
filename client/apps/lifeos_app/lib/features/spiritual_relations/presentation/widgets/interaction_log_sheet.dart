/// 1-tap interaction logging sheet (visit / call / message / gift; Doc 02
/// §6.3-1, TASK-401). The buttons lock while the request is in flight so a
/// double-tap can never log the same touch twice.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the interaction-log sheet for one contact.
Future<void> showInteractionLogSheet(
  BuildContext context, {
  required String contactName,
  required Future<bool> Function(InteractionType type, String? summary)
  onSelect,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => InteractionLogSheet(
    contactName: contactName,
    onSelect: onSelect,
  ),
);

/// The sheet body rendered inside the modal bottom sheet.
class InteractionLogSheet extends ConsumerStatefulWidget {
  /// Creates the interaction-log sheet.
  const InteractionLogSheet({
    required this.contactName,
    required this.onSelect,
    super.key,
  });

  /// Contact display name for the title.
  final String contactName;

  /// Persists the chosen interaction; `true` closes the sheet.
  final Future<bool> Function(InteractionType type, String? summary) onSelect;

  @override
  ConsumerState<InteractionLogSheet> createState() =>
      _InteractionLogSheetState();
}

class _InteractionLogSheetState extends ConsumerState<InteractionLogSheet> {
  final _summary = TextEditingController();
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _summary.dispose();
    super.dispose();
  }

  Future<void> _select(InteractionType type) async {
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
    final ok = await widget.onSelect(
      type,
      _summary.text.trim().isEmpty ? null : _summary.text.trim(),
    );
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
          padding: EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.logInteractionTitle(widget.contactName),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _summary,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: strings.interactionSummaryHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusCardIos,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              for (final type in InteractionType.values)
                LifeOsTextButton(
                  label: strings.interactionLabel(type),
                  onPressed: _busy ? null : () => _select(type),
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
