# Evidencias pendientes para la memoria

Versión de referencia: APK release 0.1.0+1, SHA-256 `9DC7F87D719D3F688E05AE8E04E3A02F46FB4012D9E436832C3F9BA3F6083647`, instalado en 23117RA68G, Android 16. No dar por aprobado un caso hasta observarlo en esa versión. Anotar fecha, capturas, resultado y diferencias con lo esperado.

## Matriz para completar en teléfono físico

| Caso | Pasos y resultado esperado | Estado / evidencia |
|---|---|---|
| Alta y consulta | Registrar un animal ficticio; encontrar el código en el listado y abrir su ficha. | El alta de `PRUEBA-OFFLINE-001` fue informada por el usuario; el listado se verificó. Falta capturar la ficha. |
| Edición | Editar un campo del animal de prueba, guardar y comprobar el nuevo valor en la ficha o listado. | Pendiente. Capturas antes y después. |
| Baja | Registrar una baja con responsable y confirmación; comprobar que deja de estar activo y se conserva el historial. Usar solo el animal de prueba. | Pendiente. Capturas de confirmación y resultado. |
| Active Recall | Tras registrar alguna actividad de la jornada, escribir un recuerdo y comparar; mostrar registros y autoevaluación. | Pendiente en versión actual. Capturas antes y después; describir si hay registros. |
| Error controlado | Intentar guardar un formulario con un campo obligatorio vacío o un código duplicado; observar el mensaje y que la app siga operativa. | Pendiente. Captura del mensaje y resultado. |
| Persistencia offline | Con modo avión, guardar, cerrar completamente y reabrir. | Registro visible antes y después en `output/evidencia_modo_avion/`; detalle en `PRUEBA_MODO_AVION.md`. No se verificó la ficha. |
| Permisos | Si se utiliza una funcionalidad que solicite permiso, registrar concesión o rechazo y comportamiento posterior. | Pendiente cuando aplique; no afirmar que se probó una función no utilizada. |

En este teléfono ADB rechazó los toques automatizados. El usuario puede navegar manualmente mientras se guardan las capturas por USB. No borrar datos ni desinstalar para realizar estas comprobaciones.

## Rendimiento

Hay capturas históricas en `output/evidencias_actividad06/`. La imagen `03_devtools_52_79.png` muestra 50 FPS de promedio y varios cuadros lentos en la vista mostrada. Es una evidencia histórica, sin equivaler a una medición de la APK final ni demostrar 60 FPS estables.

Para la medición pendiente: registrar fecha, teléfono, versión/commit, modo de ejecución, configuración, duración y operación; ejecutar la simulación de lotes, desplazarse durante su progreso y guardar capturas o una exportación de Flutter DevTools Performance. Registrar cuadros lentos y promedio observado sin extrapolar más allá de lo medido. Si se usa profile, indicarlo expresamente: no es una medición de la APK release. La simulación usa datos ficticios en memoria, no inserciones masivas reales.

## Documento y entrega

- Elaborar diagrama actualizado de datos y diagrama de capas y flujo de eventos, contrastados con el código.
- Preparar tablas de requisitos, objetivos y trazabilidad hacia pruebas y conclusiones; redactar problema de Tarija, ODS 8 y 9 y referencias APA 7 respaldadas con fuentes.
- Confirmar nombres, institución, fecha, enlace accesible al repositorio y enlace al APK final; los archivos locales no son enlaces públicos.
- Conservar el resultado de firma en `output/verificacion_apk_release.txt`, la matriz y las capturas como anexos. Explicar que la clave es privada y no incluir sus credenciales.
- Guardar una copia segura del almacén de firma y de sus credenciales, separados del repositorio; comprobar el proceso de recuperación.
- Finalizar la versión, registrar el commit y repetir las comprobaciones si cambia el código. Generar el PDF y comprobar que cada integrante lo entregue en Moodle.
