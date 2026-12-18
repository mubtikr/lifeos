/// Add Asset and New Upgrade Goal sheets (TASK-503B).
///
/// Both forms validate inline with calm bilingual errors and return `true`
/// after the controller refreshes the overview so the caller can confirm the
/// save with a snackbar.
library;

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

const _assetClasses = <String>[
  'vehicle',
  'real_estate',
  'hardware',
  'investments',
  'digital_ip',
];

/// Opens the Add Asset sheet; resolves `true` when an asset was created.
Future<bool?> showAddAssetSheet(BuildContext context) => showFinanceSheet<bool>(
  context: context,
  builder: (_) => const AddAssetSheet(),
);

/// Opens the New Upgrade Goal sheet; resolves `true` when a goal was saved.
Future<bool?> showAddGoalSheet(
  BuildContext context, {
  required List<AssetDto> assets,
}) => showFinanceSheet<bool>(
  context: context,
  builder: (_) => AddGoalSheet(assets: assets),
);

/// Add tangible asset form.
class AddAssetSheet extends ConsumerStatefulWidget {
  /// Creates the Add Asset sheet.
  const AddAssetSheet({super.key});

  @override
  ConsumerState<AddAssetSheet> createState() => _AddAssetSheetState();
}

class _AddAssetSheetState extends ConsumerState<AddAssetSheet> {
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _purchasePrice = TextEditingController();
  String _assetClass = 'vehicle';
  bool _makeError = false;
  bool _modelError = false;
  bool _yearError = false;
  bool _priceError = false;
  bool _busy = false;
  String? _failure;

  @override
  void dispose() {
    _make.dispose();
    _model.dispose();
    _year.dispose();
    _purchasePrice.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AssetsStrings.of(context);
    final make = _make.text.trim();
    final model = _model.text.trim();
    final yearText = _year.text.trim();
    final priceText = _purchasePrice.text.trim();
    final year = int.tryParse(yearText);
    final price = ExactDecimal.tryParse(priceText);
    final makeError = make.isEmpty;
    final modelError = model.isEmpty;
    final yearError =
        yearText.isNotEmpty && (year == null || year < 1900 || year > 2100);
    final priceError =
        priceText.isEmpty ||
        price == null ||
        price.compareTo(ExactDecimal.zero) <= 0;
    setState(() {
      _makeError = makeError;
      _modelError = modelError;
      _yearError = yearError;
      _priceError = priceError;
      _failure = null;
    });
    if (makeError || modelError || yearError || priceError || _busy) return;
    setState(() => _busy = true);
    final behavior = switch (_assetClass) {
      'vehicle' || 'hardware' => 'depreciating',
      _ => 'appreciating',
    };
    final request = CreateAssetRequest(
      assetClass: _assetClass,
      assetBehavior: behavior,
      make: make,
      model: model,
      year: year,
      purchasePrice: priceText,
      metadata: _assetClass == 'vehicle'
          ? const <String, dynamic>{}
          : <String, dynamic>{'name': '$make $model'.trim()},
    );
    try {
      await ref.read(assetsControllerProvider.notifier).createAsset(request);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AssetsFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = failure.kind == AssetsFailureKind.offline
            ? strings.offlineBanner
            : strings.assetSaveFailed;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = strings.assetSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AssetsStrings.of(context);
    final theme = Theme.of(context);
    return FinanceSheetFrame(
      title: strings.addAssetTitle,
      onClose: _busy ? null : () => Navigator.of(context).pop(false),
      closeTooltip: strings.close,
      children: [
        Text(strings.assetClassField, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final assetClass in _assetClasses)
              FinancePill(
                label: strings.assetClassLabel(assetClass),
                color: LifeOSTokens.pillarFinance,
                selected: _assetClass == assetClass,
                onTap: _busy
                    ? null
                    : () => setState(() => _assetClass = assetClass),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('asset-form-make'),
          controller: _make,
          decoration: InputDecoration(
            labelText: strings.makeField,
            errorText: _makeError ? strings.makeRequired : null,
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('asset-form-model'),
          controller: _model,
          decoration: InputDecoration(
            labelText: strings.modelField,
            errorText: _modelError ? strings.modelRequired : null,
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('asset-form-year'),
          controller: _year,
          decoration: InputDecoration(
            labelText: strings.yearField,
            errorText: _yearError ? strings.invalidYear : null,
          ),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('asset-form-price'),
          controller: _purchasePrice,
          decoration: InputDecoration(
            labelText: strings.purchasePriceField,
            errorText: _priceError ? strings.invalidNumber : null,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        if (_failure != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _failure!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.destructiveText(theme.brightness),
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          key: const ValueKey<String>('asset-form-save'),
          label: strings.save,
          onPressed: _busy ? null : _submit,
          isLoading: _busy,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

/// New upgrade goal form with guardrail evaluation.
class AddGoalSheet extends ConsumerStatefulWidget {
  /// Creates the goal sheet with the assets available for trade-in.
  const AddGoalSheet({required this.assets, super.key});

  /// Assets that can be selected as trade-in.
  final List<AssetDto> assets;

  @override
  ConsumerState<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends ConsumerState<AddGoalSheet> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _essentials = TextEditingController();
  final _income = TextEditingController();
  final _operatingCost = TextEditingController();
  String _tradeInId = '';
  bool _nameError = false;
  bool _targetError = false;
  bool _essentialsError = false;
  bool _incomeError = false;
  bool _operatingError = false;
  bool _busy = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _essentials.dispose();
    _income.dispose();
    _operatingCost.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AssetsStrings.of(context);
    final name = _name.text.trim();
    final targetText = _target.text.trim();
    final essentialsText = _essentials.text.trim();
    final incomeText = _income.text.trim();
    final operatingText = _operatingCost.text.trim();
    final target = ExactDecimal.tryParse(targetText);
    final essentials = ExactDecimal.tryParse(essentialsText);
    final income = ExactDecimal.tryParse(incomeText);
    final operating = ExactDecimal.tryParse(operatingText);
    final nameError = name.isEmpty;
    final targetError =
        target == null || target.compareTo(ExactDecimal.zero) <= 0;
    final essentialsError =
        essentials == null || essentials.compareTo(ExactDecimal.zero) < 0;
    final incomeError =
        income == null || income.compareTo(ExactDecimal.zero) <= 0;
    final operatingError =
        operating == null || operating.compareTo(ExactDecimal.zero) < 0;
    setState(() {
      _nameError = nameError;
      _targetError = targetError;
      _essentialsError = essentialsError;
      _incomeError = incomeError;
      _operatingError = operatingError;
      _failure = null;
    });
    if (nameError ||
        targetError ||
        essentialsError ||
        incomeError ||
        operatingError ||
        _busy) {
      return;
    }
    setState(() => _busy = true);
    final request = CreateAssetGoalRequest(
      targetTitle: name,
      targetMedianPrice: targetText,
      monthlyEssentialExpenses: essentialsText,
      monthlyIncome: incomeText,
      newMonthlyOperatingCost: operatingText,
      tradeInAssetId: _tradeInId.isEmpty ? null : _tradeInId,
    );
    try {
      await ref.read(assetsControllerProvider.notifier).createGoal(request);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AssetsFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = failure.kind == AssetsFailureKind.offline
            ? strings.offlineBanner
            : strings.goalSaveFailed;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = strings.goalSaveFailed;
      });
    }
  }

  String _assetLabel(AssetDto asset) {
    final parts = <String>[
      if (asset.year != null) '${asset.year}',
      if (asset.make?.trim().isNotEmpty ?? false) asset.make!.trim(),
      if (asset.model?.trim().isNotEmpty ?? false) asset.model!.trim(),
    ];
    final strings = AssetsStrings.of(context);
    if (parts.isNotEmpty) return parts.join(' ');
    final metadata = asset.metadata;
    if (metadata is Map) {
      final name = metadata['name'];
      if (name is String && name.trim().isNotEmpty) return name.trim();
    }
    return strings.assetClassLabel(asset.assetClass);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AssetsStrings.of(context);
    final theme = Theme.of(context);
    return FinanceSheetFrame(
      title: strings.addGoalTitle,
      onClose: _busy ? null : () => Navigator.of(context).pop(false),
      closeTooltip: strings.close,
      children: [
        TextField(
          key: const ValueKey<String>('goal-form-name'),
          controller: _name,
          decoration: InputDecoration(
            labelText: strings.goalNameField,
            errorText: _nameError ? strings.nameRequired : null,
          ),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('goal-form-target'),
          controller: _target,
          decoration: InputDecoration(
            labelText: strings.targetPriceField,
            errorText: _targetError ? strings.invalidNumber : null,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        DropdownButtonFormField<String>(
          key: const ValueKey<String>('goal-form-tradein'),
          initialValue: _tradeInId,
          isExpanded: true,
          decoration: InputDecoration(labelText: strings.tradeInField),
          items: [
            DropdownMenuItem(value: '', child: Text(strings.noTradeInOption)),
            for (final asset in widget.assets)
              DropdownMenuItem(
                value: asset.id,
                child: Text(
                  _assetLabel(asset),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: _busy
              ? null
              : (value) => setState(() => _tradeInId = value ?? ''),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('goal-form-essentials'),
          controller: _essentials,
          decoration: InputDecoration(
            labelText: strings.essentialsField,
            errorText: _essentialsError ? strings.invalidNumber : null,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('goal-form-income'),
          controller: _income,
          decoration: InputDecoration(
            labelText: strings.incomeField,
            errorText: _incomeError ? strings.invalidNumber : null,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('goal-form-operating'),
          controller: _operatingCost,
          decoration: InputDecoration(
            labelText: strings.operatingCostField,
            errorText: _operatingError ? strings.invalidNumber : null,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        if (_failure != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _failure!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.destructiveText(theme.brightness),
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          key: const ValueKey<String>('goal-form-save'),
          label: strings.evaluateGoal,
          onPressed: _busy ? null : _submit,
          isLoading: _busy,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
