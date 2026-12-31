<#
.SYNOPSIS
    Copia los catálogos, guiones y audios M4A desde ../guias/ hacia mobile/assets/guias/
    para empaquetarlos 100 % offline en el APK de Android.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$MobileDir = Split-Path -Parent $ScriptDir
$RepoRoot  = Split-Path -Parent $MobileDir
$SourceDir = Join-Path $RepoRoot "guias"
$TargetDir = Join-Path $MobileDir "assets\guias"

$Islands = @(
    "mykonos", "delos", "syros", "paros", "antiparos",
    "naxos", "koufonisia", "milos", "kimolos"
)

Write-Host "=== Sincronización guias -> mobile/assets/guias (100 % offline) ===" -ForegroundColor Cyan

if (-not (Test-Path $SourceDir)) {
    Write-Error "No existe el directorio de origen: $SourceDir"
    exit 1
}

$TotalAudios = 0
$TotalScripts = 0
$TotalAudioBytes = [int64]0

foreach ($Island in $Islands) {
    $CatSrc = Join-Path $SourceDir "catalogo_$Island.json"
    $CatDst = Join-Path $TargetDir "catalogo_$Island.json"
    if (-not (Test-Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }
    Copy-Item -Path $CatSrc -Destination $CatDst -Force

    $TxtSrc = Join-Path $SourceDir "$Island\texto"
    $TxtDst = Join-Path $TargetDir "$Island\texto"
    New-Item -ItemType Directory -Path $TxtDst -Force | Out-Null
    Get-ChildItem -Path $TxtSrc -Filter "*.md" | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $TxtDst $_.Name) -Force
        $TotalScripts++
    }

    $AudSrc = Join-Path $SourceDir "$Island\audio"
    $AudDst = Join-Path $TargetDir "$Island\audio"
    New-Item -ItemType Directory -Path $AudDst -Force | Out-Null
    Get-ChildItem -Path $AudSrc -Filter "*.m4a" | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $AudDst $_.Name) -Force
        $TotalAudios++
        $TotalAudioBytes += $_.Length
    }

    Write-Host ("  [OK] {0,-12}" -f $Island) -ForegroundColor Green
}

$MB = [math]::Round($TotalAudioBytes / 1MB, 2)
Write-Host "`nCompletado: 9 catálogos, $TotalScripts guiones y $TotalAudios audios ($MB MB) listos para empaquetar en el APK." -ForegroundColor Green
exit 0
