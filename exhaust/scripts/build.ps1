param(
    [switch]$SkipPdf,
    [string]$FreeCadDir = $(if ($env:FREECAD_DIR) { $env:FREECAD_DIR } else { 'C:\Program Files\FreeCAD 26.3' })
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $FreeCadDir 'bin'
$freecadcmd = Join-Path $bin 'freecadcmd.exe'
$python = Join-Path $bin 'python.exe'
$runCopy = Join-Path $Root 'work\check4_run.py'
$statusPath = Join-Path $Root 'work\status4.txt'
$model = Join-Path $Root 'Volga3102_V4.FCStd'
$pdf = Join-Path $Root 'outputs\Volga3102_V4.pdf'

foreach ($p in @($freecadcmd, $python)) {
    if (-not (Test-Path -LiteralPath $p)) { throw "Не найден файл: $p (задайте FREECAD_DIR)" }
}

Push-Location $Root
try {
    $env:VOLGA_ROOT = $Root
    if (Test-Path -LiteralPath $statusPath) { Remove-Item -LiteralPath $statusPath -Force }

    # freecadcmd стабильно запускает .py-скрипты; рабочий файл — work\check4.FCMacro.
    Copy-Item -LiteralPath (Join-Path $Root 'work\check4.FCMacro') -Destination $runCopy -Force
    & $freecadcmd 'work\check4_run.py'
    if ($LASTEXITCODE -ne 0) { throw "freecadcmd завершился с кодом $LASTEXITCODE" }
    if (-not (Test-Path -LiteralPath $statusPath)) { throw 'Не создан work\status4.txt — проверка не выполнилась' }

    $status = (Get-Content -LiteralPath $statusPath -Raw -Encoding utf8).Trim()
    Write-Host $status
    if (-not $status.StartsWith('PASS')) { throw "Валидация модели не прошла: $status" }
    if (-not (Test-Path -LiteralPath $model)) { throw "Не создана модель: $model" }

    if (-not $SkipPdf) {
        & $python 'work\print4.py'
        if ($LASTEXITCODE -ne 0) { throw "Генерация PDF завершилась с кодом $LASTEXITCODE" }
        if (-not (Test-Path -LiteralPath $pdf)) { throw "Не создан PDF: $pdf" }
    }

    $artifacts = @($model)
    if (-not $SkipPdf) { $artifacts += $pdf }
    Get-Item -LiteralPath $artifacts | Select-Object Name, Length, LastWriteTime | Format-Table -AutoSize
    Write-Host 'Сборка V4 завершена.'
} finally {
    Pop-Location
    Remove-Item -LiteralPath $runCopy -Force -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath $Root -Filter '*.FCBak' -File -ErrorAction SilentlyContinue |
        Remove-Item -Force -ErrorAction SilentlyContinue
}