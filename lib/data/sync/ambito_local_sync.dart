import '../local/database/base_de_datos.dart';

/// El dispositivo conserva su almacén y su cola al actualizar SQLite. Un
/// almacén asociado a una identidad no puede volver a vincularse a otra.
Future<void> vincularAmbitoLocal(
  BaseDeDatos bd, {
  required String servidor,
  required String usuario,
  required String finca,
}) => bd.transaction(() async {
  final anterior = await bd
      .customSelect(
        'SELECT servidor, usuario, finca FROM ambito_sincronizacion WHERE id = 1',
      )
      .getSingleOrNull();
  if (anterior != null &&
      (anterior.read<String>('servidor') != servidor ||
          anterior.read<String>('usuario') != usuario ||
          anterior.read<String>('finca') != finca)) {
    throw const FormatException(
      'Los datos de este dispositivo ya están vinculados a otra cuenta, finca o servidor.',
    );
  }

  // Se incluyen registros eliminados y pendientes. No se reasigna una finca
  // histórica según la selección del usuario.
  final fincas = await bd.customSelect('''
    SELECT id_finca AS finca FROM fincas
    UNION SELECT id_finca FROM asignaciones_finca
    UNION SELECT id_finca_actual FROM animales
    UNION SELECT id_finca_origen FROM movimientos_inventario WHERE id_finca_origen IS NOT NULL
    UNION SELECT id_finca_destino FROM movimientos_inventario WHERE id_finca_destino IS NOT NULL
    UNION SELECT id_finca FROM eventos_reproductivos
    UNION SELECT id_finca FROM jornadas_sanitarias
    UNION SELECT id_finca FROM ordenos
    ''').get();
  if (fincas.any((r) => r.read<String>('finca') != finca)) {
    throw const FormatException(
      'Esta base contiene datos de otra finca. Se conservaron los cambios locales y se requiere revisar la base antes de sincronizar.',
    );
  }
  if (anterior == null) {
    await bd.customStatement(
      'INSERT INTO ambito_sincronizacion VALUES (1, ?, ?, ?)',
      [servidor, usuario, finca],
    );
  }
});
