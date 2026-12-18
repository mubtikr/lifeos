/// Zakat Lunar Hawl Calculator card (Doc 03 §4.3-10, TASK-401): exact decimal
/// liquid zakatable assets from Module 4 Finance, with a RepaintBoundary
/// around the tabular report readout.
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Inputs + exact report for the Zakat Lunar Hawl Calculator.
class ZakatHawlCard extends StatefulWidget {
  /// Creates the Zakat card.
  const ZakatHawlCard({
    required this.report,
    required this.strings,
    required this.onCalculate,
    super.key,
  });

  /// Last computed report, when the user calculated one.
  final ZakatHawlReport? report;

  /// Localized copy.
  final SpiritualRelationsStrings strings;

  /// Computes the report for validated exact inputs; `true` on success.
  final Future<bool> Function(String anchorDate, String nisabEgp) onCalculate;

  @override
  State<ZakatHawlCard> createState() => _ZakatHawlCardState();
}

enum _ZakatError { none, invalid, failed }

class _ZakatHawlCardState extends State<ZakatHawlCard> {
  final _anchor = TextEditingController();
  final _nisab = TextEditingController();
  bool _busy = false;
  _ZakatError _error = _ZakatError.none;

  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final _amountPattern = RegExp(r'^\d+(\.\d+)?$');

  @override
  void dispose() {
    _anchor.dispose();
    _nisab.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    if (_busy) return;
    final anchor = _anchor.text.trim();
    final nisab = _nisab.text.trim();
    final validDate =
        _datePattern.hasMatch(anchor) && DateTime.tryParse(anchor) != null;
    // Exact decimal string validation only: no floating-point parsing on the
    // Zakat path (Doc 06 §2.3-4).
    final validAmount =
        _amountPattern.hasMatch(nisab) && RegExp('[1-9]').hasMatch(nisab);
    if (!validDate || !validAmount) {
      setState(() => _error = _ZakatError.invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = _ZakatError.none;
    });
    final ok = await widget.onCalculate(anchor, nisab);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = ok ? _ZakatError.none : _ZakatError.failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final report = widget.report;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.zakatTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.zakatGuidance,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: _anchor,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.zakatAnchorHint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              ),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          TextField(
            controller: _nisab,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.zakatNisabHint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              ),
            ),
          ),
          if (_error != _ZakatError.none) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              _error == _ZakatError.invalid
                  ? strings.zakatInvalid
                  : strings.zakatFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.zakatCalculate,
            onPressed: _busy ? null : _calculate,
          ),
          if (report != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            RepaintBoundary(
              child: Semantics(
                container: true,
                label: strings.zakatSemantics(report),
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LifeOsTabularText(
                        report.hawlComplete
                            ? strings.zakatComplete
                            : strings.zakatDaysRemaining(report.daysRemaining),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: LifeOSTokens.pillarSpiritual,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      LifeOsTabularText(
                        strings.zakatNet(
                          formatExactDecimal(report.netZakatable),
                        ),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      Text(
                        strings.zakatBreakdown(
                          formatExactDecimal(report.liquidCash),
                          formatExactDecimal(report.semiLiquid),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      if (report.zakatDue != null)
                        LifeOsTabularText(
                          strings.zakatDue(
                            formatExactDecimal(report.zakatDue!),
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: LifeOSTokens.pillarSpiritual,
                          ),
                        )
                      else if (report.hawlComplete)
                        Text(
                          strings.zakatBelowNisab,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: secondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
