/// Convert-to-action sheet (TASK-402B plan D8): turns an owned resource into
/// a 7-day experiment, a micro-habit or a private ClickUp task
/// (Doc 03 §5.2-16 to 18).
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the convert-action sheet for [itemTitle].
Future<void> showConvertActionSheet(
  BuildContext context, {
  required String itemTitle,
  required Future<bool> Function({
    required ConvertTarget target,
    required String title,
    String? notes,
  })
  onConvert,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) =>
      ConvertActionSheet(itemTitle: itemTitle, onConvert: onConvert),
);

/// The sheet body rendered inside the modal bottom sheet.
class ConvertActionSheet extends StatefulWidget {
  /// Creates the convert-action sheet.
  const ConvertActionSheet({
    required this.itemTitle,
    required this.onConvert,
    super.key,
  });

  /// Source owned resource title.
  final String itemTitle;

  /// Persists the conversion; `true` closes the sheet.
  final Future<bool> Function({
    required ConvertTarget target,
    required String title,
    String? notes,
  })
  onConvert;

  @override
  State<ConvertActionSheet> createState() => _ConvertActionSheetState();
}

class _ConvertActionSheetState extends State<ConvertActionSheet> {
  final _notes = TextEditingController();
  ConvertTarget _target = ConvertTarget.sevenDayExperiment;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final notes = _notes.text.trim();
    final ok = await widget.onConvert(
      target: _target,
      title: widget.itemTitle,
      notes: notes.isEmpty ? null : notes,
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
    final strings = KnowledgeStrings.of(context);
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.convertSheetTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.convertSheetCaption(widget.itemTitle),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs,
                  children: [
                    for (final target in ConvertTarget.values)
                      KnowledgeChoiceChip(
                        key: ValueKey<String>('convert-target-${target.name}'),
                        label: strings.convertTargetLabel(target),
                        selected: _target == target,
                        onTap: _busy
                            ? null
                            : () => setState(() => _target = target),
                      ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _notes,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.convertNotesHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardIos,
                      ),
                    ),
                  ),
                ),
                if (_failed) ...[
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    strings.convertFailed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.statusUrgent
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ],
                const SizedBox(height: LifeOSTokens.spaceSm),
                LifeOsButton(
                  label: strings.convertConfirm,
                  onPressed: _busy ? null : _submit,
                ),
                LifeOsTextButton(
                  label: strings.cancel,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
