# Evidencias automatizadas: actividad 07

**Fecha de ejecución:** 16 de diciembre de 2026.  
**Cliente:** emulador Android 17 (API 37), `emulator-5554`.  
**Servidor:** API ASP.NET Core y PostgreSQL temporales en Windows.  
**Resultado:** la prueba de integración terminó con `All tests passed!`.

| Escenario | Comprobación automatizada | Resultado |
|---|---|---|
| Persistencia sin conexión | Se registraron dos animales y se editó uno. La prueba intentó sincronizar contra un puerto sin servidor, cerró y reabrió SQLite y comprobó los registros y el estado pendiente. | Pasó. La API principal permanecía iniciada: se simuló la indisponibilidad usando otro puerto. Se reabrió la base, no la aplicación completa. |
| Convergencia | El emulador sincronizó con la API real, comprobó el estado sincronizado y consultó el animal mediante la API conectada a PostgreSQL. | Pasó. La exportación SQL contiene dos fichas y dos movimientos iniciales. |
| Idempotencia | Se envió dos veces por HTTP el mismo lote devuelto por la API y se verificó que había un solo registro con el UUID elegido. | Pasó. Los envíos se hicieron desde la prueba, no desde Swagger. |
| LWW y borrado | Se editó localmente un nombre, luego se envió al servidor una versión con fecha mayor. Tras sincronizar, ganó el nombre central. Después se marcó esa ficha como eliminada en el servidor y se comprobó que dejara de aparecer localmente sin borrar los movimientos. | Pasó. El CSV central muestra `Versión central ganadora` y `is_deleted = t`. |

## Archivos

- `resultado_android.txt`: salida de Flutter con los cuatro resultados.
- `animales_postgresql.csv`: consulta de los animales centrales antes de apagar la base temporal.
- `movimientos_postgresql.csv`: consulta de los movimientos centrales.
- La prueba reproducible está en `integration_test/actividad07_android_test.dart`; `backend/test_actividad07_android.ps1` crea y elimina los servicios temporales.

## Para completar la entrega

La actividad solicita un video de máximo tres minutos mostrando la API, la base Windows y Flutter, además de la prueba desde Swagger. Estos archivos son evidencia automatizada complementaria: **no incluyen video ni capturas de la interfaz**. Para cubrir literalmente los pasos, grabar una demostración con la API apagada, cerrar y abrir la app completa, reenviar el JSON desde Swagger y mostrar pgAdmin/SSMS. Completar la carátula, los enlaces y el aporte individual con datos reales.
