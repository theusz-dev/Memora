import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/core/utils/connectivity_service.dart';
import 'package:memora/features/drive_sync/drive_sync_controller.dart';
import 'package:memora/features/drive_sync/widgets/drive_sync_lifecycle.dart';

void main() {
  late _Connectivity connectivity;
  late _Database database;
  late _RecordingController controller;

  setUp(() {
    connectivity = _Connectivity();
    database = _Database();
    controller = _RecordingController();
  });

  tearDown(() async {
    await connectivity.changes.close();
    await database.changes.close();
    await database.close();
  });

  Future<void> pumpLifecycle(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        connectivityServiceProvider.overrideWithValue(connectivity),
        appDatabaseProvider.overrideWithValue(database),
        driveSyncControllerProvider.overrideWith(() => controller),
      ],
      child: const DriveSyncLifecycle(child: SizedBox()),
    ),
  );

  testWidgets('requests Drive sync on open, return, and reconnection', (
    tester,
  ) async {
    await pumpLifecycle(tester);
    expect(controller.syncCalls, 1);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(controller.syncCalls, 2);

    connectivity.changes.add(false);
    await tester.pump();
    expect(controller.syncCalls, 2);
    connectivity.changes.add(true);
    await tester.pump();
    expect(controller.syncCalls, 3);
  });

  testWidgets('syncs once after a burst of data changes', (tester) async {
    await pumpLifecycle(tester);
    expect(controller.syncCalls, 1);

    // Uma sessão de estudo: várias gravações seguidas.
    for (var index = 0; index < 5; index++) {
      database.changes.add({});
      await tester.pump(const Duration(seconds: 3));
    }
    expect(controller.syncCalls, 1);

    await tester.pump(const Duration(seconds: 10));
    expect(controller.syncCalls, 2);
  });

  testWidgets('sends pending changes when the app is left', (tester) async {
    await pumpLifecycle(tester);
    database.changes.add({});
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(controller.syncCalls, 2);

    // O envio pendente já saiu; o intervalo não dispara outro.
    await tester.pump(const Duration(seconds: 10));
    expect(controller.syncCalls, 2);
  });
}

class _Connectivity extends ConnectivityService {
  final changes = StreamController<bool>();

  @override
  Stream<bool> get onlineChanges => changes.stream;
}

/// Banco em memória com as notificações de alteração controladas pelo teste.
class _Database extends AppDatabase {
  _Database() : super(NativeDatabase.memory());

  final changes = StreamController<Set<TableUpdate>>.broadcast();

  @override
  Stream<Set<TableUpdate>> tableUpdates([
    TableUpdateQuery query = const TableUpdateQuery.any(),
  ]) => changes.stream;
}

class _RecordingController extends DriveSyncController {
  var syncCalls = 0;

  @override
  DriveSyncState build() {
    return const DriveSyncState(
      account: (id: 'test-account', email: 'learner@example.com'),
    );
  }

  @override
  Future<void> sync({bool showStatus = false}) async {
    syncCalls += 1;
  }
}
