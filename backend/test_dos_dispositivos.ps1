$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$temporal = Join-Path $raiz 'build/pg_test_relacional'
if (Test-Path -LiteralPath $temporal) { throw 'La carpeta temporal ya existe.' }
$pgBin = 'C:/Program Files/PostgreSQL/17/bin'
$api = $null
try {
  & "$pgBin/initdb.exe" -D $temporal -U prueba --auth=trust --encoding=UTF8 --no-locale | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Falló initdb.' }
  & "$pgBin/pg_ctl.exe" -D $temporal -l (Join-Path $temporal 'server.log') -o '-h 127.0.0.1 -p 55438' -w start
  if ($LASTEXITCODE -ne 0) { throw 'Falló PostgreSQL.' }
  & "$pgBin/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres -v ON_ERROR_STOP=1 -f (Join-Path $PSScriptRoot 'schema_relacional.sql')
  if ($LASTEXITCODE -ne 0) { throw 'Falló el esquema.' }
  $env:ConnectionStrings__Ganado = 'Host=127.0.0.1;Port=55438;Database=postgres;Username=prueba'
  $env:Sync__Token = 'token-temporal-exclusivo-para-pruebas-12345'
  $env:SYNC_TEST_TOKEN = $env:Sync__Token
  $env:SYNC_TEST_URL = 'http://127.0.0.1:55439/api/sync/relacional'
  $apiDir = Join-Path $PSScriptRoot 'bin/Debug/net10.0'
  $api = Start-Process -FilePath 'C:/Program Files/dotnet/dotnet.exe' -ArgumentList @('Backend.dll','--urls','http://127.0.0.1:55439') -WorkingDirectory $apiDir -WindowStyle Hidden -PassThru
  $listo = $false
  for ($i = 0; $i -lt 40; $i++) {
    if ($api.HasExited) { throw "La API terminó con código $($api.ExitCode)." }
    $tcp = [System.Net.Sockets.TcpClient]::new()
    try { $tcp.Connect('127.0.0.1', 55439); $listo = $true; break } catch { Start-Sleep -Milliseconds 250 } finally { $tcp.Dispose() }
  }
  if (-not $listo) { throw 'La API no inició.' }
  $sinToken = Invoke-WebRequest -Uri 'http://127.0.0.1:55439/api/sync/relacional/pull' -NoProxy -SkipHttpErrorCheck
  if ($sinToken.StatusCode -ne 401) { throw 'La API aceptó una petición sin credenciales.' }
  $tokenIncorrecto = Invoke-WebRequest -Uri 'http://127.0.0.1:55439/api/sync/relacional/pull' -Headers @{ Authorization = 'Bearer incorrecto' } -NoProxy -SkipHttpErrorCheck
  if ($tokenIncorrecto.StatusCode -ne 401) { throw 'La API aceptó credenciales incorrectas.' }
  $autorizado = Invoke-WebRequest -Uri 'http://127.0.0.1:55439/api/sync/relacional/pull' -Headers @{ Authorization = "Bearer $env:Sync__Token" } -NoProxy
  if ($autorizado.StatusCode -ne 200) { throw 'La API rechazó credenciales válidas.' }
  $swaggerUi = Invoke-WebRequest -Uri 'http://127.0.0.1:55439/swagger/index.html' -NoProxy -TimeoutSec 10
  if ($swaggerUi.StatusCode -ne 200 -or $swaggerUi.Content -notmatch 'Swagger UI') { throw 'La interfaz Swagger no respondió correctamente.' }
  $esquemaApi = Invoke-RestMethod -Uri 'http://127.0.0.1:55439/swagger/v1/swagger.json' -NoProxy -TimeoutSec 10
  if (-not $esquemaApi.paths.'/api/sync/relacional/push'.post -or -not $esquemaApi.paths.'/api/sync/relacional/pull'.get) { throw 'Faltan los endpoints de sincronización en Swagger.' }
  Write-Output 'Swagger UI y especificación OpenAPI: OK.'
  Push-Location $raiz
  try { & 'C:/Users/sergi/flutter/bin/flutter.bat' test --no-pub --concurrency=1 test/sincronizacion_relacional_test.dart test/conflicto_pantalla_postgres_test.dart; if ($LASTEXITCODE -ne 0) { throw 'Falló la prueba entre bases o de la pantalla.' } } finally { Pop-Location }
} finally {
  if ($api -and -not $api.HasExited) { Stop-Process -Id $api.Id -Force }
  if (Test-Path -LiteralPath (Join-Path $temporal 'postmaster.pid')) { & "$pgBin/pg_ctl.exe" -D $temporal -m fast -w stop }
  if (Test-Path -LiteralPath $temporal) {
    if ((Resolve-Path -LiteralPath $temporal).Path -ne $temporal) { throw 'Ruta temporal inesperada.' }
    Remove-Item -LiteralPath $temporal -Recurse -Force
  }
}
