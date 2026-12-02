import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/connectivity_service.dart';
import '../../decks/deck_model.dart';
import '../../decks/deck_repository.dart';
import '../drive_sync_controller.dart';

class DriveSyncLifecycle extends ConsumerStatefulWidget {
  const DriveSyncLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DriveSyncLifecycle> createState() => _DriveSyncLifecycleState();
}

class _DriveSyncLifecycleState extends ConsumerState<DriveSyncLifecycle> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: _sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _sync() {
    if (mounted) {
      unawaited(ref.read(driveSyncControllerProvider.notifier).sync());
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(
      driveSyncControllerProvider.select((value) => value.account),
    );
    if (account != null) {
      ref.listen(decksStreamProvider, (previous, next) {
        final before = previous?.asData?.value;
        final after = next.asData?.value;
        if (after != null && !mapEquals(_titles(before), _titles(after))) {
          _sync();
        }
      });
      ref.listen(onlineStatusProvider, (_, next) {
        if (next.asData?.value == true) {
          _sync();
        }
      });
    }
    return widget.child;
  }

  Map<String, String>? _titles(List<DeckModel>? decks) {
    return decks == null
        ? null
        : {for (final deck in decks) deck.id: deck.title};
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }
}
