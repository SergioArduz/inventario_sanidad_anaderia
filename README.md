# Inventario y sanidad ganadera

Aplicación Flutter para registrar el inventario y las actividades sanitarias
del ganado bovino. La capa de datos del Paso 1 utiliza Drift y SQLite para
guardar información localmente.

## Estructura de la capa de datos

```text
lib/
  domain/
    models/modelos_ganaderos.dart       Modelos del dominio
    repositorios/                       Contratos y errores de dominio
  data/local/
    database/                           Tablas, conexión y datos de desarrollo
    repositorios/                       Implementaciones con Drift
test/                                   Pruebas de repositorios y persistencia
```

`base_de_datos.g.dart` contiene el código generado por Drift a partir de las
tablas. Los modelos conservan los nombres, tipos y mutabilidad de las clases
del documento de contexto. Drift usa esas clases para representar las filas.

## Esquema y decisiones de persistencia

El esquema local, versión 1, contiene las tablas de fincas, usuarios,
asignaciones a fincas, animales, movimientos de inventario, jornadas
sanitarias, atenciones individuales, eventos reproductivos, ordeños y
evidencias fotográficas. Las claves primarias y foráneas se almacenan como
texto y los repositorios generan UUID para los registros que crean.

`BaseDeDatos.local()` abre `inventario_ganadero.sqlite` en el directorio de
documentos de la aplicación en plataformas nativas. Las consultas se ejecutan
en un isolate de fondo y SQLite activa las claves foráneas en cada apertura.
En esta etapa se ha probado la conexión nativa por archivo en Windows; la
apertura mediante `BaseDeDatos.local()` en Android está pendiente de prueba.

Cada tabla tiene `estadoSync`, `fechaActualizacion`, `versionServidor`
y `fechaEliminacion`. El estado inicial es `pendiente`; las fechas de
actualización y eliminación se representan como instantes UTC en
microsegundos. Las fechas de las actividades se almacenan como texto ISO
8601. El código interno del animal es único, los litros deben ser mayores
que cero y cada evidencia corresponde a un animal o a una atención.

Las consultas de los repositorios excluyen las eliminaciones lógicas. La baja
por venta o muerte se registra como movimiento y conserva la ficha del animal.
La sincronización remota y el cifrado de la base están pendientes.

## Reglas de inventario y sanidad

- `registrarExistente` incorpora un animal que ya estaba en la finca con
  un movimiento `altaInicial` fechado al registrarlo en la aplicación.
- La finca y presencia anteriores al primer ingreso son desconocidas: no se
  aceptan actividades de ese período, aunque se conozca la fecha de nacimiento.
  Si existe información comprobable, puede corregirse explícitamente la fecha
  del ingreso inicial y validar el historial resultante. No se infiere una
  estancia en la finca ni se modifica el historial de forma automática.
- `registrarIngreso` admite `altaInicial`, `compra` y `nacimiento`.
  Para nacimiento se exige un parto registrado en la finca de ingreso y una
  fecha de nacimiento que coincida con ese parto. La ficha y su primer
  movimiento se guardan en una transacción.
- Al editar un animal se verifica la coherencia de la fecha de nacimiento y
  el parto de origen con el ingreso y los movimientos vigentes. La búsqueda
  permite filtrar por código, nombre o arete; `listar(soloActivos: true)`
  excluye animales con una venta o muerte vigente.
- Un traslado actualiza el movimiento y la finca actual del animal en la
  misma transacción. Las observaciones pueden editarse en cualquier movimiento
  vigente. `corregirConjunto` corrige varios movimientos del mismo animal
  en una transacción junto con las correcciones explícitas de jornadas,
  atenciones, eventos reproductivos y ordeños. Valida la secuencia completa y
  la finca de las actividades; si existe una contradicción, revierte todo.
  Las jornadas compartidas se comprueban contra el historial de todos sus
  participantes. Una baja debe ser posterior a todos los traslados
  vigentes. La anulación de un ingreso marca también la ficha
  como eliminada y exige que no existan movimientos posteriores ni registros
  asociados vigentes.
- Las atenciones realizadas se filtran por `fechaRealizacion` y las
  pendientes por `fechaProximaIndicada`. Los límites son inclusivos y las
  pendientes sin fecha aparecen cuando se consultan sin rango.
- Las actividades se validan contra la finca y el período activo en su fecha:
  se aplica el movimiento ocurrido en ese instante; una venta o muerte marca
  al animal como inactivo desde ese momento. Para una atención sin fecha de
  realización se usa la fecha de su jornada. Los traslados y bajas deben ser
  estrictamente posteriores al movimiento anterior.
- Las evidencias, vinculadas al animal o a una atención, requieren que el
  animal esté activo al momento de la captura. No almacenan una finca propia.
  Las correcciones y anulaciones de movimientos también revisan las evidencias.
  Las jornadas sin atenciones todavía no tienen un animal que validar.
- Se aceptan fechas pasadas para traslados y bajas, siempre que sean posteriores
  al último movimiento vigente y no contradigan actividades ya registradas.
  Para modificar movimientos anteriores se usa la corrección coordinada; la
  inserción de un traslado entre movimientos existentes no está implementada.
- `detectarFechasEmpatadas()` devuelve movimientos vigentes del mismo animal
  con la misma fecha y hora. Los empates existentes requieren revisión y
  corrección explícita; no se les asigna un orden automático.
- Los repositorios exponen errores de dominio mediante `ErrorRepositorio`.

## Datos de desarrollo

`cargarDatosDesarrollo(baseDeDatos)`, en
`lib/data/local/database/datos_desarrollo.dart`, inserta una finca, un
usuario, un animal y su ingreso de ejemplo. Se llama explícitamente, solo
está habilitada en modo debug y utiliza identificadores fijos para evitar
duplicados. La función comprueba los datos y realiza la inserción en una
transacción.

## Dependencias y comandos

El proyecto usa Flutter 3.50.1 y Dart 3.14.0. Las versiones fijadas son
Drift 2.35.4, drift_flutter 0.3.1, drift_dev 2.35.3, build_runner 2.17.1
y uuid 4.6.0.

Desde la carpeta del proyecto:

```sh
flutter pub get
dart run build_runner build
flutter analyze
flutter test
```

## Resultado de las comprobaciones

La última ejecución comunicada por el usuario aprobó **36 pruebas**, antes de
los cambios más recientes. Las nuevas pruebas requieren ejecución. Las pruebas
de repositorios usan SQLite en memoria.
La prueba `test/persistencia_y_correcciones_test.dart` también crea una base
en un archivo temporal, registra un animal y sus movimientos, cierra y
reabre la conexión y verifica los datos, las relaciones y las claves foráneas.
Esta prueba pasó en Windows con el SQLite del sistema, en un entorno aislado.
La cobertura de todos los casos de actualización y error de todos los
repositorios aún no es exhaustiva.

Existe una prueba de integración para Android en
`integration_test/persistencia_android_test.dart`. Usa un archivo temporal
propio, cierra y vuelve a abrir la base y verifica el animal, su movimiento
y las claves foráneas. Para ejecutarla se requiere Android SDK, Platform
Tools y un dispositivo conectado con depuración USB o un emulador:

```sh
flutter devices
flutter test integration_test/persistencia_android_test.dart -d ID_DISPOSITIVO
```

La prueba Android está preparada, pero todavía no se ha ejecutado.

`corregirConjunto` permite enviar los movimientos y las actividades que se
deben corregir para que conserven fechas y fincas coherentes. No altera
actividades automáticamente: si alguna queda incompatible, la operación se
revierte. Se pueden corregir atenciones de otros participantes de una jornada
compartida; sus historiales también se validan. `eliminar` admite correcciones
de movimientos posteriores y actividades en la misma transacción al anular
un traslado, venta o muerte. La anulación del ingreso conserva la protección
existente: requiere que no queden movimientos ni registros asociados activos.

Para comprobar el comportamiento en Android una vez que el CRUD esté
conectado a la aplicación:

1. Registrar un animal con un código reconocible.
2. Cerrar la aplicación por completo y volver a abrirla sin conexión.
3. Buscar el código y comprobar la ficha y su movimiento inicial.

No se debe desinstalar la aplicación ni borrar sus datos entre los pasos.
