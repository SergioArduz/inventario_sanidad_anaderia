import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/models/modelos_ganaderos.dart';
import '../../../domain/repositorios/error_repositorio.dart';
import '../../../domain/repositorios/repositorio_animales.dart';
import '../database/base_de_datos.dart';
import 'validacion_historial.dart';

final class RepositorioAnimalesDrift implements RepositorioAnimales {
  RepositorioAnimalesDrift(this._bd, {DateTime Function()? ahora})
    : _ahora = ahora ?? DateTime.now;

  final BaseDeDatos _bd;
  final DateTime Function() _ahora;
  static const _uuid = Uuid();

  @override
  Future<List<Animal>> listar({
    String? busqueda,
    bool soloActivos = false,
  }) async {
    try {
      return await _consulta(
        busqueda: busqueda,
        soloActivos: soloActivos,
      ).get();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el inventario.',
      );
    }
  }

  @override
  Stream<List<Animal>> observar({
    String? busqueda,
    bool soloActivos = false,
  }) async* {
    try {
      yield* _consulta(busqueda: busqueda, soloActivos: soloActivos).watch();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el inventario.',
      );
    }
  }

  SimpleSelectStatement<$AnimalesTable, Animal> _consulta({
    String? busqueda,
    required bool soloActivos,
  }) {
    final consulta = _bd.select(_bd.animales)
      ..where(
        (a) =>
            a.fechaEliminacion.isNull() |
            (soloActivos
                ? a.estadoSync.equals('enConflicto')
                : const Constant(false)),
      );
    if (soloActivos) {
      consulta.where(
        (a) => CustomExpression<bool>(
          "(animales.estado_sync = 'enConflicto' OR NOT EXISTS (SELECT 1 FROM movimientos_inventario m WHERE m.id_animal = animales.id_animal AND m.fecha_eliminacion IS NULL AND m.tipo_movimiento IN ('venta', 'muerte')))",
          watchedTables: [_bd.movimientosInventario],
        ),
      );
    }
    final texto = busqueda?.trim();
    if (texto != null && texto.isNotEmpty) {
      final patron =
          '%${texto.replaceAll('\\', '\\\\').replaceAll('%', '\\%').replaceAll('_', '\\_')}%';
      consulta.where(
        (a) =>
            a.codigoInterno.like(patron, escapeChar: '\\') |
            a.nombre.like(patron, escapeChar: '\\') |
            a.arete.like(patron, escapeChar: '\\'),
      );
    }
    consulta.orderBy([(a) => OrderingTerm.asc(a.codigoInterno)]);
    return consulta;
  }

  @override
  Future<Animal?> obtener(String idAnimal) async {
    try {
      return await (_bd.select(_bd.animales)..where(
            (a) => a.idAnimal.equals(idAnimal) & a.fechaEliminacion.isNull(),
          ))
          .getSingleOrNull();
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo consultar el animal.',
      );
    }
  }

  @override
  Future<Animal> actualizar(Animal animal) async {
    if ([
          animal.idAnimal,
          animal.idFincaActual,
          animal.codigoInterno,
          animal.sexo,
          animal.categoria,
          animal.precisionFechaNacimiento,
        ].any((valor) => valor.trim().isEmpty) ||
        (animal.fechaNacimiento?.isAfter(_ahora()) ?? false)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Revisa los datos obligatorios y la fecha de nacimiento.',
      );
    }
    try {
      return await _bd.transaction(() async {
        final actual = await obtener(animal.idAnimal);
        if (actual == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El animal no existe o fue eliminado.',
          );
        }
        if (animal.idFincaActual != actual.idFincaActual) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El cambio de finca debe registrarse mediante un movimiento.',
          );
        }
        final movimientos =
            await (_bd.select(_bd.movimientosInventario)..where(
                  (m) =>
                      m.idAnimal.equals(animal.idAnimal) &
                      m.fechaEliminacion.isNull(),
                ))
                .get();
        final ingresos = movimientos
            .where(
              (m) => [
                'altaInicial',
                'compra',
                'nacimiento',
              ].contains(m.tipoMovimiento),
            )
            .toList();
        if (ingresos.length != 1) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El animal debe tener exactamente un movimiento de ingreso vigente.',
          );
        }
        final ingreso = ingresos.single;
        if (animal.fechaNacimiento != null &&
            movimientos.any(
              (m) => m.fechaMovimiento.isBefore(animal.fechaNacimiento!),
            )) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'La fecha de nacimiento no puede ser posterior a un movimiento.',
          );
        }
        if (ingreso.tipoMovimiento == 'nacimiento') {
          if (animal.idPartoOrigen == null || animal.fechaNacimiento == null) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'Un ingreso por nacimiento requiere parto y fecha de nacimiento.',
            );
          }
          final parto =
              await (_bd.select(_bd.eventosReproductivos)..where(
                    (e) =>
                        e.idEvento.equals(animal.idPartoOrigen!) &
                        e.fechaEliminacion.isNull(),
                  ))
                  .getSingleOrNull();
          if (parto == null) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.referenciaInexistente,
              'El parto de origen no existe.',
            );
          }
          final nacimiento = animal.fechaNacimiento!;
          if (parto.tipoEvento.trim().toLowerCase() != 'parto' ||
              parto.idFinca != ingreso.idFincaDestino ||
              parto.fechaEvento.year != nacimiento.year ||
              parto.fechaEvento.month != nacimiento.month ||
              parto.fechaEvento.day != nacimiento.day ||
              parto.idHembra == animal.idAnimal) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'El parto debe coincidir con la finca de ingreso y la fecha de nacimiento.',
            );
          }
        } else if (animal.idPartoOrigen != null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El parto de origen requiere un ingreso por nacimiento.',
          );
        }
        final codigo = animal.codigoInterno.trim();
        final duplicado =
            await (_bd.select(_bd.animales)..where(
                  (a) =>
                      a.codigoInterno.equals(codigo) &
                      a.idAnimal.isNotValue(animal.idAnimal),
                ))
                .getSingleOrNull();
        if (duplicado != null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.codigoInternoDuplicado,
            'Ya existe un animal con ese código interno.',
          );
        }
        await (_bd.update(
          _bd.animales,
        )..where((a) => a.idAnimal.equals(animal.idAnimal))).write(
          AnimalesCompanion(
            codigoInterno: Value(codigo),
            idPartoOrigen: Value(animal.idPartoOrigen),
            nombre: Value(animal.nombre),
            arete: Value(animal.arete),
            sexo: Value(animal.sexo.trim()),
            categoria: Value(animal.categoria.trim()),
            fechaNacimiento: Value(animal.fechaNacimiento),
            precisionFechaNacimiento: Value(
              animal.precisionFechaNacimiento.trim(),
            ),
            estadoSync: const Value('pendiente'),
            fechaActualizacion: Value(_ahora().toUtc()),
          ),
        );
        return (await obtener(animal.idAnimal))!;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo actualizar el animal.',
      );
    }
  }

  @override
  Future<void> registrarBaja({
    required String idAnimal,
    required String idUsuarioResponsable,
    required String tipoMovimiento,
    required DateTime fechaMovimiento,
    String? observaciones,
  }) async {
    if (!['venta', 'muerte'].contains(tipoMovimiento) ||
        idUsuarioResponsable.trim().isEmpty ||
        fechaMovimiento.isAfter(_ahora())) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Indica una venta o muerte, responsable y fecha válida.',
      );
    }
    try {
      await _bd.transaction(() async {
        final animal = await obtener(idAnimal);
        final usuario =
            await (_bd.select(_bd.usuarios)..where(
                  (u) =>
                      u.idUsuario.equals(idUsuarioResponsable) &
                      u.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (animal == null || usuario == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'El animal o el responsable no existe.',
          );
        }
        final anterior =
            await (_bd.select(_bd.movimientosInventario)..where(
                  (m) =>
                      m.idAnimal.equals(idAnimal) &
                      m.fechaEliminacion.isNull() &
                      m.tipoMovimiento.isIn(['venta', 'muerte']),
                ))
                .get();
        final ingresos =
            await (_bd.select(_bd.movimientosInventario)..where(
                  (m) =>
                      m.idAnimal.equals(idAnimal) &
                      m.fechaEliminacion.isNull() &
                      m.tipoMovimiento.isIn([
                        'altaInicial',
                        'compra',
                        'nacimiento',
                      ]),
                ))
                .get();
        final traslados =
            await (_bd.select(_bd.movimientosInventario)..where(
                  (m) =>
                      m.idAnimal.equals(idAnimal) &
                      m.fechaEliminacion.isNull() &
                      m.tipoMovimiento.equals('traslado'),
                ))
                .get();
        if (anterior.isNotEmpty ||
            ingresos.any((m) => !fechaMovimiento.isAfter(m.fechaMovimiento)) ||
            traslados.any((m) => !fechaMovimiento.isAfter(m.fechaMovimiento)) ||
            (animal.fechaNacimiento != null &&
                fechaMovimiento.isBefore(animal.fechaNacimiento!))) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.datosInvalidos,
            'El animal ya tiene una baja o la fecha no es posterior al historial de traslados.',
          );
        }
        ValidacionHistorial.validarSecuencia(
          await ValidacionHistorial(_bd).historial(idAnimal),
        );
        final ahora = _ahora().toUtc();
        await _bd
            .into(_bd.movimientosInventario)
            .insert(
              MovimientosInventarioCompanion.insert(
                idMovimiento: _uuid.v4(),
                idAnimal: idAnimal,
                idFincaOrigen: Value(animal.idFincaActual),
                idUsuarioResponsable: idUsuarioResponsable,
                tipoMovimiento: tipoMovimiento,
                fechaMovimiento: fechaMovimiento,
                fechaActualizacion: ahora,
                observaciones: Value(observaciones),
              ),
            );
        await ValidacionHistorial(_bd).validarActividades(idAnimal);
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo registrar la baja.',
      );
    }
  }

  @override
  Future<Animal> registrarExistente({
    required String idFinca,
    required String idUsuarioResponsable,
    required String codigoInterno,
    required String sexo,
    required String categoria,
    required String precisionFechaNacimiento,
    String? nombre,
    String? arete,
    DateTime? fechaNacimiento,
  }) => registrarIngreso(
    tipo: TipoIngresoAnimal.altaInicial,
    fechaIngreso: _ahora().toUtc(),
    idFinca: idFinca,
    idUsuarioResponsable: idUsuarioResponsable,
    codigoInterno: codigoInterno,
    sexo: sexo,
    categoria: categoria,
    precisionFechaNacimiento: precisionFechaNacimiento,
    nombre: nombre,
    arete: arete,
    fechaNacimiento: fechaNacimiento,
  );

  @override
  Future<Animal> registrarIngreso({
    required TipoIngresoAnimal tipo,
    required DateTime fechaIngreso,
    required String idFinca,
    required String idUsuarioResponsable,
    required String codigoInterno,
    required String sexo,
    required String categoria,
    required String precisionFechaNacimiento,
    String? nombre,
    String? arete,
    DateTime? fechaNacimiento,
    String? idPartoOrigen,
    String? observaciones,
  }) async {
    final codigo = codigoInterno.trim();
    final fechaRegistro = _ahora().toUtc();
    if ([
      idFinca,
      idUsuarioResponsable,
      codigo,
      sexo,
      categoria,
      precisionFechaNacimiento,
    ].any((valor) => valor.trim().isEmpty)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'Completa la finca, el responsable y los datos obligatorios del animal.',
      );
    }
    if (fechaIngreso.isAfter(fechaRegistro) ||
        (fechaNacimiento != null && fechaNacimiento.isAfter(fechaIngreso)) ||
        (tipo == TipoIngresoAnimal.nacimiento &&
            (idPartoOrigen == null ||
                idPartoOrigen.trim().isEmpty ||
                fechaNacimiento == null)) ||
        (tipo != TipoIngresoAnimal.nacimiento && idPartoOrigen != null)) {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.datosInvalidos,
        'La fecha de nacimiento no puede ser posterior al registro.',
      );
    }

    try {
      return await _bd.transaction(() async {
        final finca =
            await (_bd.select(_bd.fincas)..where(
                  (fila) =>
                      fila.idFinca.equals(idFinca) &
                      fila.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        final responsable =
            await (_bd.select(_bd.usuarios)..where(
                  (fila) =>
                      fila.idUsuario.equals(idUsuarioResponsable) &
                      fila.fechaEliminacion.isNull(),
                ))
                .getSingleOrNull();
        if (finca == null || responsable == null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.referenciaInexistente,
            'La finca o el usuario responsable no está disponible.',
          );
        }
        if (tipo == TipoIngresoAnimal.nacimiento) {
          final parto =
              await (_bd.select(_bd.eventosReproductivos)..where(
                    (e) =>
                        e.idEvento.equals(idPartoOrigen!) &
                        e.fechaEliminacion.isNull(),
                  ))
                  .getSingleOrNull();
          if (parto == null) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.referenciaInexistente,
              'El parto de origen no existe.',
            );
          }
          if (parto.tipoEvento.toLowerCase() != 'parto' ||
              parto.idFinca != idFinca ||
              parto.fechaEvento.year != fechaNacimiento!.year ||
              parto.fechaEvento.month != fechaNacimiento.month ||
              parto.fechaEvento.day != fechaNacimiento.day) {
            throw const ErrorRepositorio(
              CodigoErrorRepositorio.datosInvalidos,
              'El parto debe pertenecer a la finca y coincidir con la fecha de nacimiento.',
            );
          }
        }

        final duplicado =
            await (_bd.select(_bd.animales)
                  ..where((fila) => fila.codigoInterno.equals(codigo)))
                .getSingleOrNull();
        if (duplicado != null) {
          throw const ErrorRepositorio(
            CodigoErrorRepositorio.codigoInternoDuplicado,
            'Ya existe un animal con ese código interno.',
          );
        }

        final animal = await _bd
            .into(_bd.animales)
            .insertReturning(
              AnimalesCompanion.insert(
                idAnimal: _uuid.v4(),
                idFincaActual: idFinca,
                idPartoOrigen: Value(idPartoOrigen),
                codigoInterno: codigo,
                nombre: Value(nombre?.trim()),
                arete: Value(arete?.trim()),
                sexo: sexo.trim(),
                categoria: categoria.trim(),
                fechaNacimiento: Value(fechaNacimiento),
                precisionFechaNacimiento: precisionFechaNacimiento.trim(),
                fechaActualizacion: fechaRegistro,
              ),
            );

        // La ficha y su primer movimiento se confirman juntos.
        await _bd
            .into(_bd.movimientosInventario)
            .insert(
              MovimientosInventarioCompanion.insert(
                idMovimiento: _uuid.v4(),
                idAnimal: animal.idAnimal,
                idFincaDestino: Value(idFinca),
                idUsuarioResponsable: idUsuarioResponsable,
                tipoMovimiento: tipo.name,
                fechaMovimiento: fechaIngreso,
                fechaActualizacion: fechaRegistro,
                observaciones: Value(observaciones),
              ),
            );
        await ValidacionHistorial(_bd).validarActividades(animal.idAnimal);
        return animal;
      });
    } on ErrorRepositorio {
      rethrow;
    } on Exception {
      throw const ErrorRepositorio(
        CodigoErrorRepositorio.persistencia,
        'No se pudo guardar el animal y su movimiento inicial.',
      );
    }
  }
}
