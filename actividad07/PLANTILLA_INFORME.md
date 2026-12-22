# Actividad 07: Ecosistema híbrido offline-first

**Asignatura:** Programación Web I  
**Equipo:** [integrantes]  
**Estudiante:** [nombre y apellido]  
**Docente y fecha:** [completar]  
**Repositorio:** [enlace verificable]  
**Video de demostración:** [enlace público, máximo 3 minutos]

## Entidad elegida y arquitectura

La entidad elegida es **Animal**, que representa la ficha individual del ganado. La aplicación Flutter conserva la información en Drift/SQLite y marca los cambios pendientes. Una Web API ASP.NET Core recibe y entrega fichas mediante PUSH/PULL y guarda la copia central en PostgreSQL. Cada ficha usa un UUID generado localmente y una fecha de actualización intercambiada en milisegundos UTC. El servidor conserva la versión con la marca más reciente.

[Insertar capturas de los modelos Dart y C#, indicando sus archivos.]

## Resultados del laboratorio

| Escenario | Procedimiento y resultado observado | Evidencia |
|---|---|---|
| Supervivencia offline | Prueba automatizada Android: dos altas y una edición persistieron al cerrar y abrir SQLite después de intentar conectar a un puerto sin servidor. Pendiente demostrar con la API apagada y la aplicación cerrada y abierta. | `output/actividad07_android_20261216_095652/resultado_android.txt`; [añadir captura/minuto] |
| Convergencia PUSH/PULL | Prueba automatizada Android: el registro pasó a sincronizado y apareció en la API conectada a PostgreSQL. | `resultado_android.txt`, `animales_postgresql.csv`; [añadir captura/minuto] |
| Idempotencia | Prueba automatizada: dos envíos HTTP idénticos conservaron un único UUID central. Pendiente demostrarlo desde Swagger. | `resultado_android.txt`, `animales_postgresql.csv`; [añadir captura/minuto] |
| Conflicto LWW y borrado | Prueba automatizada: ganó la versión central con fecha mayor; el borrado lógico ocultó la ficha y conservó los movimientos. | `resultado_android.txt`, `animales_postgresql.csv`, `movimientos_postgresql.csv`; [añadir captura/minuto] |

## Alcance y limitaciones

La sincronización abarca animales, fincas, responsables, asignaciones, eventos reproductivos y movimientos. Las atenciones, ordeños y evidencias se validan localmente, pero no se sincronizan entre dispositivos. La baja ganadera por venta o muerte es un movimiento y no equivale al borrado lógico de una ficha. [Completar resultados y limitaciones reales de la demostración.]

## Aporte y reflexión individual

[Cada estudiante debe describir en aproximadamente cinco líneas lo que hizo personalmente y lo que aprendió. No atribuir tareas no realizadas.]
