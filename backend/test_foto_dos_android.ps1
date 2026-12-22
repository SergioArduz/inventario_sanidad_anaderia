$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$temporal = Join-Path $raiz ('build/pg_foto_dos_' + [guid]::NewGuid().ToString('N'))
$evidencia = Join-Path $raiz ('output/foto_dos_android_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Path $evidencia | Out-Null
$pg = 'C:/Program Files/PostgreSQL/17/bin'
$api = $null
try {
  & "$pg/initdb.exe" -D $temporal -U prueba --auth=trust --encoding=UTF8 --no-locale | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Falló initdb.' }
  & "$pg/pg_ctl.exe" -D $temporal -l (Join-Path $temporal 'server.log') -o '-h 127.0.0.1 -p 55438' -w start
  if ($LASTEXITCODE -ne 0) { throw 'Falló PostgreSQL.' }
  & "$pg/psql.exe" -h 127.0.0.1 -p 55438 -U prueba -d postgres -v ON_ERROR_STOP=1 -f (Join-Path $PSScriptRoot 'schema_relacional.sql')
  if ($LASTEXITCODE -ne 0) { throw 'Falló el esquema.' }
  $env:ConnectionStrings__Ganado = 'Host=127.0.0.1;Port=55438;Database=postgres;Username=prueba'
  $env:Sync__Token = 'token-temporal-exclusivo-para-pruebas-12345'
  $api = Start-Process -FilePath 'C:/Program Files/dotnet/dotnet.exe' -ArgumentList @('Backend.dll','--urls','http://0.0.0.0:5050') -WorkingDirectory (Join-Path $PSScriptRoot 'bin/Debug/net10.0') -WindowStyle Hidden -PassThru
  $listo = $false
  for ($i = 0; $i -lt 40; $i++) {
    if ($api.HasExited) { throw 'La API terminó antes de iniciar.' }
    $tcp = [System.Net.Sockets.TcpClient]::new()
    try { $tcp.Connect('127.0.0.1', 5050); $listo = $true; break } catch { Start-Sleep -Milliseconds 250 } finally { $tcp.Dispose() }
  }
  if (-not $listo) { throw 'La API no inició.' }
  Push-Location $raiz
  try {
    foreach ($caso in @(@('origen','emulator-5554'), @('destino','emulator-5556'))) {
      & 'C:/Users/sergi/flutter/bin/flutter.bat' test --no-pub integration_test/foto_dos_android_test.dart -d $caso[1] "--dart-define=ROL=$($caso[0])" 2>&1 | Tee-Object -FilePath (Join-Path $evidencia "$($caso[0]).txt")
      if ($LASTEXITCODE -ne 0) { throw "Falló la prueba $($caso[0])." }
    }
  } finally { Pop-Location }
  Write-Output "Evidencias guardadas en: $evidencia"
} finally {
  if ($api -and -not $api.HasExited) { Stop-Process -Id $api.Id -Force }
  if (Test-Path -LiteralPath (Join-Path $temporal 'postmaster.pid')) { & "$pg/pg_ctl.exe" -D $temporal -m fast -w stop }
  if (Test-Path -LiteralPath $temporal) {
    if ((Resolve-Path -LiteralPath $temporal).Path -ne $temporal) { throw 'Ruta temporal inesperada.' }
    Remove-Item -LiteralPath $temporal -Recurse -Force
  }
}
