import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

Stopwatch virtualWatch() => clock.stopwatch();

/// 网络竞争与二维码回调必须真实经过取消、握手超时和结果停留窗口。
/// 按虚拟时间推进原有 Timer，避免 CI 忙时误判先后顺序，不缩短被测延时。
void timedTest(String description, Future<void> Function() body) {
  test(description, () {
    fakeAsync((time) {
      var finished = false;
      Object? exception;
      StackTrace? trace;
      body().then((_) => finished = true,
          onError: (Object error, StackTrace stack) {
        exception = error;
        trace = stack;
        finished = true;
      });
      time.flushMicrotasks();
      while (!finished && time.elapsed < const Duration(seconds: 5)) {
        time.elapse(const Duration(milliseconds: 5));
      }
      if (exception != null) Error.throwWithStackTrace(exception!, trace!);
      expect(finished, isTrue, reason: '虚拟时间内未完成，检查定时器或待处理的异步调用');
    });
  });
}
