import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import '../api/api_exception.dart';

class FeatureNotifier extends ChangeNotifier {
  bool busy = false;
  ApiException? error;
  bool _disposed = false;
  int _generation = 0;
  bool get isDisposed => _disposed;
  void emit() {
    if (!_disposed) notifyListeners();
  }

  void setError(ApiException? value) {
    error = value;
    emit();
  }

  Future<bool> run(Future<void> Function() operation) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    final generation = ++_generation;
    emit();
    try {
      await operation();
      return !_disposed && generation == _generation;
    } on ApiException catch (failure, stack) {
      if (kDebugMode && failure is BadResponseException) {
        developer.log(
          failure.message,
          error: failure,
          stackTrace: stack,
          name: 'api',
        );
      }
      error = failure;
      return false;
    } catch (failure, stack) {
      developer.log(
        'Unexpected operation failure',
        error: failure,
        stackTrace: stack,
        name: 'qadam',
      );
      error = const BadResponseException('Unexpected operation failure.');
      return false;
    } finally {
      busy = false;
      emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
