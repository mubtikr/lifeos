/// Add-relative sheet (Silat al-Rahim circles; TASK-401): name, ring, cadence,
/// encrypted care notes and preferred contact style.
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/spiritual_choice_chip.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the add-relative sheet.
Future<void> showAddRelativeSheet(
  BuildContext context, {
  required Future<bool> Function({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  })
  onAdd,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => AddRelativeSheet(onAdd: onAdd),
);

/// The sheet body rendered inside the modal bottom sheet.
class AddRelativeSheet extends StatefulWidget {
  /// Creates the add-relative sheet.
  const AddRelativeSheet({required this.onAdd, super.key});

  /// Persists the relative; `true` closes the sheet.
  final Future<bool> Function({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  })
  onAdd;

  @override
  State<AddRelativeSheet> createState() => _AddRelativeSheetState();
}

class _AddRelativeSheetState extends State<AddRelativeSheet> {
  final _name = TextEditingController();
  final _cadence = TextEditingController();
  final _notes = TextEditingController();
  final _style = TextEditingController();
  Ring _ring = Ring.household;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _cadence.dispose();
    _notes.dispose();
    _style.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final cadenceRaw = _cadence.text.trim();
    final cadence = cadenceRaw.isEmpty ? null : int.tryParse(cadenceRaw);
    final ok = await widget.onAdd(
      name: name,
      ring: _ring,
      cadenceDays: cadence,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      communicationStyle: _style.text.trim().isEmpty
          ? null
          : _style.text.trim(),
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.addRelativeTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _name,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.nameHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardIos,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  strings.ringLabelHint,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs,
                  children: [
                    for (final ring in Ring.values)
                      SpiritualChoiceChip(
                        label: strings.ringLabel(ring),
                        selected: _ring == ring,
                        accent: LifeOSTokens.pillarFamily,
                        onTap: _busy
                            ? null
                            : () => setState(() => _ring = ring),
                      ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _cadence,
                  keyboardType: TextInputType.number,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.cadenceHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardIos,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _notes,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.notesHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardIos,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _style,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.styleHint,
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
                    strings.saveFailed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.statusUrgent
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ],
                const SizedBox(height: LifeOSTokens.spaceSm),
                LifeOsButton(
                  label: strings.addRelative,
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
