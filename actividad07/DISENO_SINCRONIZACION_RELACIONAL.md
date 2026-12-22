# Diseño pendiente: sincronización relacional de animales

Este documento describe trabajo pendiente. La sincronización implementada actualmente no incorpora animales desconocidos ni sus dependencias en otro dispositivo.

## Alcance de datos

Las fichas se relacionan con fincas y, en algunos casos, con un parto de origen. Los movimientos apuntan a animales, fincas y responsables; las asignaciones vinculan fincas y usuarios. Además existe una dependencia circular: `animales.id_parto_origen` apunta a `eventos_reproductivos`, mientras que `eventos_reproductivos.id_hembra` apunta a `animales`. Un lote que incluya nacimientos debe tratar el ciclo con claves foráneas diferidas o inserciones en etapas dentro de una misma transacción; nunca debe mostrar una ficha incompleta a la interfaz.

Los registros locales de atenciones, ordeños y evidencias pueden depender también del historial de un animal. Antes de aceptar un cambio remoto de movimientos, la aplicación debe comprobar las reglas vigentes y detectar contradicciones con esos datos. Un conflicto de historial no se debe resolver silenciosamente con LWW por fila.

## Cambios necesarios

1. Diseñar la representación central de fincas, usuarios, asignaciones, animales, movimientos y eventos de parto, con UUID, marcas UTC y eliminaciones lógicas. Mantener las lápidas para que los clientes desconectados reciban los borrados.
2. Migrar la base Drift existente sin pérdida: conservar las fechas en microsegundos o convertirlas mediante una migración explícita y comprobada; añadir la distinción entre inserción, actualización y eliminación pendientes, con un identificador remoto compatible con el UUID global. Probar la actualización de una base versión 1 con datos reales representativos, no solo la creación de una base vacía.
3. Preparar lotes transaccionales con las dependencias necesarias. La red debe operar fuera de las transacciones SQLite. El servidor debe validar relaciones y reglas, aplicar idempotencia por UUID y devolver la versión ganadora por registro.
4. Aplicar el lote remoto completo en una transacción local, en orden de dependencias y contemplando el ciclo animal-parto. Validar código único, integridad referencial, movimientos y actividades relacionadas. Ante un conflicto de negocio, conservar el estado anterior y notificarlo.
5. Confirmar una escritura local solamente si la versión local sigue siendo la misma que se envió. Si se editó durante la petición, conservar el nuevo cambio como pendiente.
6. Usar un cursor de cambios emitido por el servidor, no una fecha del reloj del cliente. El cursor solo avanza tras aplicar el lote de manera satisfactoria; debe permitir paginación estable y contemplar lápidas.

## Validación pendiente

- Migrar una base existente y verificar sus relaciones y fechas.
- Crear finca, responsable, asignación, animal y movimiento sin conexión en A; sincronizar; descargar y editar en B.
- Repetir con un nacimiento y su parto de origen.
- Reintentar una petición ya aceptada y comprobar que no duplica datos.
- Editar un registro durante el envío y comprobar que el cambio nuevo permanece pendiente.
- Crear movimientos incompatibles en dos dispositivos y comprobar que se señala el conflicto sin corromper el historial.
- Probar eliminación lógica, reintento, interrupción durante aplicación y recuperación tras reiniciar.
- Ejecutar los cuatro escenarios de la actividad con la API y PostgreSQL reales; actualmente no están validados de extremo a extremo.
