# Actividad 07: laboratorio de animales

La versión actual también intercambia jornadas sanitarias, atenciones, ordeños
y evidencias fotográficas. Las fotografías se envían con su contenido (máximo
5 MiB por archivo); al recibirlas se guardan en el almacenamiento privado de
la aplicación. La sincronización intercambia una instantánea completa y no es
adecuada para grandes volúmenes de imágenes. Ejecutar `backend/schema_relacional.sql`
en la base central existente para crear las tablas adicionales antes de usar
esta versión. La API requiere configurar `Sync__Token` y la misma clave en la
aplicación. En producción se requiere HTTPS.

## Alcance y estado

La entidad elegida es la ficha de animal. Flutter lee y escribe primero en Drift/SQLite; la API ASP.NET Core guarda una copia central en PostgreSQL. Se intercambia el UUID y la fecha de actualización como milisegundos Epoch UTC. El servidor acepta la versión con fecha mayor y devuelve la versión ganadora para cada UUID. El cliente permite sincronizar manualmente y muestra el estado de cada ficha.

**Alcance actual:** se sincronizan fincas, usuarios, asignaciones, animales, eventos reproductivos, movimientos, jornadas, atenciones, ordeños y evidencias. La descarga de una ficha nueva incluye sus dependencias, y los lotes incompatibles con actividades locales se rechazan. La baja por venta o muerte es un movimiento, distinto del borrado lógico de la ficha. La sincronización intercambia una instantánea completa, por lo que no está optimizada para grandes volúmenes.

El informe y el video deben reflejar únicamente los resultados comprobados. Se ha probado el intercambio con dos bases SQLite independientes, API y PostgreSQL temporales; todavía faltan las evidencias en Android y los cuatro escenarios grabados.

## Preparación del servidor (Windows)

1. Crear en PostgreSQL una base vacía de pruebas, por ejemplo `ganado_actividad07`, y ejecutar sobre ella `backend/schema_relacional.sql` desde pgAdmin o psql. Si hay datos en la tabla antigua `Animales`, consultar `backend/migrar_animales_anteriores.sql`: requiere que las fincas y partos referenciados ya existan en el esquema nuevo.
2. Desde PowerShell, entrar a `backend` y configurar la conexión con credenciales locales propias (no subirlas a Git):

```powershell
cd backend
$env:ConnectionStrings__Ganado = 'Host=localhost;Port=5432;Database=ganado_actividad07;Username=TU_USUARIO;Password=TU_CLAVE'
$env:Sync__Token = 'REEMPLAZAR_POR_CLAVE_SECRETA_DE_AL_MENOS_32_BYTES'
dotnet run --urls http://0.0.0.0:5050
```

3. Abrir `http://localhost:5050/swagger` en la computadora. En pgAdmin comprobar la tabla `sync_animales`. Los endpoints `/api` requieren la cabecera `Authorization: Bearer <clave>`. HTTP está pensado solo para una red de laboratorio de confianza; usar HTTPS en producción.
4. La aplicación Android en modo debug admite HTTP para la demostración. En un emulador usar `http://10.0.2.2:5050/api/sync/relacional`; en Windows `http://localhost:5050/api/sync/relacional`. En un teléfono real usar la IP local de la computadora, asegurando que ambos estén en la misma red y que el firewall permita el puerto. El permiso de tráfico HTTP se limita al manifiesto debug. El código del cliente usa `dart:io`, por lo que esta demostración está pensada para plataformas nativas, no Flutter Web.
5. Crear o seleccionar una finca y un responsable en la app antes de registrar animales. La URL se puede editar al pulsar **Sincronizar animales**; por defecto apunta al emulador Android. La dirección dura mientras la pantalla permanece abierta.

## Guion de los cuatro escenarios

1. **Sin conexión.** Detener la API. Registrar dos animales, editar uno y mostrar que figuran como pendientes. Cerrar y abrir la app. Mostrar los dos registros y los datos editados. Capturar pantalla y anotar el resultado real.
2. **PUSH/PULL.** Iniciar la API y pulsar «Sincronizar animales». Mostrar el estado sincronizado en Flutter y consultar `sync_animales` en pgAdmin. Modificar el nombre en la base con un `updated_at_ms` mayor y volver a sincronizar.
3. **Idempotencia.** En Swagger usar GET `/api/sync/relacional/pull`, copiar la respuesta completa y enviarla dos veces a POST `/api/sync/relacional/push`. Consultar por `id` en pgAdmin y verificar que existe una sola fila. Guardar capturas.
4. **LWW y borrado.** Sincronizar, detener la API y editar el nombre en Flutter. En PostgreSQL cambiar el nombre del mismo UUID con un `updated_at_ms` posterior; iniciar la API y sincronizar. Después, marcar `is_deleted = true` con una fecha aún mayor y volver a sincronizar. Registrar ambos resultados.

Ejemplo en pgAdmin, sustituyendo el UUID y comprobando que la marca sea mayor que la del cliente:

```sql
UPDATE sync_animales
SET nombre = 'Nombre desde servidor',
    updated_at_ms = (extract(epoch FROM clock_timestamp()) * 1000)::bigint + 60000
WHERE id = 'UUID-DEL-ANIMAL';

-- Ejecutar después de comprobar el conflicto, con una fecha mayor a la anterior.
UPDATE sync_animales
SET is_deleted = true, updated_at_ms = updated_at_ms + 1000
WHERE id = 'UUID-DEL-ANIMAL';
```

LWW depende de relojes razonablemente sincronizados. Ante un empate de milisegundos, el servidor conserva su versión; si el cliente tiene una versión pendiente distinta con esa misma marca, puede conservarla pendiente y requerir una nueva edición con una marca posterior. Si una llamada falla, no debe darse por aprobada una prueba; revisar conectividad y volver a intentarla.

## Evidencias para el informe

- Carátula, integrantes, asignatura, docente, fecha y enlace público del repositorio.
- Capturas del modelo Dart y del DTO/modelo C#; explicar brevemente la entidad elegida.
- Capturas que respalden cada escenario, con fecha, acción y resultado observado.
- Enlace al video público de máximo tres minutos mostrando API, PostgreSQL y Flutter.
- Aporte individual real de cada estudiante y reflexión técnica propia.
- Anotar qué pruebas quedaron pendientes y las limitaciones indicadas arriba; no presentar como completado lo que no se haya ejecutado.
