enum CodigoErrorRepositorio {
  datosInvalidos,
  codigoInternoDuplicado,
  referenciaInexistente,
  persistencia,
}

final class ErrorRepositorio implements Exception {
  const ErrorRepositorio(this.codigo, this.mensaje);

  final CodigoErrorRepositorio codigo;
  final String mensaje;

  @override
  String toString() => mensaje;
}
