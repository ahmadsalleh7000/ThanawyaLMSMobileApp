import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/core/errors/app_failure.dart';
import 'package:tebyan_mobile/core/errors/error_reporter.dart';

void main() {
  test('dedupes, caps, skips expected failures and respects enabled', () async {
    final sent = <Map<String, Object?>>[];
    var on = true;
    final reporter = ErrorReporter(
      send: (r) async => sent.add(r),
      enabled: () => on,
      appVersion: '1.2.3',
      maxPerSession: 2,
    );
    final stack = StackTrace.fromString('#0 a\n#1 b\n#2 c');

    reporter.report(StateError('boom'), stack, fatal: true);
    reporter.report(StateError('boom'), stack); // duplicate
    reporter.report(AppFailure(kind: FailureKind.network), stack); // expected
    on = false;
    reporter.report(StateError('hidden'), stack); // disabled
    on = true;
    reporter.report(ArgumentError('x' * 500), null);
    reporter.report(StateError('over the cap'), stack);

    expect(sent, hasLength(2));
    expect(sent.first, {
      'platform': 'android',
      'app_version': '1.2.3',
      'error': 'Bad state: boom',
      'stack': '#0 a\n#1 b\n#2 c',
      'fatal': true,
    });
    expect((sent.last['error']! as String).length, 300);
    expect(sent.last['stack'], isNull);
  });

  test('a failing send never escapes', () {
    final reporter = ErrorReporter(
      send: (_) => Future.error(Exception('offline')),
      enabled: () => true,
    );
    expect(() => reporter.report(StateError('x'), null), returnsNormally);
  });
}
