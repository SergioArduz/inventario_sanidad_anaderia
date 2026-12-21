import 'dart:convert';
import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

const api = 'http://10.0.2.2:5050/api/sync/relacional';
const tokenPrueba = 'token-temporal-exclusivo-para-pruebas-12345';

Future<Map<String, dynamic>> solicitud(String metodo, String ruta, [Object? lote]) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl(metodo, Uri.parse('$api/$ruta'));
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $tokenPrueba');
    if (lote != null) { req.headers.contentType = ContentType.json; req.write(jsonEncode(lote)); }
    final response = await req.close();
    final texto = await response.transform(utf8.decoder).join();
    if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}: $texto');
    return Map<String, dynamic>.from(jsonDecode(texto) as Map);
  } finally { client.close(force: true); }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Actividad 07: cuatro escenarios Android y PostgreSQL', (tester) async {
    expect(Platform.isAndroid, isTrue);
    final dir = await getTemporaryDirectory();
    final archivo = File('${dir.path}/actividad07_${const Uuid().v4()}.sqlite');
    final foto = File('${dir.path}/foto_${const Uuid().v4()}.jpg');
    BaseDeDatos? db;
    BaseDeDatos abrir() => BaseDeDatos(driftDatabase(name: 'actividad07_prueba',
      native: DriftNativeOptions(databasePath: () async => archivo.path)));
    try {
      db = abrir();
      final fecha = DateTime.now().toUtc();
      final finca = const Uuid().v4(), usuario = const Uuid().v4();
      await db.into(db.fincas).insert(FincasCompanion.insert(idFinca: finca,
        nombre: 'Finca laboratorio', municipio: 'Tarija', fechaActualizacion: fecha));
      await db.into(db.usuarios).insert(UsuariosCompanion.insert(idUsuario: usuario,
        nombre: 'Ana', apellido: 'Prueba', estado: 'activo', rolGeneral: 'productor', fechaActualizacion: fecha));
      var repo = RepositorioAnimalesDrift(db);
      final primero = await repo.registrarExistente(idFinca: finca, idUsuarioResponsable: usuario,
        codigoInterno: 'AND-${const Uuid().v4()}', sexo: 'hembra', categoria: 'vaca', precisionFechaNacimiento: 'desconocida');
      await repo.registrarExistente(idFinca: finca, idUsuarioResponsable: usuario,
        codigoInterno: 'AND-${const Uuid().v4()}', sexo: 'hembra', categoria: 'vaca', precisionFechaNacimiento: 'desconocida');
      await foto.writeAsBytes([1, 2, 3, 4]);
      final fechaFoto = DateTime.now().toUtc();
      await db.into(db.evidenciasFotograficas).insert(EvidenciasFotograficasCompanion.insert(
        idEvidencia: const Uuid().v4(), idAnimal: Value(primero.idAnimal), fechaCaptura: fechaFoto,
        rutaLocal: Value(foto.path), fechaActualizacion: fechaFoto));
      primero.nombre = 'Edición sin conexión';
      await repo.actualizar(primero);
      await expectLater(SincronizadorRelacional(db, 'http://10.0.2.2:1').sincronizar(), throwsA(isA<Exception>()));
      await db.close(); db = null;
      db = abrir(); repo = RepositorioAnimalesDrift(db);
      expect(await repo.listar(), hasLength(2));
      expect((await repo.obtener(primero.idAnimal))!.nombre, 'Edición sin conexión');
      expect((await repo.obtener(primero.idAnimal))!.estadoSync, 'pendiente');
      // ignore: avoid_print
      print('EVIDENCIA 1: datos conservados al reabrir SQLite tras conexión rechazada en puerto sin servidor.');

      await SincronizadorRelacional(db, api, token: tokenPrueba).sincronizar();
      expect((await repo.obtener(primero.idAnimal))!.estadoSync, 'sincronizado');
      var central = await solicitud('GET', 'pull');
      expect((central['animales'] as List).where((a) => a['id'] == primero.idAnimal), hasLength(1));
      expect((central['evidencias_fotograficas'] as List).single['contenido_base64'], base64Encode([1, 2, 3, 4]));
      // ignore: avoid_print
      print('EVIDENCIA 2: PUSH/PULL completado; animal sincronizado y visible en API.');

      await solicitud('POST', 'push', central);
      await solicitud('POST', 'push', central);
      central = await solicitud('GET', 'pull');
      expect((central['animales'] as List).where((a) => a['id'] == primero.idAnimal), hasLength(1));
      // ignore: avoid_print
      print('EVIDENCIA 3: dos reintentos conservan un único UUID central.');

      final local = (await repo.obtener(primero.idAnimal))!;
      local.nombre = 'Cambio local anterior';
      await repo.actualizar(local);
      final remoto = (central['animales'] as List).singleWhere((a) => a['id'] == primero.idAnimal) as Map<String, dynamic>;
      remoto['nombre'] = 'Versión central ganadora';
      remoto['updated_at_ms'] = DateTime.now().millisecondsSinceEpoch + 60000;
      await solicitud('POST', 'push', central);
      await SincronizadorRelacional(db, api, token: tokenPrueba).sincronizar();
      expect((await repo.obtener(primero.idAnimal))!.nombre, 'Versión central ganadora');
      central = await solicitud('GET', 'pull');
      final borrado = (central['animales'] as List).singleWhere((a) => a['id'] == primero.idAnimal) as Map<String, dynamic>;
      borrado['is_deleted'] = true;
      borrado['updated_at_ms'] = (borrado['updated_at_ms'] as int) + 1000;
      await solicitud('POST', 'push', central);
      await SincronizadorRelacional(db, api, token: tokenPrueba).sincronizar();
      expect(await repo.obtener(primero.idAnimal), isNull);
      expect(await db.select(db.movimientosInventario).get(), hasLength(2));
      // ignore: avoid_print
      print('EVIDENCIA 4: LWW central y borrado lógico propagados; historial conservado.');
    } finally {
      await db?.close();
      if (await foto.exists()) await foto.delete();
      for (final sufijo in ['', '-wal', '-shm']) {
        final f = File('${archivo.path}$sufijo'); if (await f.exists()) await f.delete();
      }
    }
  });
}
