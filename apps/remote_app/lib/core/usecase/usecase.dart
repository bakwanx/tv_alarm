import 'package:shared/shared.dart';

/// A single application operation. Use cases are the only entry point from
/// the presentation layer (cubits, HTTP handlers) into the domain.
abstract interface class UseCase<T, P> {
  Future<Result<T>> call(P params);
}

/// Marker for use cases that need no input.
final class NoParams {
  const NoParams();
}
