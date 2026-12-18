import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';

import 'assets_test_support.dart';

void main() {
  ProviderContainer containerWith(FakeAssetsGateway gateway) {
    final container = ProviderContainer(
      overrides: [assetsGatewayProvider.overrideWithValue(gateway)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('AssetsController', () {
    test('loads populated overview and maps empty', () async {
      final gateway = FakeAssetsGateway();
      final container = containerWith(gateway);
      final state = await container.read(assetsControllerProvider.future);
      expect(state, isA<AssetsPopulated>());
      final populated = state as AssetsPopulated;
      expect(populated.overview.assets, hasLength(2));
      expect(populated.overview.goals, hasLength(1));
      expect(gateway.fetchCalls, 1);

      final emptyGateway = FakeAssetsGateway(
        AssetOverviewDto(
          allocation: sampleAllocation(
            liquidCash: '0',
            businessRunway: '0',
            appreciatingAssets: '0',
            depreciatingAssets: '0',
            totalNetWorth: '0',
          ),
        ),
      );
      final emptyContainer = containerWith(emptyGateway);
      final emptyState = await emptyContainer.read(
        assetsControllerProvider.future,
      );
      expect(emptyState, isA<AssetsEmpty>());
    });

    test('maps initial failures to calm error faces', () async {
      final offlineGateway = FakeAssetsGateway()
        ..fetchFailure = const AssetsFailure(
          'offline',
          kind: AssetsFailureKind.offline,
        );
      final offlineContainer = containerWith(offlineGateway);
      final offlineState = await offlineContainer.read(
        assetsControllerProvider.future,
      );
      expect(offlineState, isA<AssetsError>());
      expect((offlineState as AssetsError).offline, isTrue);

      final serverGateway = FakeAssetsGateway()
        ..fetchFailure = const AssetsFailure('server');
      final serverContainer = containerWith(serverGateway);
      final serverState = await serverContainer.read(
        assetsControllerProvider.future,
      );
      expect(serverState, isA<AssetsError>());
      expect((serverState as AssetsError).offline, isFalse);
    });

    test('serves the cached snapshot on offline refresh', () async {
      final gateway = FakeAssetsGateway();
      final container = containerWith(gateway);
      await container.read(assetsControllerProvider.future);
      gateway.fetchFailure = const AssetsFailure(
        'offline',
        kind: AssetsFailureKind.offline,
      );
      await container.read(assetsControllerProvider.notifier).refresh();
      final state = container.read(assetsControllerProvider).value;
      expect(state, isA<AssetsOffline>());
      final offline = state! as AssetsOffline;
      expect(offline.overview.assets, hasLength(2));
      expect(offline.overview.allocation.totalNetWorth, '1565000');
    });

    test('refreshValuation replaces the asset in place', () async {
      final gateway = FakeAssetsGateway();
      final container = containerWith(gateway);
      await container.read(assetsControllerProvider.future);
      final updated = await container
          .read(assetsControllerProvider.notifier)
          .refreshValuation('asset-vehicle');
      expect(updated.marketValueMedian, '272000');
      expect(gateway.revalueCalls, ['asset-vehicle']);
      final state = container.read(assetsControllerProvider).value;
      expect(state, isA<AssetsPopulated>());
      final overview = (state! as AssetsPopulated).overview;
      expect(overview.assets, hasLength(2));
      expect(overview.assets.first.marketValueMedian, '272000');
      expect(overview.assets.last.id, 'asset-apartment');
      expect(overview.goals, hasLength(1));
    });

    test(
      'refreshValuation propagates cooldown without mutating data',
      () async {
        final gateway = FakeAssetsGateway();
        final container = containerWith(gateway);
        await container.read(assetsControllerProvider.future);
        gateway.refreshValuationFailure = const AssetsFailure(
          'cooldown',
          kind: AssetsFailureKind.cooldown,
          statusCode: 429,
          code: 'valuation_cooldown',
        );
        await expectLater(
          container
              .read(assetsControllerProvider.notifier)
              .refreshValuation('asset-vehicle'),
          throwsA(
            isA<AssetsFailure>().having(
              (failure) => failure.kind,
              'kind',
              AssetsFailureKind.cooldown,
            ),
          ),
        );
        final overview =
            (container.read(assetsControllerProvider).value! as AssetsPopulated)
                .overview;
        expect(overview.assets.first.marketValueMedian, '265000');
      },
    );

    test('linkExpenses autolinks then refreshes the overview', () async {
      final gateway = FakeAssetsGateway();
      final container = containerWith(gateway);
      await container.read(assetsControllerProvider.future);
      final linkedAssets = [
        sampleAsset(monthlyTco: '68000'),
        sampleApartment(),
      ];
      gateway.overview = sampleOverview(assets: linkedAssets);
      final result = await container
          .read(assetsControllerProvider.notifier)
          .linkExpenses('asset-vehicle');
      expect(result.linkedTransactionIds, hasLength(2));
      expect(result.skippedCount, 1);
      expect(gateway.autoLinkCalls, ['asset-vehicle']);
      expect(gateway.fetchCalls, 2);
      final overview =
          (container.read(assetsControllerProvider).value! as AssetsPopulated)
              .overview;
      expect(overview.assets.first.monthlyTco, '68000');
    });

    test('createAsset and createGoal refresh the overview', () async {
      final gateway = FakeAssetsGateway();
      final container = containerWith(gateway);
      await container.read(assetsControllerProvider.future);
      final notifier = container.read(assetsControllerProvider.notifier);
      final created = await notifier.createAsset(
        CreateAssetRequest(
          assetClass: 'hardware',
          assetBehavior: 'depreciating',
          make: 'Apple',
          model: 'MacBook Pro 16',
          year: 2024,
          purchasePrice: '180000',
        ),
      );
      expect(created.id, 'asset-new-1');
      expect(gateway.createAssetRequests.single.assetClass, 'hardware');
      expect(gateway.createAssetRequests.single.make, 'Apple');

      final goal = await notifier.createGoal(
        CreateAssetGoalRequest(
          targetTitle: 'Studio camera kit',
          targetMedianPrice: '120000',
          monthlyEssentialExpenses: '20000',
          monthlyIncome: '40000',
          newMonthlyOperatingCost: '1500',
          tradeInAssetId: 'asset-vehicle',
        ),
      );
      expect(goal.id, 'goal-new-1');
      expect(
        gateway.createGoalRequests.single.tradeInAssetId,
        'asset-vehicle',
      );
      final overview =
          (container.read(assetsControllerProvider).value! as AssetsPopulated)
              .overview;
      expect(overview.assets, hasLength(3));
      expect(overview.goals, hasLength(2));
      expect(gateway.fetchCalls, 3);
    });

    test('create failures propagate without changing state', () async {
      final gateway = FakeAssetsGateway();
      final container = containerWith(gateway);
      await container.read(assetsControllerProvider.future);
      gateway.createAssetFailure = const AssetsFailure(
        'rejected',
        statusCode: 400,
      );
      await expectLater(
        container
            .read(assetsControllerProvider.notifier)
            .createAsset(CreateAssetRequest(assetClass: 'vehicle')),
        throwsA(isA<AssetsFailure>()),
      );
      final overview =
          (container.read(assetsControllerProvider).value! as AssetsPopulated)
              .overview;
      expect(overview.assets, hasLength(2));
    });
  });
}
