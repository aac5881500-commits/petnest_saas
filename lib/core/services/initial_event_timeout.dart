import 'dart:async';

/// Time out the first event only; an idle, already-loaded map remains usable.
Stream<T> withInitialEventTimeout<T>(Stream<T> source, Duration duration) =>
    Stream<T>.multi((output) {
      final timer = Timer(
        duration,
        () => output.addError(TimeoutException('資料載入逾時')),
      );
      final subscription = source.listen(
        (value) {
          timer.cancel();
          output.add(value);
        },
        onError: (Object error, StackTrace stack) {
          timer.cancel();
          output.addError(error, stack);
        },
        onDone: () {
          timer.cancel();
          output.close();
        },
      );
      output.onCancel = () {
        timer.cancel();
        return subscription.cancel();
      };
    });
