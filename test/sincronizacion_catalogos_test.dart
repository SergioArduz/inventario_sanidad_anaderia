import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/sync/sincronizador_relacional.dart';
import 'package:inventario_sanidad_anaderia/data/local/repositorios/repositorio_fincas_drift.dart';

void main() {
  test('concilia catálogos idénticos y recibe cambios posteriores', () async {
    const finca = '10000000-0000-4000-8000-000000000001';
    const usuario = '20000000-0000-4000-8000-000000000001';
    final bd = BaseDeDatos(NativeDatabase.memory());
    final fecha = DateTime.utc(2025);
    await bd
        .into(bd.fincas)
        .insert(
          FincasCompanion.insert(
            idFinca: finca,
            nombre: 'Finca',
            municipio: 'Tarija',
            fechaActualizacion: fecha,
          ),
        );
    await bd
        .into(bd.usuarios)
        .insert(
          UsuariosCompanion.insert(
            idUsuario: usuario,
            nombre: 'Pedro',
            apellido: 'Prueba',
            estado: 'activo',
            rolGeneral: 'productor',
            fechaActualizacion: fecha,
          ),
        );
    final remoto = <String, List<Map<String, Object?>>>{
      for (final tabla in SincronizadorRelacional.esquema.keys) tabla: [],
      'fincas': [
        {
          'id': finca,
          'nombre': 'Finca',
          'municipio': 'Tarija',
          'comunidad': null,
          'descripcion': null,
          'updated_at_ms': 1,
          'is_deleted': false,
        },
      ],
      'usuarios': [
        {
          'id': usuario,
          'nombre': 'Pedro',
          'apellido': 'Prueba',
          'telefono': null,
          'estado': 'activo',
          'rol_general': 'productor',
          'updated_at_ms': 1,
          'is_deleted': false,
        },
      ],
    };
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async {
      await server.close(force: true);
      await bd.close();
    });
    server.listen((req) async {
      if (req.method == 'POST') await req.drain<void>();
      req.response.headers.contentType = ContentType.json;
      req.response.write(
        jsonEncode(
          req.uri.path.endsWith('/contexto')
              ? {'usuario': usuario, 'finca': finca, 'puedeEscribir': true}
              : remoto,
        ),
      );
      await req.response.close();
    });
    final sync = SincronizadorRelacional(
      bd,
      'http://127.0.0.1:${server.port}/api/sync/relacional',
      token: 'prueba',
      finca: finca,
    );
    await sync.sincronizar();
    expect((await bd.select(bd.fincas).getSingle()).estadoSync, 'sincronizado');
    expect(
      (await bd.select(bd.usuarios).getSingle()).estadoSync,
      'sincronizado',
    );
    remoto['fincas']!.single['nombre'] = 'Finca cambiada';
    remoto['fincas']!.single['updated_at_ms'] = 2;
    remoto['usuarios']!.single['nombre'] = 'Pedro cambiado';
    remoto['usuarios']!.single['updated_at_ms'] = 2;
    await sync.sincronizar();
    expect((await bd.select(bd.fincas).getSingle()).nombre, 'Finca cambiada');
    expect((await bd.select(bd.usuarios).getSingle()).nombre, 'Pedro cambiado');
    final fincaLocal = (await bd.select(bd.fincas).getSingle())
      ..nombre = 'Cambio pendiente';
    await RepositorioFincasDrift(bd).actualizar(fincaLocal);
    remoto['fincas']!.single['nombre'] = 'Otro cambio remoto';
    remoto['fincas']!.single['updated_at_ms'] = 3;
    await sync.sincronizar();
    final pendiente = await bd.select(bd.fincas).getSingle();
    expect(pendiente.nombre, 'Cambio pendiente');
    expect(pendiente.estadoSync, 'pendiente');
  });
}
