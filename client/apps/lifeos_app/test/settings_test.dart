import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_app/main.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mcp_hub/mcp_hub_support.dart';
import 'sensory/sensory_support.dart';

class _StubAuthController extends AuthController {
  static int signOutCalls = 0;

  @override
  Future<AuthState> build() async => const AuthSignedIn();

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

class _RecordingGateway implements AccountGateway {
  int deleteCalls = 0;
  int exportCalls = 0;

  @override
  Future<void> deleteAccount() async {
    deleteCalls += 1;
  }

  @override
  Future<Object?> exportAllData() async {
    exportCalls += 1;
    return {
      'user': {'email': 'founder@lifeos.app'},
    };
  }
}

class _FakeSettingsGateway implements SettingsGateway {
  _FakeSettingsGateway({
    this.devices = const [],
    this.connectors = const [
      ConnectorStatus(id: 'google-calendar', connected: false),
      ConnectorStatus(id: 'clickup', connected: false),
    ],
  });

  String? email = 'founder@lifeos.app';
  List<ManagedDevice> devices;
  bool graceMode = false;
  bool prayerAutoPause = false;
  List<ConnectorStatus> connectors;
  ExportSummary? exportSummary;
  int? memoryCount = 7;
  SettingsFailure? graceFailure;
  SettingsFailure? revokeFailure;
  String? authorizeUrl;

  final List<bool> graceCalls = [];
  final List<bool> prayerCalls = [];
  final List<List<int>> locationCalls = [];
  final List<String> revokedDevices = [];
  final List<String> renamedDevices = [];
  final List<String> disconnectedConnectors = [];
  int authorizeCalls = 0;

  @override
  Future<String?> fetchAccountEmail() async => email;

  @override
  Future<List<ManagedDevice>> listDevices() async => devices;

  @override
  Future<void> revokeDevice(String deviceId) async {
    final failure = revokeFailure;
    if (failure != null) throw failure;
    revokedDevices.add(deviceId);
  }

  @override
  Future<ManagedDevice> renameDevice(String deviceId, String name) async {
    renamedDevices.add('$deviceId:$name');
    for (final device in devices) {
      if (device.deviceId == deviceId) return device.copyWithName(name);
    }
    return ManagedDevice(
      deviceId: deviceId,
      platform: '',
      deviceName: name,
    );
  }

  @override
  Future<bool?> fetchGraceMode() async => graceMode;

  @override
  Future<bool> setGraceMode(bool enabled) async {
    final failure = graceFailure;
    if (failure != null) throw failure;
    graceCalls.add(enabled);
    graceMode = enabled;
    return true;
  }

  @override
  Future<bool> fetchPrayerAutoPause() async => prayerAutoPause;

  @override
  Future<bool> setPrayerAutoPause(bool enabled) async {
    prayerCalls.add(enabled);
    prayerAutoPause = enabled;
    return enabled;
  }

  @override
  Future<void> setPrayerLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) async {
    locationCalls.add([latitude.round(), longitude.round(), utcOffsetSeconds]);
  }

  @override
  Future<List<ConnectorStatus>> fetchConnectors() async => connectors;

  @override
  Future<String?> connectorAuthorizeUrl(String connectorId) async {
    authorizeCalls += 1;
    return authorizeUrl;
  }

  ClickUpDiscovery clickupDiscovery = const ClickUpDiscovery(
    teams: [ClickUpTeam(id: 'team-1', name: 'Acme')],
    lists: [
      ClickUpList(
        id: 'list-1',
        name: 'Roadmap',
        teamId: 'team-1',
        spaceName: 'Work',
      ),
      ClickUpList(id: 'list-2', name: 'Inbox', teamId: 'team-1'),
    ],
  );
  SettingsFailure? clickupDiscoverFailure;
  SettingsFailure? clickupRegisterFailure;
  int clickupDiscoverCalls = 0;
  final List<Map<String, Object?>> registeredWorkspaces = [];

  @override
  Future<ClickUpDiscovery> discoverClickUp(String apiToken) async {
    clickupDiscoverCalls += 1;
    final failure = clickupDiscoverFailure;
    if (failure != null) throw failure;
    return clickupDiscovery;
  }

  final List<String> syncedWorkspaces = [];
  final List<String> disconnectedWorkspaces = [];
  final List<String> disconnectedGoogleConnections = [];

  @override
  Future<String> registerClickUpWorkspace({
    required String apiToken,
    required String teamId,
    required List<String> listIds,
    required String workspaceTag,
    required String pillarKey,
    required String webhookBaseUrl,
    String? displayName,
    String? teamName,
  }) async {
    final failure = clickupRegisterFailure;
    if (failure != null) throw failure;
    registeredWorkspaces.add({
      'api_token': apiToken,
      'team_id': teamId,
      'list_ids': listIds,
      'workspace_tag': workspaceTag,
      'pillar_key': pillarKey,
      'webhook_base_url': webhookBaseUrl,
      'display_name': displayName,
      'team_name': teamName,
    });
    final connectorId = 'cu-${registeredWorkspaces.length}';
    connectors = [
      for (final row in connectors)
        if (!(row.id == 'clickup' && !row.connected)) row,
      ConnectorStatus(
        id: 'clickup',
        connected: true,
        connectorId: connectorId,
        accountLabel: displayName ?? workspaceTag,
        workspaceTag: workspaceTag,
        pillarKey: pillarKey,
        taskCount: 0,
        syncState: 'idle',
      ),
    ];
    return connectorId;
  }

  @override
  Future<void> syncClickUpWorkspace(String connectorId) async {
    syncedWorkspaces.add(connectorId);
  }

  @override
  Future<void> disconnectClickUpWorkspace(String connectorId) async {
    disconnectedWorkspaces.add(connectorId);
    connectors = [
      for (final row in connectors)
        if (row.id == 'clickup' && row.connectorId == connectorId)
          ...[]
        else
          row,
    ];
  }

  @override
  Future<void> disconnectGoogleConnection(String connectorId) async {
    disconnectedGoogleConnections.add(connectorId);
    connectors = [
      for (final row in connectors)
        if (row.id == 'google-calendar' && row.connectorId == connectorId)
          ...[]
        else
          row,
    ];
  }

  @override
  Future<void> disconnectConnector(String connectorId) async {
    disconnectedConnectors.add(connectorId);
    connectors = [
      for (final row in connectors)
        if (row.id == connectorId) row.copyWith(connected: false) else row,
    ];
  }

  @override
  Future<ExportSummary?> fetchExportSummary() async => exportSummary;

  @override
  Future<int?> fetchMemoryCount() async => memoryCount;

  @override
  Future<Object?> exportAllData() async => {
    'user': {'email': 'founder@lifeos.app'},
  };
}

class _NoBiometrics extends LocalAuthGate {
  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakeExternalLauncher implements ExternalUrlLauncher {
  _FakeExternalLauncher({this.result = true});

  final bool result;
  final List<Uri> launched = [];

  @override
  Future<bool> launchExternal(Uri url) async {
    launched.add(url);
    return result;
  }

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

Widget _harness({
  required LifeOsDatabase db,
  required AccountGateway gateway,
  SettingsGateway? settingsGateway,
  ExternalUrlLauncher? launcher,
}) {
  return ProviderScope(
    overrides: [
      sensoryGatewayProvider.overrideWithValue(
        FakeSensoryGateway.empty(),
      ),
      authControllerProvider.overrideWith(_StubAuthController.new),
      lifeOsDatabaseProvider.overrideWith((ref) async => db),
      accountGatewayProvider.overrideWithValue(gateway),
      settingsGatewayProvider.overrideWithValue(
        settingsGateway ?? _FakeSettingsGateway(),
      ),
      localAuthGateProvider.overrideWithValue(_NoBiometrics()),
      mcpHubGatewayProvider.overrideWithValue(FakeMcpHubGateway.empty()),
      externalUrlLauncherProvider.overrideWithValue(
        launcher ?? _FakeExternalLauncher(),
      ),
    ],
    child: MaterialApp(
      theme: LifeOsTheme.build(Brightness.dark),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late LifeOsDatabase db;

  setUp(() {
    _StubAuthController.signOutCalls = 0;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('lifeos-settings-test');
    PathProviderPlatform.instance = _FakePathProvider(tmp.path);
    db = LifeOsDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException catch (_) {
      // Windows keeps a handle briefly; CI temp dirs are disposable.
    }
  });

  testWidgets('grace mode persists to the encrypted cache and the server', (
    tester,
  ) async {
    final settings = _FakeSettingsGateway();
    await tester.pumpWidget(
      _harness(
        db: db,
        gateway: _RecordingGateway(),
        settingsGateway: settings,
      ),
    );
    await tester.pumpAndSettle();

    // The loaded default is cached so the offline face is honest.
    expect(await db.readPayload('settings.grace_mode'), 'false');
    expect(find.text('Grace Mode'), findsOneWidget);
    expect(find.text('Grace / Sick Mode'), findsNothing);

    final graceSwitch = find.byKey(
      const ValueKey<String>('settings-grace-switch'),
    );
    await tester.ensureVisible(graceSwitch);
    await tester.pumpAndSettle();
    await tester.tap(graceSwitch);
    await tester.pumpAndSettle();

    expect(await db.readPayload('settings.grace_mode'), 'true');
    expect(settings.graceCalls, [true]);
    expect(find.text('Grace Mode is on for today.'), findsOneWidget);
  });

  testWidgets('grace failure reverts, keeps cache honest and localizes code', (
    tester,
  ) async {
    final settings = _FakeSettingsGateway()
      ..graceFailure = const SettingsFailure(
        'grace_unavailable',
        code: 'grace_unavailable',
        statusCode: 404,
      );
    await tester.pumpWidget(
      _harness(
        db: db,
        gateway: _RecordingGateway(),
        settingsGateway: settings,
      ),
    );
    await tester.pumpAndSettle();

    final graceSwitch = find.byKey(
      const ValueKey<String>('settings-grace-switch'),
    );
    await tester.ensureVisible(graceSwitch);
    await tester.pumpAndSettle();
    await tester.tap(graceSwitch);
    await tester.pumpAndSettle();

    expect(await db.readPayload('settings.grace_mode'), 'false');
    expect(
      find.text("Grace Mode isn't available on your server yet."),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('settings-error')),
      findsOneWidget,
    );
  });

  testWidgets('export writes a JSON file and offers the share sheet', (
    tester,
  ) async {
    final gateway = _RecordingGateway();
    await tester.pumpWidget(_harness(db: db, gateway: gateway));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('settings-export')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('settings-export')));
    // The row shows an animated shimmer while exporting; pump explicit frames
    // instead of pumpAndSettle (an infinite repeat animation never settles).
    await tester.pump();
    // Real file IO runs outside the fake clock; give the write future a
    // couple of real event-loop turns to complete.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(gateway.exportCalls, 1);
    final files = tmp
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(files, hasLength(1));
    expect(files.single.readAsStringSync(), contains('founder@lifeos.app'));
    expect(find.text('Your copy is ready'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('settings-export-share')),
      findsOneWidget,
    );
  });

  testWidgets('delete requires confirmation with a true Cancel before wiping', (
    tester,
  ) async {
    final gateway = _RecordingGateway();
    await tester.pumpWidget(_harness(db: db, gateway: gateway));
    await tester.pumpAndSettle();

    // The stacked mobile sections push the danger zone below the 600px test
    // viewport; scroll it in like a person would.
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('settings-delete')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('settings-delete')));
    await tester.pumpAndSettle();
    // Cancel keeps the account untouched and is labelled Cancel, not Not now.
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Not now'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey<String>('settings-delete-cancel')),
    );
    await tester.pumpAndSettle();
    expect(gateway.deleteCalls, 0);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('settings-delete')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('settings-delete')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('settings-delete-confirm')),
    );
    await tester.pumpAndSettle();

    expect(gateway.deleteCalls, 1);
    expect(_StubAuthController.signOutCalls, 1);
  });

  testWidgets('sign out asks for confirmation before clearing the session', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(db: db, gateway: _RecordingGateway()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('settings-sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of LifeOS?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(_StubAuthController.signOutCalls, 0);

    await tester.tap(find.byKey(const ValueKey<String>('settings-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('settings-sign-out-confirm')),
    );
    await tester.pumpAndSettle();
    expect(_StubAuthController.signOutCalls, 1);
  });

  testWidgets('settings renders the Grace switch with token styling', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(db: db, gateway: _RecordingGateway()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('settings-grace-switch')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('settings-prayer-switch')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('settings-delete')),
      findsOneWidget,
    );
    expect(find.text('Focus Shield'), findsOneWidget);
  });

  testWidgets('devices card shows current marker, rename and revoke', (
    tester,
  ) async {
    final settings = _FakeSettingsGateway(
      devices: const [
        ManagedDevice(
          deviceId: 'mac-1',
          platform: 'macos',
          deviceName: 'MacBook Pro',
          isCurrent: true,
          lastSeenAt: '2026-12-14T18:00:00Z',
        ),
        ManagedDevice(
          deviceId: 'phone-1',
          platform: 'ios',
          deviceName: "Hesham's iPhone",
          lastSeenAt: '2026-12-14T18:05:00Z',
        ),
      ],
    );
    await tester.pumpWidget(
      _harness(
        db: db,
        gateway: _RecordingGateway(),
        settingsGateway: settings,
      ),
    );
    await tester.pumpAndSettle();

    final phoneRow = find.byKey(
      const ValueKey<String>('device-row-phone-1'),
    );
    await tester.ensureVisible(phoneRow);
    await tester.pumpAndSettle();
    expect(find.text('MacBook Pro'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    // The current device cannot revoke itself, only non-current devices can.
    expect(
      find.byKey(const ValueKey<String>('device-revoke-mac-1')),
      findsNothing,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('device-rename-phone-1')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('device-rename-field')),
      'Work iPhone',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('device-rename-save')),
    );
    await tester.pumpAndSettle();
    expect(settings.renamedDevices, ['phone-1:Work iPhone']);
    expect(find.text('Work iPhone'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('device-revoke-phone-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('device-revoke-phone-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('devices-revoke-confirm')),
    );
    await tester.pumpAndSettle();
    expect(settings.revokedDevices, ['phone-1']);
    expect(find.textContaining('Signed out'), findsOneWidget);
  });

  testWidgets(
    'connectors reflect status and disconnect asks for confirmation',
    (
      tester,
    ) async {
      final settings = _FakeSettingsGateway(
        connectors: const [
          ConnectorStatus(
            id: 'google-calendar',
            connected: true,
            accountLabel: 'calendar@lifeos.app',
          ),
          ConnectorStatus(id: 'clickup', connected: false),
        ],
      );
      await tester.pumpWidget(
        _harness(
          db: db,
          gateway: _RecordingGateway(),
          settingsGateway: settings,
        ),
      );
      await tester.pumpAndSettle();

      final googleDisconnect = find.byKey(
        const ValueKey<String>('settings-connector-disconnect-google-calendar'),
      );
      await tester.ensureVisible(googleDisconnect);
      await tester.pumpAndSettle();
      expect(find.text('calendar@lifeos.app'), findsOneWidget);
      expect(find.text('Not connected'), findsOneWidget);

      await tester.tap(googleDisconnect);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<String>('settings-connector-disconnect-confirm'),
        ),
      );
      await tester.pumpAndSettle();
      expect(settings.disconnectedConnectors, ['google-calendar']);
      expect(
        find.byKey(
          const ValueKey<String>('settings-connector-connect-google-calendar'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('ClickUp connect uses guided token discovery and registration', (
    tester,
  ) async {
    final settings = _FakeSettingsGateway();
    await tester.pumpWidget(
      _harness(
        db: db,
        gateway: _RecordingGateway(),
        settingsGateway: settings,
      ),
    );
    await tester.pumpAndSettle();

    final clickupConnect = find.byKey(
      const ValueKey<String>('settings-connector-connect-clickup'),
    );
    await tester.ensureVisible(clickupConnect);
    await tester.pumpAndSettle();
    await tester.tap(clickupConnect);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('clickup-token-field')),
      findsOneWidget,
    );
    expect(settings.authorizeCalls, 0);
    expect(
      find.text("This connector isn't available on your server yet."),
      findsNothing,
    );

    // Empty token is rejected locally without a discovery request.
    await tester.tap(
      find.byKey(const ValueKey<String>('clickup-discover-cta')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Paste your ClickUp API token first.'), findsOneWidget);
    expect(settings.clickupDiscoverCalls, 0);

    await tester.enterText(
      find.byKey(const ValueKey<String>('clickup-token-field')),
      'pk_test_token',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('clickup-discover-cta')),
    );
    await tester.pumpAndSettle();

    expect(settings.clickupDiscoverCalls, 1);
    expect(find.text('Choose what to sync'), findsOneWidget);
    expect(find.text('Roadmap'), findsOneWidget);
    expect(find.text('Inbox'), findsOneWidget);

    // Uncheck the second list, switch to Private, then register.
    await tester.tap(
      find.byKey(const ValueKey<String>('clickup-list-list-2')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('clickup-tag-private')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('clickup-connect-cta')));
    await tester.pumpAndSettle();

    expect(settings.registeredWorkspaces, hasLength(1));
    final registered = settings.registeredWorkspaces.single;
    expect(registered['api_token'], 'pk_test_token');
    expect(registered['team_id'], 'team-1');
    expect(registered['list_ids'], ['list-1']);
    expect(registered['workspace_tag'], 'business_mission');
    expect(registered['pillar_key'], 'business');
    expect(registered['webhook_base_url'], lifeosApiBaseUrl);

    expect(find.text('ClickUp connected.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('clickup-connect-cta')),
      findsNothing,
    );
    expect(
      find.byKey(
        const ValueKey<String>('settings-connector-disconnect-clickup'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ClickUp connect surfaces discovery and connection failures', (
    tester,
  ) async {
    final settings = _FakeSettingsGateway();
    await tester.pumpWidget(
      _harness(
        db: db,
        gateway: _RecordingGateway(),
        settingsGateway: settings,
      ),
    );
    await tester.pumpAndSettle();

    final clickupConnect = find.byKey(
      const ValueKey<String>('settings-connector-connect-clickup'),
    );
    await tester.ensureVisible(clickupConnect);
    await tester.pumpAndSettle();
    await tester.tap(clickupConnect);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('clickup-token-field')),
      'pk_bad_token',
    );
    settings.clickupDiscoverFailure = const SettingsFailure(
      'network',
      kind: SettingsFailureKind.offline,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('clickup-discover-cta')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        "Couldn't read your ClickUp workspaces. Check the token and try again.",
      ),
      findsOneWidget,
    );

    settings
      ..clickupDiscoverFailure = null
      ..clickupDiscovery = const ClickUpDiscovery(teams: [], lists: []);
    await tester.tap(
      find.byKey(const ValueKey<String>('clickup-discover-cta')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No ClickUp workspaces were found for this token.'),
      findsOneWidget,
    );

    settings.clickupDiscovery = const ClickUpDiscovery(
      teams: [ClickUpTeam(id: 'team-1', name: 'Acme')],
      lists: [
        ClickUpList(id: 'list-1', name: 'Roadmap', teamId: 'team-1'),
      ],
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('clickup-discover-cta')),
    );
    await tester.pumpAndSettle();
    settings.clickupRegisterFailure = const SettingsFailure(
      'server',
      kind: SettingsFailureKind.server,
    );
    await tester.tap(find.byKey(const ValueKey<String>('clickup-connect-cta')));
    await tester.pumpAndSettle();
    expect(
      find.text("Couldn't connect ClickUp. Try again in a moment."),
      findsOneWidget,
    );
    expect(settings.registeredWorkspaces, isEmpty);
    expect(
      find.byKey(const ValueKey<String>('clickup-connect-cta')),
      findsOneWidget,
    );
  });

  testWidgets(
    'multiple Google Calendar connections render and disconnect individually',
    (tester) async {
      final settings = _FakeSettingsGateway(
        connectors: const [
          ConnectorStatus(
            id: 'google-calendar',
            connected: true,
            connectorId: 'g-1',
            accountLabel: 'one@lifeos.app',
          ),
          ConnectorStatus(
            id: 'google-calendar',
            connected: true,
            connectorId: 'g-2',
            accountLabel: 'two@lifeos.app',
          ),
          ConnectorStatus(id: 'clickup', connected: false),
        ],
      );
      await tester.pumpWidget(
        _harness(
          db: db,
          gateway: _RecordingGateway(),
          settingsGateway: settings,
        ),
      );
      await tester.pumpAndSettle();

      final first = find.text('one@lifeos.app');
      await tester.ensureVisible(first);
      await tester.pumpAndSettle();
      expect(find.text('one@lifeos.app'), findsOneWidget);
      expect(find.text('two@lifeos.app'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('settings-connector-connect-google-calendar'),
        ),
        findsOneWidget,
      );

      final secondDisconnect = find.byKey(
        const ValueKey<String>(
          'settings-connector-disconnect-google-calendar-g-2',
        ),
      );
      await tester.ensureVisible(secondDisconnect);
      await tester.pumpAndSettle();
      await tester.tap(secondDisconnect);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<String>('settings-connector-disconnect-confirm'),
        ),
      );
      await tester.pumpAndSettle();

      expect(settings.disconnectedGoogleConnections, ['g-2']);
      expect(find.text('one@lifeos.app'), findsOneWidget);
      expect(find.text('two@lifeos.app'), findsNothing);
    },
  );

  testWidgets(
    'ClickUp adds another workspace with a unique tag, syncs, '
    'and disconnects one',
    (tester) async {
      final settings = _FakeSettingsGateway(
        connectors: const [
          ConnectorStatus(id: 'google-calendar', connected: false),
          ConnectorStatus(
            id: 'clickup',
            connected: true,
            connectorId: 'cu-old',
            accountLabel: 'Acme',
            workspaceTag: 'career_income',
            pillarKey: 'career',
            taskCount: 3,
            syncState: 'ok',
          ),
        ],
      );
      await tester.pumpWidget(
        _harness(
          db: db,
          gateway: _RecordingGateway(),
          settingsGateway: settings,
        ),
      );
      await tester.pumpAndSettle();

      final syncOld = find.byKey(
        const ValueKey<String>('settings-connector-sync-clickup-cu-old'),
      );
      await tester.ensureVisible(syncOld);
      await tester.pumpAndSettle();
      expect(find.text('Acme'), findsOneWidget);
      await tester.tap(syncOld);
      await tester.pumpAndSettle();
      expect(settings.syncedWorkspaces, ['cu-old']);
      expect(find.text('ClickUp synced.'), findsOneWidget);

      final addClickUp = find.byKey(
        const ValueKey<String>('settings-connector-connect-clickup'),
      );
      await tester.ensureVisible(addClickUp);
      await tester.pumpAndSettle();
      await tester.tap(addClickUp);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('clickup-token-field')),
        'pk_second',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('clickup-discover-cta')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('clickup-connect-cta')),
      );
      await tester.pumpAndSettle();

      expect(settings.registeredWorkspaces, hasLength(1));
      final registered = settings.registeredWorkspaces.single;
      expect(registered['workspace_tag'], 'career_income_2');
      expect(registered['display_name'], 'Acme');
      expect(registered['team_name'], 'Acme');
      expect(settings.syncedWorkspaces, ['cu-old', 'cu-1']);

      await tester.ensureVisible(
        find.byKey(
          const ValueKey<String>('settings-connector-disconnect-clickup'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Acme'), findsNWidgets(2));
      final secondDisconnect = find.byKey(
        const ValueKey<String>('settings-connector-disconnect-clickup-cu-1'),
      );
      await tester.ensureVisible(secondDisconnect);
      await tester.pumpAndSettle();
      await tester.tap(secondDisconnect);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<String>('settings-connector-disconnect-confirm'),
        ),
      );
      await tester.pumpAndSettle();
      expect(settings.disconnectedWorkspaces, ['cu-1']);
      expect(find.text('Acme'), findsOneWidget);
    },
  );

  testWidgets(
    'Google connect opens the browser and auto-closes when an account connects',
    (tester) async {
      final launcher = _FakeExternalLauncher();
      final settings = _FakeSettingsGateway()
        ..authorizeUrl = 'https://accounts.google.com/o/oauth2/auth?state=abc';
      await tester.pumpWidget(
        _harness(
          db: db,
          gateway: _RecordingGateway(),
          settingsGateway: settings,
          launcher: launcher,
        ),
      );
      await tester.pumpAndSettle();

      final googleConnect = find.byKey(
        const ValueKey<String>('settings-connector-connect-google-calendar'),
      );
      await tester.ensureVisible(googleConnect);
      await tester.pumpAndSettle();
      await tester.tap(googleConnect);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 150));

      expect(launcher.launched, hasLength(1));
      expect(
        launcher.launched.single.toString(),
        startsWith('https://accounts.google.com/'),
      );
      expect(
        find.textContaining('Finish signing in with Google in your browser'),
        findsOneWidget,
      );

      settings.connectors = [
        ...settings.connectors,
        const ConnectorStatus(
          id: 'google-calendar',
          connected: true,
          connectorId: 'g-new',
          accountLabel: 'new@lifeos.app',
        ),
      ];
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      expect(find.text('Google Calendar connected.'), findsOneWidget);
      expect(find.text('new@lifeos.app'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>(
            'settings-connector-disconnect-google-calendar',
          ),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Google connect falls back to a copyable link when the browser fails',
    (tester) async {
      final launcher = _FakeExternalLauncher(result: false);
      final settings = _FakeSettingsGateway()
        ..authorizeUrl = 'https://accounts.google.com/o/oauth2/auth?state=abc';
      await tester.pumpWidget(
        _harness(
          db: db,
          gateway: _RecordingGateway(),
          settingsGateway: settings,
          launcher: launcher,
        ),
      );
      await tester.pumpAndSettle();

      final googleConnect = find.byKey(
        const ValueKey<String>('settings-connector-connect-google-calendar'),
      );
      await tester.ensureVisible(googleConnect);
      await tester.pumpAndSettle();
      await tester.tap(googleConnect);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      expect(
        find.textContaining("Couldn't open the browser"),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('settings-connector-copy-link')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('settings-google-connect-close')),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets('prayer auto-pause toggles and city choice saves location', (
    tester,
  ) async {
    final settings = _FakeSettingsGateway();
    await tester.pumpWidget(
      _harness(
        db: db,
        gateway: _RecordingGateway(),
        settingsGateway: settings,
      ),
    );
    await tester.pumpAndSettle();

    final prayerSwitch = find.byKey(
      const ValueKey<String>('settings-prayer-switch'),
    );
    await tester.ensureVisible(prayerSwitch);
    await tester.pumpAndSettle();
    await tester.tap(prayerSwitch);
    await tester.pumpAndSettle();
    expect(settings.prayerCalls, [true]);

    final chooseCity = find.byKey(
      const ValueKey<String>('settings-choose-city'),
    );
    await tester.ensureVisible(chooseCity);
    await tester.pumpAndSettle();
    await tester.tap(chooseCity);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('settings-city-cairo')));
    await tester.pumpAndSettle();
    expect(settings.locationCalls, hasLength(1));
    expect(find.text('Prayer location saved.'), findsOneWidget);
  });

  testWidgets(
    'AC 6 — Appearance and Language switchers apply immediately and persist',
    (tester) async {
      // A completed first run so the router lands on Today, not the intro.
      SharedPreferences.setMockInitialValues({firstRunStorageKey: true});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway.empty(),
            ),
            authControllerProvider.overrideWith(_StubAuthController.new),
            lifeOsDatabaseProvider.overrideWith((ref) async => db),
            accountGatewayProvider.overrideWithValue(_RecordingGateway()),
            settingsGatewayProvider.overrideWithValue(
              _FakeSettingsGateway(),
            ),
            localAuthGateProvider.overrideWithValue(_NoBiometrics()),
          ],
          child: const LifeOsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Today → Settings via the gear.
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);

      // System default in the test binding is light; Dark flips the whole app
      // on the spot and the choice persists.
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.light,
      );
      await tester.ensureVisible(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      expect(
        (await SharedPreferences.getInstance()).getString(themeModeStorageKey),
        'dark',
      );
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );

      // العربية: full RTL, still on Settings, and persisted.
      await tester.ensureVisible(find.text('العربية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getString(localeStorageKey),
        'ar',
      );
      final arabicContext = tester.element(find.text('المظهر'));
      expect(Directionality.of(arabicContext), TextDirection.rtl);
    },
  );

  testWidgets('a stored theme choice paints the app before navigation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      firstRunStorageKey: true,
      themeModeStorageKey: 'light',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway.empty(),
          ),
          authControllerProvider.overrideWith(_StubAuthController.new),
          lifeOsDatabaseProvider.overrideWith((ref) async => db),
          accountGatewayProvider.overrideWithValue(_RecordingGateway()),
          settingsGatewayProvider.overrideWithValue(
            _FakeSettingsGateway(),
          ),
          localAuthGateProvider.overrideWithValue(_NoBiometrics()),
        ],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).brightness, Brightness.light);
  });
}
