# Inventario y sanidad ganadera

## Base de datos local

El esquema v1 utiliza Drift 2.35.4 y SQLite. En Android,
`BaseDeDatos.local()` guarda `inventario_ganadero.sqlite` en el directorio
privado de documentos de la aplicación. Drift ejecuta las consultas nativas
en un isolate de fondo. SQLite verifica las claves foráneas en cada apertura.

Las diez tablas representan fincas, usuarios, asignaciones de usuarios a
fincas, animales, movimientos de inventario, jornadas sanitarias, atenciones
individuales, eventos reproductivos, ordeños y evidencias fotográficas.
Los identificadores UUID se almacenan como texto. El código interno del
animal es único en toda la base, una evidencia debe pertenecer a un animal
o a una atención y el volumen de ordeño debe ser mayor que cero.

Cada tabla conserva `estadoSync`, `fechaActualizacion`,
`versionServidor` y `fechaEliminacion`. Las marcas de actualización y
eliminación son instantes UTC almacenados en microsegundos desde el inicio
de la época Unix. Las fechas ganaderas se guardan como texto ISO 8601.
La relación entre cada animal y sus movimientos permite conservar la ficha
cuando se registra una venta o muerte.

```text
lib/
  domain/models/modelos_ganaderos.dart       # Clases Dart del documento
  data/local/database/
    tablas_ganaderas.dart                    # Tablas y restricciones
    base_de_datos.dart                       # Conexión local y esquema v1
    base_de_datos.g.dart                     # Código generado
```

Las clases de dominio conservan los nombres, tipos, campos opcionales y
mutabilidad del documento. Drift lee las filas directamente en esas clases.

## Alta inicial y consulta sanitaria

- `RepositorioAnimales.registrarExistente` guarda la ficha y el movimiento
  `altaInicial` en una transacción. La fecha del movimiento es la de
  incorporación al inventario digital.
- `RepositorioAtenciones.listarRealizadas` filtra por `fechaRealizacion`.
  `listarPendientes` consulta las atenciones en estado `pendiente` y filtra
  por `fechaProximaIndicada`. Los límites son inclusivos. Las pendientes sin
  fecha aparecen en el listado general y al consultar pendientes sin rango.

## Generación y análisis

Con Flutter 3.50.1 y Dart 3.14.0, desde esta carpeta:

```sh
flutter pub get
dart run build_runner build
flutter analyze
flutter test test/repositorios_reglas_inventario_test.dart
```

## Comprobación de persistencia en Android

Una vez conectado el CRUD a la app, registra un animal de prueba con un código
fácil de reconocer. Detén la app por completo y vuelve a abrirla sin conexión,
sin desinstalarla ni borrar sus datos. Busca el código y comprueba que siguen
presentes la ficha y su movimiento inicial.
