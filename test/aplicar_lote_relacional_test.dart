import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_sanidad_anaderia/data/local/database/base_de_datos.dart';
import 'package:inventario_sanidad_anaderia/data/sync/aplicar_lote_relacional.dart';

void main() {
  test('importa dependencias y revierte un historial incompatible', () async {
    final bd = BaseDeDatos(NativeDatabase.memory());
    addTearDown(bd.close);
    const fecha = 1735776000000;
    final lote = <String, List<Map<String, Object?>>>{
      'fincas': [{'id': 'f', 'nombre': 'Finca', 'municipio': 'Tarija', 'comunidad': null,
        'descripcion': null, 'updated_at_ms': fecha, 'is_deleted': false}],
      'usuarios': [{'id': 'u', 'nombre': 'Ana', 'apellido': 'Perez', 'telefono': null,
        'estado': 'activo', 'rol_general': 'productor', 'updated_at_ms': fecha, 'is_deleted': false}],
      'animales': [{'id': 'a', 'id_finca_actual': 'f', 'id_parto_origen': null,
        'codigo_interno': 'A1', 'nombre': 'Luna', 'arete': null, 'sexo': 'hembra',
        'categoria': 'vaca', 'fecha_nacimiento_ms': null, 'precision_fecha_nacimiento': 'desconocida',
        'updated_at_ms': fecha, 'is_deleted': false}],
      'movimientos_inventario': [{'id': 'm', 'id_animal': 'a', 'id_finca_origen': null,
        'id_finca_destino': 'f', 'id_usuario_responsable': 'u', 'tipo_movimiento': 'altaInicial',
        'fecha_movimiento_ms': fecha, 'observaciones': null, 'updated_at_ms': fecha, 'is_deleted': false}],
    };
    await aplicarLoteRelacional(bd, lote);
    expect((await bd.select(bd.animales).getSingle()).nombre, 'Luna');
    lote['animales']!.single['nombre'] = 'No debe guardarse';
    lote['animales']!.single['updated_at_ms'] = fecha + 1000;
    lote['movimientos_inventario']!.single['tipo_movimiento'] = 'venta';
    lote['movimientos_inventario']!.single['updated_at_ms'] = fecha + 1000;
    await expectLater(aplicarLoteRelacional(bd, lote), throwsA(isA<Exception>()));
    expect((await bd.select(bd.animales).getSingle()).nombre, 'Luna');
  });
}
