import 'package:api_client/api.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/features/settings/presentation/widgets/devices_card.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'golden_shared.dart';
import 'health_habits/task304b_support.dart';
import 'mcp_hub/mcp_hub_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

class _StubSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

class _NoBiometrics extends LocalAuthGate {
  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakeDeviceGateway implements DeviceGateway {
  @override
  Future<List<DeviceListItem>> list() async => const [];

  @override
  Future<void> revoke(String deviceId) async {}
}

Widget _app({
  required Widget home,
  required TargetPlatform platform,
  required LifeOsDatabase db,
  List<Object> extraOverrides = const [],
}) => goldenApp(
  home: home,
  variant: goldenVariants.first,
  overrides: [
    sensoryGatewayProvider.overrideWithValue(
      FakeSensoryGateway.empty(),
    ),
    platformCapabilitiesProvider.overrideWithValue(
      PlatformCapabilities(platform: platform),
    ),
    lifeOsDatabaseProvider.overrideWith((ref) async => db),
    authControllerProvider.overrideWith(_StubAuthController.new),
    appSettingsProvider.overrideWith(_StubSettings.new),
    localAuthGateProvider.overrideWithValue(_NoBiometrics()),
    deviceGatewayProvider.overrideWithValue(_FakeDeviceGateway()),
    regimenStackControllerProvider.overrideWith(
      () => FixedRegimenStackController(emptyRegimenState()),
    ),
    mcpHubGatewayProvider.overrideWithValue(FakeMcpHubGateway.empty()),
    mcpBoundProgressProvider.overrideWith((ref) async => const []),
    supervisorProposalsProvider.overrideWith(
      () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
    ),
    ...extraOverrides,
  ],
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('macOS shell is the desktop variant: rail, no bottom bar', (
    tester,
  ) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      _app(
        db: db,
        home: const TodayNavShell(),
        platform: TargetPlatform.macOS,
        extraOverrides: [
          todayHomeProvider.overrideWith(
            () => FakeTodayHome(samplePopulatedDay()),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets(
    'Windows shell is a desktop variant: rail, no bottom bar (Doc 09 v3.9)',
    (tester) async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        _app(
          db: db,
          home: const TodayNavShell(),
          platform: TargetPlatform.windows,
          extraOverrides: [
            todayHomeProvider.overrideWith(
              () => FakeTodayHome(samplePopulatedDay()),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets(
    'Windows Settings hides mobile/Apple-only pairing surfaces and bounds width',
    (tester) async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        _app(
          db: db,
          home: const SettingsScreen(),
          platform: TargetPlatform.windows,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Pair a Mac'), findsNothing);
      expect(find.byType(DevicesCard), findsNothing);
      final box = tester.widget<ConstrainedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is ConstrainedBox && widget.constraints.maxWidth == 720,
        ),
      );
      expect(box.constraints.maxWidth, 720);
    },
  );

  testWidgets('mobile shell keeps the bottom navigation bar', (tester) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      _app(
        db: db,
        home: const TodayNavShell(),
        platform: TargetPlatform.iOS,
        extraOverrides: [
          todayHomeProvider.overrideWith(
            () => FakeTodayHome(samplePopulatedDay()),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets(
    'macOS Settings hides the mobile pairing/Devices surfaces and bounds width',
    (tester) async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        _app(
          db: db,
          home: const SettingsScreen(),
          platform: TargetPlatform.macOS,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Pair a Mac'), findsNothing);
      expect(find.byType(DevicesCard), findsNothing);
      final box = tester.widget<ConstrainedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is ConstrainedBox && widget.constraints.maxWidth == 720,
        ),
      );
      expect(box.constraints.maxWidth, 720);
    },
  );

  testWidgets('mobile Settings keeps Pair a Mac and the Devices card', (
    tester,
  ) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      _app(
        db: db,
        home: const SettingsScreen(),
        platform: TargetPlatform.iOS,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Pair a Mac'), findsOneWidget);
    expect(find.byType(DevicesCard), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ConstrainedBox && widget.constraints.maxWidth == 720,
      ),
      findsNothing,
    );
  });
}
