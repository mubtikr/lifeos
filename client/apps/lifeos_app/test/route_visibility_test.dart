import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/core/router/route_catalog.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';

/// T-P7-05 route & surface visibility harness.
///
/// Compares the live `AppRouter` route table against the canonical catalog in
/// `lib/core/router/route_catalog.dart` and verifies every catalogued entry
/// points at a real implementation symbol and is documented in the visibility
/// matrix (`docs/10`). An orphan `GoRoute`, a stale catalog entry, or a
/// surface with no entry point fails here.

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

class _StubSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

List<String> _collectPaths(List<RouteBase> routes) {
  final paths = <String>[];
  for (final route in routes) {
    if (route is GoRoute) {
      paths
        ..add(route.path)
        ..addAll(_collectPaths(route.routes));
    }
  }
  return paths;
}

List<String> _liveRoutePaths() {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(_StubAuthController.new),
      appSettingsProvider.overrideWith(_StubSettings.new),
      onboardingCompleteProvider.overrideWith((ref) async => true),
    ],
  );
  try {
    final router = container.read(appRouterProvider);
    return _collectPaths(router.configuration.routes);
  } finally {
    container.dispose();
  }
}

const _matrixPath = '../../../docs/10 — Route & Surface Visibility Matrix.md';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every GoRoute is catalogued and no catalog entry is stale', () {
    final live = _liveRoutePaths();
    final catalog = routeCatalog.map((entry) => entry.path).toList();

    expect(
      live.toSet().length,
      live.length,
      reason: 'AppRouter declares duplicate GoRoute paths: $live',
    );
    expect(
      catalog.toSet().length,
      catalog.length,
      reason: 'routeCatalog declares duplicate paths: $catalog',
    );
    expect(
      live.toSet(),
      catalog.toSet(),
      reason:
          'AppRouter routes and routeCatalog drifted; update '
          'lib/core/router/route_catalog.dart and docs/10 together',
    );
  });

  test('route catalog entries carry entries, states, owner and symbol', () {
    for (final entry in routeCatalog) {
      final where = 'route ${entry.path}';
      expect(entry.path.startsWith('/'), isTrue, reason: where);
      expect(entry.surface.trim(), isNotEmpty, reason: where);
      expect(
        entry.entries.where((item) => item.trim().isNotEmpty),
        isNotEmpty,
        reason: '$where has no user-visible entry point',
      );
      expect(entry.states.trim(), isNotEmpty, reason: where);
      expect(entry.owner.trim(), isNotEmpty, reason: where);

      final file = File('lib/${entry.sourceFile}');
      expect(file.existsSync(), isTrue, reason: '$where: missing ${file.path}');
      final source = file.readAsStringSync();
      expect(
        RegExp(r'\b' + RegExp.escape(entry.symbol) + r'\b').hasMatch(source),
        isTrue,
        reason:
            '$where: symbol ${entry.symbol} not found in '
            '${entry.sourceFile}',
      );
    }
  });

  test('off-router surfaces are unique, complete and backed by real code', () {
    const allowedKinds = {'sheet', 'dialog', 'palette', 'popover', 'banner'};
    final ids = <String>{};
    for (final surface in offRouterSurfaces) {
      final where = 'surface ${surface.id}';
      expect(ids.add(surface.id), isTrue, reason: 'duplicate $where');
      expect(allowedKinds, contains(surface.kind), reason: where);
      expect(surface.entry.trim(), isNotEmpty, reason: where);
      expect(surface.owner.trim(), isNotEmpty, reason: where);

      final file = File('lib/${surface.sourceFile}');
      expect(file.existsSync(), isTrue, reason: '$where: missing ${file.path}');
      final source = file.readAsStringSync();
      expect(
        RegExp(r'\b' + RegExp.escape(surface.symbol) + r'\b').hasMatch(source),
        isTrue,
        reason:
            '$where: symbol ${surface.symbol} not found in '
            '${surface.sourceFile}',
      );
    }
  });

  test('visibility matrix documents every route and off-router surface', () {
    final matrix = File(_matrixPath);
    expect(
      matrix.existsSync(),
      isTrue,
      reason: 'Create ${matrix.path} (T-P7-05 visibility matrix)',
    );
    final text = matrix.readAsStringSync();
    for (final entry in routeCatalog) {
      expect(
        text.contains('`${entry.path}`'),
        isTrue,
        reason: 'docs/10 is missing route `${entry.path}`',
      );
    }
    for (final surface in offRouterSurfaces) {
      expect(
        text.contains('`${surface.id}`'),
        isTrue,
        reason: 'docs/10 is missing off-router surface `${surface.id}`',
      );
    }
  });
}
