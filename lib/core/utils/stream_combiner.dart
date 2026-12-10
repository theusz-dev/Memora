import 'dart:async';

/// Combina os valores mais recentes de duas streams em uma única stream.
///
/// Evita reconstruir um `StreamProvider` quando duas tabelas do Drift
/// (como `cards` e `reviews`) mudam durante a mesma sessão.
Stream<R> combineLatest2<A, B, R>(
  Stream<A> streamA,
  Stream<B> streamB,
  R Function(A a, B b) combiner,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  var hasA = false;
  var hasB = false;
  late A latestA;
  late B latestB;
  var doneA = false;
  var doneB = false;

  void emitIfReady() {
    if (hasA && hasB && !controller.isClosed) {
      controller.add(combiner(latestA, latestB));
    }
  }

  void closeIfBothDone() {
    if (doneA && doneB && !controller.isClosed) {
      controller.close();
    }
  }

  controller = StreamController<R>(
    onListen: () {
      subA = streamA.listen(
        (value) {
          latestA = value;
          hasA = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: () {
          doneA = true;
          closeIfBothDone();
        },
      );
      subB = streamB.listen(
        (value) {
          latestB = value;
          hasB = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: () {
          doneB = true;
          closeIfBothDone();
        },
      );
    },
    onPause: () {
      subA?.pause();
      subB?.pause();
    },
    onResume: () {
      subA?.resume();
      subB?.resume();
    },
    onCancel: () async {
      await Future.wait([
        if (subA case final a?) a.cancel(),
        if (subB case final b?) b.cancel(),
      ]);
    },
  );

  return controller.stream;
}
