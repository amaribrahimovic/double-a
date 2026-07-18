/// A minimal `Either` for modelling success/failure without exceptions.
///
/// Convention (matching most Dart FP usage): [Left] is the error branch,
/// [Right] is the success branch. Usecases return `Either<Failure, T>` so the
/// caller must handle both outcomes explicitly.
sealed class Either<L, R> {
  const Either();

  bool get isLeft => this is Left<L, R>;
  bool get isRight => this is Right<L, R>;

  /// Collapse both branches into a single value.
  T fold<T>(T Function(L left) onLeft, T Function(R right) onRight) {
    final self = this;
    return switch (self) {
      Left<L, R>(:final value) => onLeft(value),
      Right<L, R>(:final value) => onRight(value),
    };
  }
}

class Left<L, R> extends Either<L, R> {
  const Left(this.value);
  final L value;
}

class Right<L, R> extends Either<L, R> {
  const Right(this.value);
  final R value;
}
