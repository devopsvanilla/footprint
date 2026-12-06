/// Resultado de uma operação que pode falhar com um erro tipado.
sealed class Result<T, E> {
  const Result();
}

/// Sucesso.
final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);

  final T value;

  @override
  String toString() => 'Ok($value)';
}

/// Falha.
final class Err<T, E> extends Result<T, E> {
  const Err(this.error);

  final E error;

  @override
  String toString() => 'Err($error)';
}
