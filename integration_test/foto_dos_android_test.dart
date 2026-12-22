import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:drift_flutter/drift_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_animales_drift.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

const rol = String.fromEnvironment('ROL');
const api = 'http://10.0.2.2:5050/api/sync/relacional';
const token = 'token-temporal-exclusivo-para-pruebas-12345';
const idFoto = '60000000-0000-4000-8000-000000000001';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('fotografía entre dos dispositivos Android', (tester) async {
    expect(Platform.isAndroid, isTrue);
    expect(['origen', 'destino'], contains(rol));
    final dir = await getTemporaryDirectory();
    final archivo = File('${dir.path}/foto_dos_${const Uuid().v4()}.sqlite');
    final db = BaseDeDatos(
      driftDatabase(
        name: 'foto_dos',
        native: DriftNativeOptions(databasePath: () async => archivo.path),
      ),
    );
    try {
      if (rol == 'origen') {
        final ahora = DateTime.now().toUtc();
        final finca = const Uuid().v4(), usuario = const Uuid().v4();
        await db
            .into(db.fincas)
            .insert(
              FincasCompanion.insert(
                idFinca: finca,
                nombre: 'Finca prueba',
                municipio: 'Tarija',
                fechaActualizacion: ahora,
              ),
            );
        await db
            .into(db.usuarios)
            .insert(
              UsuariosCompanion.insert(
                idUsuario: usuario,
                nombre: 'Ana',
                apellido: 'Prueba',
                estado: 'activo',
                rolGeneral: 'productor',
                fechaActualizacion: ahora,
              ),
            );
        final animal = await RepositorioAnimalesDrift(db).registrarExistente(
          idFinca: finca,
          idUsuarioResponsable: usuario,
          codigoInterno: 'FOTO-ANDROID',
          sexo: 'hembra',
          categoria: 'vaca',
          precisionFechaNacimiento: 'desconocida',
        );
        final grabador = ui.PictureRecorder();
        final canvas = Canvas(grabador);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 24, 24),
          Paint()..color = const Color(0xff368642),
        );
        final imagen = await grabador.endRecording().toImage(24, 24);
        final bytes = (await imagen.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        imagen.dispose();
        final foto = File('${dir.path}/foto_origen_${const Uuid().v4()}.png');
        await foto.writeAsBytes(bytes);
        final captura = DateTime.now().toUtc();
        await db
            .into(db.evidenciasFotograficas)
            .insert(
              EvidenciasFotograficasCompanion.insert(
                idEvidencia: idFoto,
                idAnimal: Value(animal.idAnimal),
                fechaCaptura: captura,
                rutaLocal: Value(foto.path),
                fechaActualizacion: captura,
              ),
            );
        await SincronizadorRelacional(db, api, token: token).sincronizar();
        // ignore: avoid_print
        print('ORIGEN: fotografía PNG enviada desde Android.');
      } else {
        await SincronizadorRelacional(db, api, token: token).sincronizar();
        final evidencia =
            (await db.select(db.evidenciasFotograficas).get()).single;
        expect(evidencia.idEvidencia, idFoto);
        final foto = File(evidencia.rutaLocal!);
        expect(await foto.exists(), isTrue);
        final codec = await ui.instantiateImageCodec(await foto.readAsBytes());
        final frame = await codec.getNextFrame();
        expect(frame.image.width, 24);
        expect(frame.image.height, 24);
        frame.image.dispose();
        codec.dispose();
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: Image.file(foto))),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsOneWidget);
        expect(tester.takeException(), isNull);
        // ignore: avoid_print
        print(
          'DESTINO: fotografía descargada, decodificada y mostrada en Android.',
        );
      }
    } finally {
      await db.close();
      for (final sufijo in ['', '-wal', '-shm']) {
        final f = File('${archivo.path}$sufijo');
        if (await f.exists()) await f.delete();
      }
    }
  });
}
