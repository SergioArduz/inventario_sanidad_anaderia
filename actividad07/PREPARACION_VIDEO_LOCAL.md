# Entorno local para grabar la actividad 07

Se preparó una instancia PostgreSQL independiente de la instalación que usa el puerto 5432. Está limitada a `127.0.0.1` y usa autenticación de confianza para pruebas locales. No usar esta instancia para datos reales ni exponerla a la red.

## Datos de la instancia de prueba

- Servidor: `127.0.0.1`
- Puerto: `55442`
- Base: `ganado_video`
- Usuario: `video`
- Contraseña: no requiere contraseña en esta instancia temporal local.
- Datos: carpeta `build/actividad07_video_pg` dentro del proyecto. `flutter clean` puede borrar `build`, así que no ejecutarlo mientras se utilice esta base.

Para conectarla en pgAdmin, agregar un servidor nuevo y rellenar esos datos en la pestaña Connection; la base de mantenimiento es `ganado_video`. La contraseña maestra de pgAdmin, si la solicita, es independiente y debe introducirla el usuario.

## API

La API debe permanecer apagada para grabar la primera prueba offline. Para iniciarla después, abrir PowerShell en la carpeta raíz del proyecto Flutter y ejecutar:

```powershell
& '.\actividad07\iniciar_api_video.ps1'
```

Si PowerShell bloquea la ejecución de scripts, usar para esa ejecución:

```powershell
powershell -ExecutionPolicy Bypass -File '.\actividad07\iniciar_api_video.ps1'
```

El proceso queda en la terminal; `Ctrl+C` lo detiene. Swagger está en `http://localhost:5050/swagger` mientras está en ejecución. La app del emulador usa `http://10.0.2.2:5050/api/sync/relacional`.

## Encender y apagar la base después

Desde la raíz del proyecto Flutter:

```powershell
& 'C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe' -D '.\build\actividad07_video_pg' -l '.\build\actividad07_video_pg\server.log' -o '-h 127.0.0.1 -p 55442' -w start
```

Para detenerla al terminar:

```powershell
& 'C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe' -D '.\build\actividad07_video_pg' -m fast -w stop
```

La app del emulador puede contener animales de demostraciones anteriores. Usar códigos nuevos y mostrar claramente los dos registros creados durante la grabación. La primera sincronización enviará también los registros anteriores que aún estén en esa base local.
