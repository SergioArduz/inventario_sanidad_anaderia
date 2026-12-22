$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$backend = Join-Path $raiz 'backend/bin/Debug/net10.0/Backend.dll'
if (-not (Test-Path -LiteralPath $backend)) { throw 'Compila primero el backend con dotnet build.' }
& 'C:/Program Files/PostgreSQL/17/bin/pg_isready.exe' -h 127.0.0.1 -p 55442 -U video -d ganado_video
if ($LASTEXITCODE -ne 0) { throw 'La base de video no está iniciada. Revisa la guía de preparación.' }
$env:ConnectionStrings__Ganado = 'Host=127.0.0.1;Port=55442;Database=ganado_video;Username=video'
Write-Host 'API iniciando en http://127.0.0.1:5050. Para detenerla, pulsa Ctrl+C.'
& 'C:/Program Files/dotnet/dotnet.exe' $backend --urls http://127.0.0.1:5050
