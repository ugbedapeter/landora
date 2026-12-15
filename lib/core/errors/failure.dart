/// Domain-level failure. Repositories translate infrastructure exceptions
/// (Supabase, network, storage) into these so the UI never handles
/// vendor-specific types.
sealed class Failure implements Exception {
  const Failure(this.message);

  /// Safe to show to the user.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class AuthFailure extends Failure {
  const AuthFailure(super.message, {this.code});
  final String? code;
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'Unable to connect. Check your internet connection and try again.',
  ]);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([
    super.message = 'We couldn’t find what you were looking for.',
  ]);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'Something went wrong. Please try again.',
  ]);
}

/// Converts any thrown object into a user-presentable message.
String describeError(Object error) =>
    error is Failure ? error.message : const UnexpectedFailure().message;
