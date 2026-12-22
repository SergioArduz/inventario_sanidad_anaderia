# Inventario y sanidad ganadera

## Aislamiento de fincas

Cada sincronización usa una credencial individual y el UUID de la finca en la cabecera `X-Finca-Id`. PostgreSQL comprueba la asignación activa en cada transacción. Los roles `editor`, `productor` y `administrador` pueden escribir fichas y actividades de su finca. El rol `lector` solo descarga. Las fincas, usuarios y asignaciones se provisionan por un canal administrativo fuera de la sincronización. La ruta antigua `/api/sync/animales` y la credencial global `Sync__Token` se retiraron.

1. Una instalación nueva aplica `backend/schema_relacional.sql`. Si ya existe el esquema sin la columna `version`, aplicar primero `backend/migrar_version_animales.sql`.
2. Revisar como administrador las fincas, los usuarios, sus asignaciones y los responsables históricos. Aplicar `psql -v ON_ERROR_STOP=1 -d <base_de_datos> -f backend/migrar_aislamiento_fincas.sql` como propietario del esquema. La migración revierte si hay relaciones entre fincas o responsables sin asignación histórica. Esos casos requieren identificar al propietario del historial antes de activar el aislamiento. Los traslados entre fincas quedan fuera del protocolo de sincronización ordinario.
3. Usar en `ConnectionStrings__Ganado` un usuario PostgreSQL dedicado, sin propiedad sobre las tablas, sin privilegios elevados y miembro del rol `ganado_sync`. Configurar en el servidor `Sync__Credenciales__<uuid_usuario>` con un secreto aleatorio individual de al menos 32 bytes. Entregar al usuario su credencial y el UUID de la finca asignada. Servir la API por HTTPS.
4. Al actualizar, SQLite v8 conserva las fichas, los movimientos, los adjuntos, los conflictos y las ediciones pendientes. La primera sincronización vincula el almacén local a un servidor, una cuenta y una finca autenticados. Si ya contiene varias fincas, el envío se bloquea y todos los registros permanecen disponibles para revisar su pertenencia. Una instalación vinculada no admite cambiar de cuenta o finca sobre el mismo almacén.

En Windows, compilar con `dotnet build backend/Backend.csproj` y ejecutar `pwsh -NoProfile -File backend/test_dos_dispositivos.ps1`. El script prepara PostgreSQL 17 y la API, verifica la resolución desde la interfaz y prueba dos usuarios con dos bases SQLite independientes. Comprueba lecturas, fotos, escrituras cruzadas, reversión de lotes, rol lector, revocación y el alcance por transacción en PostgreSQL.

## Conflictos de edición de animales

Cuando aparece un conflicto, la pantalla permite elegir el origen de cada campo editable. La fecha de nacimiento, su precisión y el parto se eligen juntos. Si los movimientos difieren, se elige un historial completo. El dispositivo archiva ambas fichas y secuencias, conserva el ingreso y las actividades compatibles y anula los movimientos descartados que ya había recibido el servidor. Si la secuencia elegida contradice una actividad, la operación se revierte y el conflicto sigue abierto. La ficha combinada queda pendiente hasta sincronizar con la API.


Aplicación Flutter para registrar el inventario y las actividades sanitarias
del ganado bovino. La capa de datos del Paso 1 utiliza Drift y SQLite para
guardar información localmente.

## Paso 2: MVVM y flujo unidireccional

```text
Vista (lee AnimalesState)
  → AnimalesEvent → AnimalesViewModel.onEvent → RepositorioAnimales
  → Drift / SQLite → Stream de animales → AnimalesState inmutable → Vista
```

`AnimalesViewModel` es un `Notifier` de Riverpod. La vista solo lee el estado
y envía eventos. El repositorio observa las tablas de animales y, al filtrar
activos, movimientos de inventario: una venta o muerte actualiza el listado sin
recargarlo. La baja exige solicitud y confirmación para el mismo animal, junto
con tipo, responsable y fecha; conserva la ficha y su historial. La pantalla
de demostración permite cargar, buscar, seleccionar, registrar un animal ya
existente, editar su ficha y registrar una baja con la fecha actual. Para el
alta y la baja, la finca y el responsable deben existir en la base. Al seleccionar
un animal, el formulario carga sus datos; al editar, se conservan la fecha de
nacimiento y el parto de origen. No es una pantalla final.
El ViewModel coordina efectos de E/S y emite nuevas instantáneas; por ello, la
operación completa es asíncrona y no constituye una función pura matemática.

Antes de una escritura se espera la primera emisión de la consulta; si falla,
no se ejecuta la escritura y se muestra el error. El botón «Cargar o reintentar»
restablece la observación después de un fallo o cierre del flujo. Los eventos de
escritura o confirmación enviados durante otra operación se rechazan con un
mensaje visible. La selección y la baja pendiente se limpian al cambiar el texto
de búsqueda o cuando el animal deja de aparecer en el resultado observado.
La confirmación de baja se verifica nuevamente inmediatamente antes de llamar
al repositorio: si dejó de estar vigente durante la espera, la baja se rechaza.
Los campos del formulario de la demostración envían eventos y se guardan en el
estado inmutable.

La lista contiene copias inmutables `AnimalPresentacion`, pues los modelos de
dominio del Paso 1 son mutables. Se usa `equatable: 2.0.8` para igualdad por
valor sin generación; `copyWith` y las copias defensivas se implementan a mano.
La gestión de estado usa `flutter_riverpod: 3.5.0` con Dart 3.14 y Flutter
del proyecto. `flutter pub get` instala las dependencias; no hay generación
adicional para estos archivos. Para regenerar Drift cuando cambien sus tablas:
`dart run build_runner build --delete-conflicting-outputs`.

Los mensajes de éxito o navegación puntuales pueden incorporarse más adelante
como un efecto inmutable con identificador único en el estado; la vista lo
observa una vez y envía un evento para consumirlo. El ViewModel solo debe
limpiar el efecto si el identificador coincide, para no borrar uno más reciente.
Esta demostración no emite todavía efectos de éxito ni navegación.

Para extender el patrón a `Ordeno`, `AtencionAnimal` y `EventoReproductivo`,
cada módulo puede tener su propio estado, eventos y ViewModel tipados, con
repositorios observables inyectados. Conviene compartir utilidades pequeñas de
errores, pruebas y gestión de suscripciones; las validaciones y eventos de
dominio permanecen en sus módulos correspondientes.

| Requisito | Archivo que lo implementa |
| --- | --- |
| Fuente de verdad e inmutabilidad | `lib/presentation/animales/animales_state.dart`, `animal_presentacion.dart` |
| Vista de solo lectura y eventos | `lib/presentation/animales/animales_demo.dart`, `animales_event.dart` |
| Procesamiento de eventos y estado de confirmación | `lib/presentation/animales/animales_view_model.dart`, `animales_state.dart` |
| Inyección de base y repositorio | `lib/presentation/animales/animales_view_model.dart` |
| Observación reactiva | `lib/domain/repositorios/repositorio_animales.dart`, `lib/data/local/repositorios/repositorio_animales_drift.dart` |
| Pruebas de estado, flujo y Drift | `test/animales_state_test.dart`, `test/animales_view_model_test.dart`, `test/animales_stream_drift_test.dart` |

## Estructura de la capa de datos

```text
lib/
  presentation/animales/
    animal_presentacion.dart           Copias y datos inmutables
    animales_state.dart                 Estado de pantalla y formulario
    animales_event.dart                 Eventos de usuario
    animales_view_model.dart            Notifier y providers inyectables
    animales_demo.dart                  Vista mínima de demostración
  domain/
    models/modelos_ganaderos.dart       Modelos del dominio
    repositorios/                       Contratos y errores de dominio
  data/local/
    database/                           Tablas, conexión y datos de desarrollo
    repositorios/                       Implementaciones con Drift
test/                                   Pruebas de estado, flujo y repositorios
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

## Paso 3: inicio, listado y formulario

### Simulación de procesamiento masivo

Desde «Animales», abre «Simulación de lotes» y pulsa «Simular procesamiento
masivo de lotes». Se generan 3.000 registros y se validan con `compute` en un
isolate en plataformas nativas; 30 registros inválidos se descartan. Los 2.970
válidos se incorporan en bloques a un flujo en memoria, con pausas para observar
el progreso y desplazarse por la lista. Son datos ficticios: no se guardan en
Drift ni modifican el inventario real. Al salir se cierra el flujo y se detiene
la incorporación; el cálculo ya iniciado puede terminar en segundo plano.
La fluidez real debe medirse con Flutter DevTools en el dispositivo de prueba.

Para comprobar los controles, pulsa «Simular timeout de red» y después
«Reintentar»: ambos son operaciones ficticias y no contactan un servidor.
La simulación descarta los registros inválidos y muestra su cantidad. Para
comprobar el ciclo de vida, vuelve atrás mientras avanza el lote o la prueba
de red y revisa la consola. El flujo se cierra al salir; el cálculo de
`compute` ya iniciado puede terminar, pero su resultado no se publica.

La pantalla de animales muestra el contador «Animales encontrados», calculado
con la misma lista observada que se presenta en pantalla. El contador refleja
solo animales activos que coinciden con la búsqueda y cambia automáticamente
cuando Drift emite altas, ediciones o bajas, sin recargar manualmente.

La vista de animales observa `AnimalesState` y envía `CargarAnimales` y
`BuscarAnimales`. Para registrar o editar se abre un formulario con estado y
eventos propios en `formulario_animal_view_model.dart`; este valida los datos y
envía `AgregarAnimal` o `EditarAnimal` al ViewModel existente. Tras el guardado,
la vista consume una sola vez el identificador del efecto antes de volver al
listado. El repositorio mantiene la comprobación transaccional del código único
y la coherencia con los movimientos.

El alta registra un ingreso inicial de un animal que ya se encuentra en la
finca. Requiere una finca y un usuario activo ya registrados; ambos pueden crearse
desde «Fincas y responsables» o desde el formulario. No se insertan datos de
ejemplo automáticamente.
Las fechas de nacimiento se introducen como `dd/MM/aaaa`; si no se conocen,
se deja la fecha vacía. Desde el listado se abre la ficha con un resumen de
movimientos, atenciones, partos y ordeños. La baja por venta o muerte solicita
responsable y confirmación, registra la fecha y hora actuales y conserva el
historial. La selección de parto para registrar nacimientos queda pendiente.
Active Recall se describe en la sección siguiente. No se añadieron dependencias.

## Active Recall: repaso libre de la jornada

La pantalla invita a escribir lo recordado sobre las actividades de hoy. Al
pulsar «Comparar con registros», el ViewModel consulta los repositorios locales
y muestra movimientos, atenciones realizadas y ordeños del día local del
dispositivo, incluidos animales inactivos no eliminados. No presenta atenciones
futuras como realizadas. Después el usuario se autoevalúa: Olvidado, Bien o Fácil.
Si no hay registros en alguna categoría, la pantalla lo indica. El texto y la
autoevaluación solo duran la sesión y nunca modifican los datos guardados.

Flujo: pantalla → eventos → ViewModel → repositorios → estado inmutable → pantalla.
Las consultas se realizan al comparar; antes no se muestran registros. El proceso
funciona sin conexión y no requiere cambios en el esquema de Drift.
