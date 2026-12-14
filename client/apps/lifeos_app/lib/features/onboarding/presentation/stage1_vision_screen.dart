import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_field.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/pillar_copy.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Stage 1 — Stakes & Identity (Doc 01 §5-15.2): the Anti-Vision narrative,
/// the 3-Year Vision across the seven pillars and the Identity Statements.
///
/// Every keystroke autosaves through the controller into the encrypted Drift
/// draft (AC2).
class Stage1VisionScreen extends ConsumerStatefulWidget {
  /// Creates Stage 1.
  const Stage1VisionScreen({required this.draft, super.key});

  /// The current draft answers.
  final OnboardingDraft draft;

  @override
  ConsumerState<Stage1VisionScreen> createState() => _Stage1VisionScreenState();
}

class _Stage1VisionScreenState extends ConsumerState<Stage1VisionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _antiVision;
  late final Map<String, TextEditingController> _vision;
  late final List<TextEditingController> _statements;
  bool _incomplete = false;

  @override
  void initState() {
    super.initState();
    _antiVision = TextEditingController(text: widget.draft.antiVision);
    _vision = {
      for (final pillar in onboardingPillars)
        pillar: TextEditingController(text: widget.draft.vision[pillar] ?? ''),
    };
    final statements = widget.draft.statements.isEmpty
        ? ['']
        : widget.draft.statements;
    _statements = [
      for (final statement in statements)
        TextEditingController(text: statement),
    ];
  }

  @override
  void dispose() {
    _antiVision.dispose();
    for (final controller in _vision.values) {
      controller.dispose();
    }
    for (final controller in _statements) {
      controller.dispose();
    }
    super.dispose();
  }

  void _sync() {
    ref
        .read(onboardingControllerProvider.notifier)
        .patch(
          (draft) => draft.copyWith(
            antiVision: _antiVision.text,
            vision: {
              for (final pillar in onboardingPillars)
                pillar: _vision[pillar]!.text,
            },
            statements: [for (final controller in _statements) controller.text],
          ),
        );
  }

  Future<void> _continue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_statements.any((controller) => controller.text.trim().isNotEmpty)) {
      setState(() => _incomplete = true);
      return;
    }
    setState(() => _incomplete = false);
    final advanced = await ref
        .read(onboardingControllerProvider.notifier)
        .submitStage1();
    if (!advanced && mounted) {
      setState(() => _incomplete = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.onboardingStage1Title,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.onboardingStage1Subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            OnboardingField(
              label: l10n.onboardingAntiVisionLabel,
              hint: l10n.onboardingAntiVisionHint,
              controller: _antiVision,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              onChanged: (_) => _sync(),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? l10n.onboardingFieldRequired
                  : null,
            ),
            Text(l10n.onboardingVisionTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.onboardingVisionHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            for (final pillar in onboardingPillars)
              OnboardingField(
                label: pillarLabel(l10n, pillar),
                controller: _vision[pillar]!,
                maxLines: 2,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => _sync(),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? l10n.onboardingFieldRequired
                    : null,
              ),
            Text(
              l10n.onboardingStatementsTitle,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            for (var index = 0; index < _statements.length; index++)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: OnboardingField(
                      label: l10n.onboardingStatementsTitle,
                      hint: index == 0 ? l10n.onboardingStatementHint : null,
                      controller: _statements[index],
                      onChanged: (_) => _sync(),
                      validator: (value) =>
                          index == 0 && (value ?? '').trim().isEmpty
                          ? l10n.onboardingFieldRequired
                          : null,
                    ),
                  ),
                  if (_statements.length > 1)
                    IconButton(
                      tooltip: l10n.onboardingRemove,
                      onPressed: () => _removeStatement(index),
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: LifeOsTheme.mutedText(theme.brightness),
                      ),
                    ),
                ],
              ),
            if (_statements.length < 10)
              LifeOsTextButton(
                label: l10n.onboardingAddStatement,
                onPressed: _addStatement,
              ),
            if (_incomplete) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                l10n.onboardingStage1Incomplete,
                style: theme.textTheme.bodySmall?.copyWith(
                  // statusWarning only passes AA on Obsidian; Warm Paper uses
                  // the primary text token (Doc 01 §8-15).
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.statusWarning
                      : LifeOSTokens.textPrimaryLight,
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
            LifeOsButton(label: l10n.onboardingContinue, onPressed: _continue),
          ],
        ),
      ),
    );
  }

  void _addStatement() {
    setState(() => _statements.add(TextEditingController()));
    _sync();
  }

  void _removeStatement(int index) {
    setState(() {
      _statements.removeAt(index).dispose();
    });
    _sync();
  }
}
