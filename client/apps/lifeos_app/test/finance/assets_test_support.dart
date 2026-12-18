/// Shared fixtures and fakes for the TASK-503B Assets suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';

/// Builds a Money-Pit alert fixture.
MoneyPitDto sampleMoneyPit({
  bool flagged = false,
  String liveMarketValue = '265000',
  String repairRatioPct = '22.64',
  String thresholdPct = '20',
  String trailing12mRepairs = '60000',
}) => MoneyPitDto(
  flagged: flagged,
  liveMarketValue: liveMarketValue,
  repairRatioPct: repairRatioPct,
  thresholdPct: thresholdPct,
  trailing12mRepairs: trailing12mRepairs,
);

/// Builds a maintenance schedule fixture.
MaintenanceDto sampleMaintenance({
  String assetId = 'asset-vehicle',
  String id = 'maint-1',
  String taskName = 'Oil & filter',
  DateTime? nextDueDate,
}) => MaintenanceDto(
  assetId: assetId,
  id: id,
  taskName: taskName,
  nextDueDate: nextDueDate,
  intervalDays: 180,
);

/// Builds an asset fixture.
AssetDto sampleAsset({
  String id = 'asset-vehicle',
  String assetClass = 'vehicle',
  String assetBehavior = 'depreciating',
  String liquidityTier = 'illiquid',
  String? make = 'Hyundai',
  String? model = 'Elantra',
  int? year = 2020,
  String? marketValueLow = '245000',
  String? marketValueMedian = '265000',
  String? marketValueHigh = '290000',
  String monthlyTco = '64000',
  String purchasePrice = '420000',
  bool moneyPitFlagged = true,
  List<String> sourceUrls = const [
    'https://www.dubizzle.com.eg/motors/used-cars/hyundai/elantra',
    'https://www.facebook.com/marketplace/item/123456789',
  ],
  MaintenanceDto? nextMaintenance,
  bool withMaintenance = true,
  Object metadata = const <String, dynamic>{},
}) => AssetDto(
  id: id,
  assetClass: assetClass,
  assetBehavior: assetBehavior,
  liquidityTier: liquidityTier,
  make: make,
  model: model,
  year: year,
  marketValueLow: marketValueLow,
  marketValueMedian: marketValueMedian,
  marketValueHigh: marketValueHigh,
  monthlyTco: monthlyTco,
  purchasePrice: purchasePrice,
  trailing12mRepairs: moneyPitFlagged ? '60000' : '0',
  moneyPit: sampleMoneyPit(
    flagged: moneyPitFlagged,
    liveMarketValue: marketValueMedian ?? '0',
  ),
  sourceUrls: sourceUrls,
  nextMaintenance: withMaintenance
      ? nextMaintenance ??
            sampleMaintenance(nextDueDate: DateTime.utc(2027, 1, 10))
      : null,
  metadata: metadata,
  createdAt: DateTime.utc(2026, 12),
  updatedAt: DateTime.utc(2026, 12, 15),
);

/// Builds a blocked or ready guardrail report fixture.
GuardrailReportDto sampleGuardrailReport({
  bool ready = false,
  bool withTradeIn = true,
}) => ready
    ? GuardrailReportDto(
        assetCapOk: true,
        cashFloorOk: true,
        emergencyCashFloor: '120000',
        incomeBurdenOk: true,
        incomeBurdenPct: '9.2',
        maxSingleAssetValue: '480000',
        monthsToSafeToBuy: 0,
        postPurchaseLiquidCash: '360000',
        safeToBuyLiquidCash: '320000',
        safeToBuyMonthlyIncome: '14000',
        safeToBuyNetWorth: '1600000',
        singleAssetSharePct: '18.5',
        tradeInGap: withTradeIn
            ? TradeInGapDto(
                bufferAmount: '15600',
                bufferPct: '6',
                currentResaleValue: '260000',
                gapBeforeBuffer: '190000',
                netCashGap: '205600',
                targetMedianPrice: '450000',
              )
            : TradeInGapDto(
                bufferAmount: '0',
                bufferPct: '6',
                currentResaleValue: '0',
                gapBeforeBuffer: '0',
                netCashGap: '0',
                targetMedianPrice: '0',
              ),
        verdict: 'READY',
      )
    : GuardrailReportDto(
        assetCapOk: false,
        cashFloorOk: false,
        emergencyCashFloor: '120000',
        incomeBurdenOk: false,
        incomeBurdenPct: '21.5',
        maxSingleAssetValue: '150000',
        monthsToSafeToBuy: 6,
        postPurchaseLiquidCash: '90000',
        reasons: const ['cash_floor', 'asset_cap', 'income_burden'],
        safeToBuyDate: '2027-06-15',
        safeToBuyLiquidCash: '340000',
        safeToBuyMonthlyIncome: '15000',
        safeToBuyNetWorth: '1500000',
        singleAssetSharePct: '35.7',
        tradeInGap: withTradeIn
            ? TradeInGapDto(
                bufferAmount: '15600',
                bufferPct: '6',
                currentResaleValue: '260000',
                gapBeforeBuffer: '190000',
                netCashGap: '205600',
                targetMedianPrice: '450000',
              )
            : TradeInGapDto(
                bufferAmount: '0',
                bufferPct: '6',
                currentResaleValue: '0',
                gapBeforeBuffer: '0',
                netCashGap: '0',
                targetMedianPrice: '0',
              ),
        verdict: 'BLOCKED_OVEREXTENDED',
      );

/// Builds a goal fixture.
AssetGoalDto sampleGoal({
  String id = 'goal-car',
  String title = '2023 Kia Sportage',
  String targetMedianPrice = '450000',
  String? tradeInAssetId = 'asset-vehicle',
  GuardrailReportDto? report,
}) {
  final resolved = report ?? sampleGuardrailReport();
  return AssetGoalDto(
    id: id,
    targetTitle: title,
    targetMedianPrice: targetMedianPrice,
    tradeInAssetId: tradeInAssetId,
    guardrailReport: resolved,
    safeToBuyVerdict: resolved.verdict,
    safeToBuyDate: resolved.safeToBuyDate,
    createdAt: DateTime.utc(2026, 12, 10),
    updatedAt: DateTime.utc(2026, 12, 15),
  );
}

/// Builds the default allocation fixture matching [sampleOverview].
NetWorthAllocationDto sampleAllocation({
  String liquidCash = '350000',
  String businessRunway = '100000',
  String appreciatingAssets = '850000',
  String depreciatingAssets = '265000',
  String totalNetWorth = '1565000',
}) => NetWorthAllocationDto(
  liquidCash: liquidCash,
  businessRunway: businessRunway,
  appreciatingAssets: appreciatingAssets,
  depreciatingAssets: depreciatingAssets,
  totalNetWorth: totalNetWorth,
);

/// Second asset fixture: an appreciating apartment.
AssetDto sampleApartment() => sampleAsset(
  id: 'asset-apartment',
  assetClass: 'real_estate',
  assetBehavior: 'appreciating',
  make: 'Nasr City',
  model: 'Family Apartment',
  year: 2018,
  marketValueLow: '820000',
  marketValueMedian: '850000',
  marketValueHigh: '890000',
  monthlyTco: '0',
  purchasePrice: '700000',
  moneyPitFlagged: false,
  withMaintenance: false,
  sourceUrls: const [
    'https://www.dubizzle.com.eg/properties/apartments/nasr-city',
  ],
  metadata: const <String, dynamic>{'name': 'Nasr City Apartment'},
);

/// Builds the default populated overview.
AssetOverviewDto sampleOverview({
  List<AssetDto>? assets,
  List<AssetGoalDto>? goals,
  NetWorthAllocationDto? allocation,
}) {
  final resolvedAssets = assets ?? [sampleAsset(), sampleApartment()];
  return AssetOverviewDto(
    allocation: allocation ?? sampleAllocation(),
    assets: resolvedAssets,
    goals: goals ?? [sampleGoal()],
  );
}

/// Fake [AssetsGateway] with configurable canned responses and failures.
class FakeAssetsGateway implements AssetsGateway {
  FakeAssetsGateway([AssetOverviewDto? overview])
    : overview = overview ?? sampleOverview();

  AssetOverviewDto overview;
  AssetsFailure? fetchFailure;
  AssetsFailure? refreshValuationFailure;
  AssetsFailure? autoLinkFailure;
  AssetsFailure? createAssetFailure;
  AssetsFailure? createGoalFailure;
  AssetDto? revalueResult;
  AutoLinkResponseDto autoLinkResult = AutoLinkResponseDto(
    linkedTransactionIds: const ['tx-fuel', 'tx-mechanic'],
    skippedCount: 1,
  );
  int fetchCalls = 0;
  final List<String> revalueCalls = [];
  final List<String> autoLinkCalls = [];
  final List<CreateAssetRequest> createAssetRequests = [];
  final List<CreateAssetGoalRequest> createGoalRequests = [];
  final List<GuardrailEvaluateRequest> guardrailRequests = [];

  @override
  Future<AssetOverviewDto> fetchOverview() async {
    fetchCalls += 1;
    final failure = fetchFailure;
    if (failure != null) throw failure;
    return overview;
  }

  @override
  Future<AssetDto> refreshValuation(String assetId) async {
    revalueCalls.add(assetId);
    final failure = refreshValuationFailure;
    if (failure != null) throw failure;
    final updated =
        revalueResult ??
        sampleAsset(
          id: assetId,
          marketValueLow: '250000',
          marketValueMedian: '272000',
          marketValueHigh: '296000',
        );
    overview = AssetOverviewDto(
      allocation: overview.allocation,
      assets: [
        for (final asset in overview.assets)
          if (asset.id == assetId) updated else asset,
      ],
      goals: overview.goals,
      maintenance: overview.maintenance,
    );
    return updated;
  }

  @override
  Future<AutoLinkResponseDto> autoLink(String assetId) async {
    autoLinkCalls.add(assetId);
    final failure = autoLinkFailure;
    if (failure != null) throw failure;
    return autoLinkResult;
  }

  @override
  Future<AssetDto> createAsset(CreateAssetRequest request) async {
    createAssetRequests.add(request);
    final failure = createAssetFailure;
    if (failure != null) throw failure;
    final created = sampleAsset(
      id: 'asset-new-${createAssetRequests.length}',
      assetClass: request.assetClass,
      assetBehavior: request.assetBehavior ?? 'depreciating',
      make: request.make ?? 'New',
      model: request.model ?? 'Asset',
      year: request.year,
      purchasePrice: request.purchasePrice ?? '0',
      marketValueLow: null,
      marketValueMedian: null,
      marketValueHigh: null,
      moneyPitFlagged: false,
      sourceUrls: const [],
      metadata: request.metadata ?? const <String, dynamic>{},
    );
    overview = AssetOverviewDto(
      allocation: overview.allocation,
      assets: [...overview.assets, created],
      goals: overview.goals,
      maintenance: overview.maintenance,
    );
    return created;
  }

  @override
  Future<AssetGoalDto> createGoal(CreateAssetGoalRequest request) async {
    createGoalRequests.add(request);
    final failure = createGoalFailure;
    if (failure != null) throw failure;
    final created = sampleGoal(
      id: 'goal-new-${createGoalRequests.length}',
      title: request.targetTitle,
      targetMedianPrice: request.targetMedianPrice,
      tradeInAssetId: request.tradeInAssetId,
    );
    overview = AssetOverviewDto(
      allocation: overview.allocation,
      assets: overview.assets,
      goals: [...overview.goals, created],
      maintenance: overview.maintenance,
    );
    return created;
  }

  @override
  Future<GuardrailReportDto> evaluateGuardrails(
    GuardrailEvaluateRequest request,
  ) async {
    guardrailRequests.add(request);
    return sampleGuardrailReport();
  }
}

/// Pins the assets controller to one state for goldens/state widget tests.
class FixedAssetsController extends AssetsController {
  FixedAssetsController(this.value);

  final AssetsState value;

  @override
  Future<AssetsState> build() async => value;
}
