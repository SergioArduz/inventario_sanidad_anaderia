# Matriz de evidencias para la memoria

Versión revisada: commit base `f16c0dec197ce616fa92b36d7734e45c9e637eff` con modificaciones locales de las pruebas y correcciones de análisis aún sin commit. Los resultados históricos no acreditan por sí solos esta versión.

## Ejecución actual

Tras corregir la preparación de la base antigua y aislar los servicios de plataforma en las pruebas de interfaz, `flutter test --reporter expanded` terminó con 96 pruebas aprobadas y 3 omitidas; la salida completa está en `output/pruebas_version_actual.txt`. Las tres omitidas aprobaron por separado con PostgreSQL y API temporales: dos variantes de resolución de conflictos y aislamiento entre fincas. El script también aprobó la prueba de migración y las comprobaciones de RLS, rol lector y revocación; resumen manual en `output/resumen_postgresql_actual.md`. `flutter analyze` terminó sin observaciones; salida en `output/analisis_version_actual.txt`.

La advertencia de Drift aparece al crear varias instancias de la clase de base en un mismo proceso. El código de Drift cuenta instancias por tipo; no verifica si comparten ejecutor. En los escenarios examinados cada dispositivo simulado usa `NativeDatabase.memory()` por separado, por lo que la advertencia no demuestra que compartan la base. No se desactivó globalmente. La prueba física de persistencia de la APK release se documenta más abajo.

| Caso | Resultado esperado | Evidencia disponible | Estado para entrega |
|---|---|---|---|
| Alta, consulta, edición y baja | Los cambios aparecen y se conserva el historial correspondiente. | Capturas en `../output/informe_tmp/capturas/` y registros de pruebas en `../work/clean-arch-animales-paso-3/`. | Repetir sobre la versión final; registrar resultado y capturas para cada operación. |
| Active Recall | El usuario recuerda y compara con los registros del día. | Capturas `repaso_oculto.png` y `repaso_revelado.png` en `../output/informe_tmp/capturas/`. | Verificar versión final y documentar resultado. |
| Offline y reapertura | Con modo avión activo, crear un registro, cerrar completamente la app, reabrir y encontrarlo. | En teléfono 23117RA68G, Android 16, el usuario registró `PRUEBA-OFFLINE-001`; se observó antes y después de cierre forzado y reapertura, con modo avión activo y Wi-Fi desactivado. Capturas en `output/evidencia_modo_avion/` y detalles en `PRUEBA_MODO_AVION.md`. | Aprobado para el registro en listado tras un cierre. Pendientes la ficha de detalle, un segundo reinicio opcional y la comprobación separada de datos móviles. |
| Procesamiento y errores | Progreso visible y error controlado; interfaz responde. | `output/evidencias_actividad06/`: capturas históricas de progreso, timeout y DevTools. La captura `03_devtools_52_79.png` muestra 50 FPS de promedio y cuadros lentos en el segmento mostrado. | Medir la versión actual y documentar dispositivo, modo, duración y análisis; no afirmar 60 FPS estables. Los lotes simulados no son datos reales. |
| Arquitectura y modelo | Diagrama consistente con implementación final. | `README.md`, código en `lib/` y `output/informe_actividad07_tmp/modelo_relacional.png`. | Revisar vigencia, completar diagrama de capas y flujo de eventos. |
| Compilación firmada | APK release instalable con firma propia. | `build/app/outputs/flutter-apk/app-release.apk`, versión 0.1.0+1; firma v2 validada y huella registradas en `output/verificacion_apk_release.txt`. Instalado y abierto en teléfono físico; archivos R8 en `build/app/outputs/mapping/release/`. | Crear enlace accesible al APK y completar pruebas de funcionamiento. `android/key.properties` y `android/release-keystore.jks` están ignorados por Git; respaldarlos de forma segura fuera del repositorio. No incluir claves ni contraseñas en el informe. |
| Pruebas automáticas | Análisis y pruebas actuales aprobados. | `output/pruebas_version_actual.txt`: 96 aprobadas y 3 omitidas; las tres omitidas aprobaron por separado según `output/resumen_postgresql_actual.md`. Análisis sin observaciones. | Repetir cuando se cierre la versión definitiva y conservar evidencia de esa ejecución. |

## Ficha para cada prueba manual

- Fecha y versión/commit:
- Dispositivo, modelo, Android y tipo de compilación:
- Condiciones iniciales y conectividad:
- Pasos realizados:
- Resultado esperado:
- Resultado observado y estado (aprobado/fallido):
- Archivos de evidencia y observaciones:

## Secuencia sugerida en teléfono físico

1. Instalar el APK release verificado y registrar modelo y versión Android.
2. Activar modo avión; capturar el indicador y crear un animal con un identificador reconocible.
3. Cerrar completamente la aplicación sin borrar sus datos. Reabrir y capturar la ficha recuperada.
4. Consultar, editar y registrar una baja; capturar cada resultado y un error controlado.
5. Demostrar Active Recall y guardar capturas antes y después de comparar.
6. Medir el procesamiento con DevTools en el dispositivo, anotar el modo de ejecución y conservar capturas y datos suficientes para interpretar estabilidad y cuadros.

No marcar una prueba como aprobada hasta realizarla; registrar también los fallos y las limitaciones.
