import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/utils/command.dart';
import 'package:iot_mompanion_mobile/utils/result.dart';

void main() {
  group('Result', () {
    test('Ok wraps value correctly', () {
      const result = Result.ok(42);
      expect(result, isA<Ok<int>>());
      expect((result as Ok<int>).value, 42);
    });

    test('Error wraps exception correctly', () {
      final exception = Exception('boom');
      final result = Result<int>.error(exception);
      expect(result, isA<Error<int>>());
      expect((result as Error<int>).error, exception);
    });
  });

  group('Command0', () {
    test('completes with Ok and notifies listeners', () async {
      final command = Command0<String>(() async => const Result.ok('done'));
      var notifications = 0;
      command.addListener(() => notifications++);

      await command.execute();

      expect(command.running, isFalse);
      expect(command.completed, isTrue);
      expect(command.error, isFalse);
      expect((command.result as Ok<String>).value, 'done');
      expect(notifications, 2);
    });

    test('ignores concurrent duplicate executions while running', () async {
      final completer = Completer<Result<int>>();
      var calls = 0;
      final command = Command0<int>(() {
        calls++;
        return completer.future;
      });

      final first = command.execute();
      final second = command.execute();
      expect(command.running, isTrue);
      expect(calls, 1);

      completer.complete(const Result.ok(1));
      await Future.wait([first, second]);

      expect(calls, 1);
      expect(command.completed, isTrue);
    });

    test('captures thrown Exception as Error', () async {
      final command = Command0<void>(() async => throw Exception('unexpected'));

      await command.execute();

      expect(command.running, isFalse);
      expect(command.error, isTrue);
      expect(command.completed, isFalse);
    });
  });

  group('Command1', () {
    test('passes argument and clears result', () async {
      final command = Command1<int, int>((x) async => Result.ok(x * 2));

      await command.execute(21);
      expect((command.result as Ok<int>).value, 42);

      command.clearResult();
      expect(command.result, isNull);
      expect(command.completed, isFalse);
      expect(command.error, isFalse);
    });
  });
}
