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
  foreach ($sql in @('migrar_aislamiento_fincas.sql', 'test_fincas_preparar.sql')) {
    & "$pgBin/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres -v ON_ERROR_STOP=1 -f (Join-Path $PSScriptRoot $sql)
    if ($LASTEXITCODE -ne 0) { throw "Falló $sql." }
  }
  $env:ConnectionStrings__Ganado = 'Host=127.0.0.1;Port=55438;Database=postgres;Username=prueba_api'
  $usuarios = @('20000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000002')
  $fincas = @('10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002')
  $env:FINCAS_TEST_URL = 'http://127.0.0.1:55439/api/sync/relacional'
  for ($i = 0; $i -lt 2; $i++) {
    $token = [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
    [Environment]::SetEnvironmentVariable("Sync__Credenciales__$($usuarios[$i])", $token)
    [Environment]::SetEnvironmentVariable("FINCAS_TEST_TOKEN_$i", $token)
  }
  $apiDir = Join-Path $PSScriptRoot 'bin/Debug/net10.0'
  $api = Start-Process -FilePath 'C:/Program Files/dotnet/dotnet.exe' -ArgumentList @('Backend.dll','--urls','http://127.0.0.1:55439') -WorkingDirectory $apiDir -WindowStyle Hidden -PassThru
  $listo = $false
  for ($i = 0; $i -lt 40; $i++) {
    if ($api.HasExited) { throw "La API terminó con código $($api.ExitCode)." }
    $tcp = [System.Net.Sockets.TcpClient]::new()
    try { $tcp.Connect('127.0.0.1', 55439); $listo = $true; break } catch { Start-Sleep -Milliseconds 250 } finally { $tcp.Dispose() }
  }
  if (-not $listo) { throw 'La API no inició.' }
  Push-Location $raiz
  try {
    & flutter test --no-pub test/conflicto_pantalla_postgres_test.dart
    if ($LASTEXITCODE -ne 0) { throw 'Falló la resolución de conflictos de interfaz.' }
    & flutter test --no-pub test/aislamiento_fincas_test.dart
    if ($LASTEXITCODE -ne 0) { throw 'Falló la prueba de aislamiento entre fincas.' }
  } finally { Pop-Location }
  $headers = @{ Authorization = "Bearer $env:FINCAS_TEST_TOKEN_0"; 'X-Finca-Id' = $fincas[0] }
  & "$pgBin/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres -v ON_ERROR_STOP=1 -c "UPDATE sync_asignaciones_finca SET rol_en_finca = 'lector' WHERE id_usuario = '$($usuarios[0])'"
  if ($LASTEXITCODE -ne 0) { throw 'Falló el cambio de permiso.' }
  $lectura = Invoke-WebRequest -Uri "$env:FINCAS_TEST_URL/pull" -Headers $headers -NoProxy
  $escritura = Invoke-WebRequest -Uri "$env:FINCAS_TEST_URL/push" -Headers $headers -Method Post -ContentType 'application/json' -Body '{}' -NoProxy -SkipHttpErrorCheck
  if ($lectura.StatusCode -ne 200 -or $escritura.StatusCode -ne 403) { throw 'El rol lector obtuvo permisos incorrectos.' }
  & "$pgBin/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres -v ON_ERROR_STOP=1 -c "UPDATE sync_asignaciones_finca SET estado = 'inactivo' WHERE id_usuario = '$($usuarios[0])'"
  if ($LASTEXITCODE -ne 0) { throw 'Falló la revocación del permiso.' }
  $revocado = Invoke-WebRequest -Uri "$env:FINCAS_TEST_URL/pull" -Headers $headers -NoProxy -SkipHttpErrorCheck
  if ($revocado.StatusCode -ne 403) { throw 'La sesión conservó acceso a una finca revocada.' }
  Write-Output 'Aislamiento RLS, rol lector y revocación: OK.'
} finally {
  if ($api -and -not $api.HasExited) { Stop-Process -Id $api.Id -Force }
  if (Test-Path -LiteralPath (Join-Path $temporal 'postmaster.pid')) { & "$pgBin/pg_ctl.exe" -D $temporal -m fast -w stop }
  if (Test-Path -LiteralPath $temporal) {
    if ((Resolve-Path -LiteralPath $temporal).Path -ne $temporal) { throw 'Ruta temporal inesperada.' }
    Remove-Item -LiteralPath $temporal -Recurse -Force
  }
}
