# Pruebas con PostgreSQL temporal

Ejecución observada: 22 de diciembre de 2026, hora local UTC-4. Base: commit `f16c0dec197ce616fa92b36d7734e45c9e637eff` con cambios locales. Este archivo es un resumen manual, no una transcripción completa.

- `dotnet build backend/Backend.csproj --no-restore`: compilación correcta, cero advertencias y errores.
- `backend/test_dos_dispositivos.ps1`: código de salida 0. PostgreSQL 17 y API temporales; esquema y datos de prueba preparados.
- `conflicto_pantalla_postgres_test.dart`: dos pruebas aprobadas, historial remoto y local.
- `aislamiento_fincas_test.dart`: dos pruebas aprobadas, migración y aislamiento entre fincas.
- Comprobaciones adicionales de aislamiento RLS, rol lector y revocación: correctas. PostgreSQL temporal detenido y carpeta temporal eliminada.
- Drift mostró advertencias de múltiples instancias; las bases examinadas de estas pruebas usan ejecutores `NativeDatabase.memory()` separados.

Un intento anterior, registrado en `pruebas_postgresql_actual.txt`, se bloqueó al capturar la salida con `Tee-Object`. Se detuvo el servidor temporal, el intento falló al cargar el esquema y se repitió directamente con el resultado anterior.
