/// Typed domain and data errors for explicit error states across screens.
sealed class AppFailure implements Exception {
  const AppFailure(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

class StorageFailure extends AppFailure {
  const StorageFailure(super.message, [super.cause]);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, [super.cause]);
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message, [super.cause]);
}

class ClockIntegrityFailure extends AppFailure {
  const ClockIntegrityFailure(super.message, [super.cause]);
}
