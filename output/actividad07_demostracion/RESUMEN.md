# Demostración visible de la actividad 07

**Fecha:** 16 de diciembre de 2026. **Cliente:** emulador Android 17. **Servidor:** API ASP.NET Core y PostgreSQL temporales en Windows.

## Pruebas realizadas

1. Con el puerto 5050 sin un servicio escuchando, se registraron `DEMO01` y `DEMO02` en la app y se editó el primero a **Luna Editada**. Ambos aparecieron como pendientes. Se detuvo la aplicación completamente con `am force-stop`, se abrió de nuevo y se verificó que ambos registros y la edición seguían presentes. Capturas: `antes_cerrar.png` y `despues_reabrir.png`.
2. Se iniciaron la API y PostgreSQL temporales, se pulsó Sincronizar en la aplicación y ambos registros aparecieron como sincronizados. Captura: `sincronizados.png`; consulta central: `postgresql.csv`.
3. En Swagger se ejecutó `GET /api/sync/relacional/pull`. Se copió su respuesta a `POST /api/sync/relacional/push` y se pulsó Ejecutar dos veces. Ambas respuestas fueron HTTP 200. La consulta posterior `idempotencia_postgresql.csv` muestra un registro para cada UUID.

El volcado `base_demostracion.sql` conserva el contenido de la base temporal antes de detenerla. `clip_android.mp4` es un clip breve y silencioso del emulador después de sincronizar; no es el video completo de la actividad.

## Pendiente para el video exigido

Se debe grabar un video de máximo tres minutos que muestre de forma conjunta Flutter, la API y la base de datos, incluidos los cuatro escenarios. Las capturas y el clip de esta carpeta no sustituyen esa grabación. El conflicto LWW y el borrado lógico se comprobaron mediante la prueba automatizada Android descrita en `output/actividad07_android_20261216_095652/RESUMEN_EVIDENCIAS.md`, pero no se grabaron en esta demostración visible.
