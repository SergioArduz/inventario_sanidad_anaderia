$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$temporal = Join-Path $raiz ('build/pg_actividad07_android_' + [guid]::NewGuid().ToString('N'))
$evidencia = Join-Path $raiz ('output/actividad07_android_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
if (Test-Path -LiteralPath $temporal) { throw 'La carpeta temporal de PostgreSQL ya existe.' }
New-Item -ItemType Directory -Path $evidencia | Out-Null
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
  $apiDir = Join-Path $PSScriptRoot 'bin/Debug/net10.0'
  $api = Start-Process -FilePath 'C:/Program Files/dotnet/dotnet.exe' -ArgumentList @('Backend.dll','--urls','http://0.0.0.0:5050') -WorkingDirectory $apiDir -WindowStyle Hidden -PassThru
  $listo = $false
  for ($i = 0; $i -lt 40; $i++) {
    if ($api.HasExited) { throw "La API terminó con código $($api.ExitCode)." }
    $tcp = [System.Net.Sockets.TcpClient]::new()
    try { $tcp.Connect('127.0.0.1', 5050); $listo = $true; break } catch { Start-Sleep -Milliseconds 250 } finally { $tcp.Dispose() }
  }
  if (-not $listo) { throw 'La API no inició.' }
  Push-Location $raiz
  try {
    & 'C:/Users/sergi/flutter/bin/flutter.bat' test --no-pub integration_test/actividad07_android_test.dart -d emulator-5554 2>&1 | Tee-Object -FilePath (Join-Path $evidencia 'resultado_android.txt')
    $codigo = $LASTEXITCODE
  } finally { Pop-Location }
  & "$pgBin/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres --csv -c 'SELECT id,codigo_interno,nombre,is_deleted,updated_at_ms FROM sync_animales ORDER BY codigo_interno' | Set-Content -Encoding utf8 (Join-Path $evidencia 'animales_postgresql.csv')
  & "$pgBin/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres --csv -c 'SELECT id_animal,tipo_movimiento FROM sync_movimientos_inventario ORDER BY id_animal' | Set-Content -Encoding utf8 (Join-Path $evidencia 'movimientos_postgresql.csv')
  Write-Output "Evidencias guardadas en: $evidencia"
  if ($codigo -ne 0) { throw "La prueba Android falló (código $codigo)." }
} finally {
  if ($api -and -not $api.HasExited) { Stop-Process -Id $api.Id -Force }
  if (Test-Path -LiteralPath (Join-Path $temporal 'postmaster.pid')) { & "$pgBin/pg_ctl.exe" -D $temporal -m fast -w stop }
  if (Test-Path -LiteralPath $temporal) {
    if ((Resolve-Path -LiteralPath $temporal).Path -ne $temporal) { throw 'Ruta temporal inesperada.' }
    Remove-Item -LiteralPath $temporal -Recurse -Force
  }
}
