import 'dart:async';

import 'package:flutter/foundation.dart';

import 'result.dart';

typedef CommandAction0<T> = Future<Result<T>> Function();
typedef CommandAction1<T, A> = Future<Result<T>> Function(A);

/// Encapsulates an asynchronous action, exposing [running], [error], [completed],
/// and [result] states while preventing concurrent duplicate executions.
abstract class Command<T> extends ChangeNotifier {
  Command();

  bool _running = false;

  /// Whether the action is currently executing.
  bool get running => _running;

  Result<T>? _result;

  /// Whether the last execution completed with an [Error].
  bool get error => _result is Error;

  /// Whether the last execution completed with an [Ok].
  bool get completed => _result is Ok;

  /// Latest [Result], or `null` if not yet executed or cleared.
  Result<T>? get result => _result;

  /// Clears the latest execution result.
  void clearResult() {
    _result = null;
    notifyListeners();
  }

  Future<void> _execute(CommandAction0<T> action) async {
    if (_running) return;

    _running = true;
    _result = null;
    notifyListeners();

    try {
      _result = await action();
    } on Exception catch (e) {
      _result = Result.error(e);
    } finally {
      _running = false;
      notifyListeners();
    }
  }
}

/// A [Command] taking no arguments.
class Command0<T> extends Command<T> {
  Command0(this._action);

  final CommandAction0<T> _action;

  /// Executes the action if it is not already running.
  Future<void> execute() async {
    await _execute(_action);
  }
}

/// A [Command] taking a single argument of type [A].
class Command1<T, A> extends Command<T> {
  Command1(this._action);

  final CommandAction1<T, A> _action;

  /// Executes the action with [argument] if it is not already running.
  Future<void> execute(A argument) async {
    await _execute(() => _action(argument));
  }
}
