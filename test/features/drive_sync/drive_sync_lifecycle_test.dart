import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/utils/connectivity_service.dart';
import 'package:memora/features/decks/deck_model.dart';
import 'package:memora/features/decks/deck_repository.dart';
import 'package:memora/features/drive_sync/drive_sync_controller.dart';
import 'package:memora/features/drive_sync/widgets/drive_sync_lifecycle.dart';

void main() {
  testWidgets('requests Drive sync on open, return, and reconnection', (
    tester,
  ) async {
    final connectivity = _Connectivity();
    addTearDown(connectivity.changes.close);
    final controller = _RecordingController();
    final catalogChanges = StreamController<List<DeckModel>>();
    addTearDown(catalogChanges.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityServiceProvider.overrideWithValue(connectivity),
          decksStreamProvider.overrideWith((ref) => catalogChanges.stream),
          driveSyncControllerProvider.overrideWith(() => controller),
        ],
        child: const DriveSyncLifecycle(child: SizedBox()),
      ),
    );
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

    catalogChanges.add([]);
    await tester.pump();
    expect(controller.syncCalls, 4);
    catalogChanges.add([]);
    await tester.pump();
    expect(controller.syncCalls, 4);
  });
}

class _Connectivity extends ConnectivityService {
  final changes = StreamController<bool>();

  @override
  Stream<bool> get onlineChanges => changes.stream;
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
