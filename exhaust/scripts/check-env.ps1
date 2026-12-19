param(
    [string]$FreeCadDir = $(if ($env:FREECAD_DIR) { $env:FREECAD_DIR } else { 'C:\Program Files\FreeCAD 26.3' })
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $FreeCadDir 'bin'
$freecadcmd = Join-Path $bin 'freecadcmd.exe'
$python = Join-Path $bin 'python.exe'

Write-Host "Project: $Root"
foreach ($p in @($freecadcmd, $python)) {
    if (-not (Test-Path -LiteralPath $p)) { throw "Не найден файл: $p (задайте FREECAD_DIR)" }
}

Write-Host ("FreeCAD: " + (& $freecadcmd --version 2>&1 | Select-Object -First 1))
& $python -c "import sys; print('Python:', sys.version.split()[0])"
& $python -c "import PySide6; print('PySide6:', PySide6.__version__)"

if (Get-Command git -ErrorAction SilentlyContinue) {
    Write-Host ("Git: " + (git --version))
    git -C $Root status --short --branch
} else {
    Write-Warning 'git не найден в PATH'
}

$required = @(
    'Volga3102_V4.FCStd',
    'Volga_V4.FCMacro',
    'work\check4.FCMacro',
    'work\print4.py',
    'reference\Volga3102_V3.FCStd',
    'reference\Volga_V3.FCMacro'
)
$missing = @($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root $_)) })
if ($missing.Count) { throw ('Отсутствуют файлы проекта: ' + ($missing -join ', ')) }

Write-Host 'Окружение готово: FreeCAD, Qt/PySide6 и файлы проекта на месте.'