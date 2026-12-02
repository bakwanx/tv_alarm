import 'package:equatable/equatable.dart';

/// An expected failure, safe to show to the user via [message].
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [runtimeType, message];

  @override
  String toString() => '$runtimeType($message)';
}

/// Input did not pass validation (bad time, unknown link, ...).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The requested record does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Not found.']);
}

/// Reading or writing local storage failed.
final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Could not access local storage.']);
}

/// The TV could not be reached on the local network.
final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'Cannot reach your TV. Make sure both devices are on the same Wi-Fi.',
  ]);
}

/// The request was rejected because the client is not (or no longer) paired.
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'This phone is no longer paired with the TV.',
  ]);
}

/// Pairing failed (wrong code, expired code, too many attempts, ...).
final class PairingFailure extends Failure {
  const PairingFailure(super.message, {this.code});

  final String? code;

  @override
  List<Object?> get props => [...super.props, code];
}

/// Any other unexpected failure.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong.']);
}
