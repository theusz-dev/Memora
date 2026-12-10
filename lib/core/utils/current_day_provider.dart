import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Meia-noite local do dia de [moment].
DateTime localStartOfDay(DateTime moment) {
  return DateTime(moment.year, moment.month, moment.day);
}

/// Dia local atual usado pelas consultas de vencimento e estatísticas.
///
/// Mantido num provider separado para que a fila de hoje, os contadores dos
/// decks e o dashboard se atualizem na virada de dia sem precisar matar o app.
class CurrentDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => localStartOfDay(DateTime.now());

  void refresh({DateTime? now}) {
    final today = localStartOfDay(now ?? DateTime.now());
    if (today != state) {
      state = today;
    }
  }
}

final currentDayProvider = NotifierProvider<CurrentDayNotifier, DateTime>(
  CurrentDayNotifier.new,
);

/// Atualiza [currentDayProvider] sempre que o app volta ao primeiro plano.
class DayRolloverObserver extends ConsumerStatefulWidget {
  const DayRolloverObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DayRolloverObserver> createState() =>
      _DayRolloverObserverState();
}

class _DayRolloverObserverState extends ConsumerState<DayRolloverObserver>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(currentDayProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
