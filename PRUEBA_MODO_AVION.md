# Prueba de persistencia en teléfono físico

Estado: prueba de persistencia aprobada tras cierre forzado y reapertura en teléfono físico. El usuario registró el animal y abrió el listado manualmente; ADB verificó el estado, capturó las pantallas y ejecutó el cierre y la reapertura.

## Preparación

1. Registrar la fecha, modelo del teléfono, versión de Android y versión de la app. Instalar el APK release firmado. Si Android rechaza la actualización por una firma distinta de la app ya instalada, no desinstalar ni borrar sus datos sin antes respaldarlos; desinstalar elimina sus datos locales.
2. Abrir la aplicación y confirmar que están disponibles una finca y un responsable activo. Si faltan, crearlos desde «Fincas y responsables» antes de comenzar.
3. Preparar capturas sin datos personales reales. Registrar un código único, por ejemplo `PRUEBA-OFFLINE-001`.

## Ejecución y registro

| Paso | Resultado esperado | Resultado observado / captura |
|---|---|---|
| Activar modo avión y comprobar Wi-Fi. | Modo avión activo y Wi-Fi apagado. | Confirmado por ADB antes y después. No se comprobó por separado el estado de datos móviles. |
| Registrar un animal con el código de prueba y guardar. | El animal aparece en el listado. | El usuario informó que lo creó en modo avión; ADB observó el código en el listado y guardó `output/evidencia_modo_avion/01_antes_cierre.png`. |
| Cerrar completamente la app sin desinstalarla ni borrar datos. | La app deja de estar abierta. | Se ejecutó `am force-stop`; `pidof` no devolvió un proceso. |
| Sin desactivar modo avión, abrir la app y consultar el listado. | El registro sigue en el listado. | ADB observó `PRUEBA-OFFLINE-001` después de la reapertura; captura `output/evidencia_modo_avion/02_despues_cierre.png`. No se abrió la ficha de detalle. |
| Cerrar y volver a abrir una segunda vez, aún sin conexión. | Los datos permanecen sin cambios. | No realizado. |

Anotar fecha, dispositivo y versión Android, versión y huella SHA-256 del APK, código utilizado, capturas, resultado (aprobado/fallido), incidencias y nombres de quienes participaron. Guardar capturas del indicador de modo avión, el formulario o guardado, la ficha antes del cierre y la ficha tras la reapertura. Mantener la conectividad desactivada durante toda la secuencia. La captura posterior y los pasos registrados apoyan la evidencia, pero no demuestran por sí solos el cierre completo.

## Datos de ejecución

- Fecha y hora: 22 de diciembre de 2026, alrededor de 01:14 (UTC-4).
- Modelo y Android: 23117RA68G, Android 16.
- Versión/huella del APK: 0.1.0+1 / SHA-256 `9DC7F87D719D3F688E05AE8E04E3A02F46FB4012D9E436832C3F9BA3F6083647` (confirmar que coincide con el archivo instalado).
- Código de prueba: PRUEBA-OFFLINE-001.
- Resultado y observaciones: aprobado para persistencia del registro visible tras un cierre forzado y reapertura. Alta informada por el usuario; modo avión activo y Wi-Fi desactivado comprobados por ADB. No se verificó la ficha ni un segundo reinicio.
- Archivos de capturas: `output/evidencia_modo_avion/01_antes_cierre.png` y `output/evidencia_modo_avion/02_despues_cierre.png`.
