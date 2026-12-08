import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/connectivity_service.dart';
import '../drive_sync_controller.dart';

/// Decide quando sincronizar: ao abrir e ao voltar para o app, quando a
/// conexão volta e logo depois de qualquer alteração nos dados.
class DriveSyncLifecycle extends ConsumerStatefulWidget {
  const DriveSyncLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DriveSyncLifecycle> createState() => _DriveSyncLifecycleState();
}

class _DriveSyncLifecycleState extends ConsumerState<DriveSyncLifecycle> {
  /// Junta uma sessão de estudo, em que cada card grava no banco, num envio
  /// só.
  static const _quietPeriod = Duration(seconds: 10);

  late final AppLifecycleListener _listener;
  late final StreamSubscription<void> _changes;
  Timer? _pending;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: _sync, onHide: _flush);
    _changes = ref.read(appDatabaseProvider).tableUpdates().listen((_) {
      _pending?.cancel();
      _pending = Timer(_quietPeriod, _sync);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  /// Ao sair do app, envia o que estava esperando o intervalo.
  void _flush() {
    if (_pending?.isActive ?? false) {
      _sync();
    }
  }

  void _sync() {
    _pending?.cancel();
    if (mounted) {
      unawaited(ref.read(driveSyncControllerProvider.notifier).sync());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(onlineStatusProvider, (_, next) {
      if (next.asData?.value == true) {
        _sync();
      }
    });
    return widget.child;
  }

  @override
  void dispose() {
    _pending?.cancel();
    unawaited(_changes.cancel());
    _listener.dispose();
    super.dispose();
  }
}
