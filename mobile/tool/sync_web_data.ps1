<#
.SYNOPSIS
    Sincroniza los 9 JSON de web/data/ hacia mobile/assets/data/ y valida su integridad.
.DESCRIPTION
    Mantiene web/data/ como fuente única de verdad del viaje Grecia 2027.
    Copia los archivos JSON y verifica sintaxis JSON, recuentos esperados y
    coordenadas válidas para la app móvil offline.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$MobileDir = Split-Path -Parent $ScriptDir
$RepoRoot  = Split-Path -Parent $MobileDir
$SourceDir = Join-Path $RepoRoot "web\data"
$TargetDir = Join-Path $MobileDir "assets\data"

$ExpectedFiles = @(
    "viaje_config.json",
    "itinerario.json",
    "islas.json",
    "alojamientos.json",
    "vuelos.json",
    "ferris.json",
    "coches_alquiler.json",
    "monumentos.json",
    "presupuesto.json"
)

Write-Host "=== Sincronización web/data -> mobile/assets/data ===" -ForegroundColor Cyan
Write-Host "Origen : $SourceDir"
Write-Host "Destino: $TargetDir"

if (-not (Test-Path $SourceDir)) {
    Write-Error "No existe el directorio de origen: $SourceDir"
    exit 1
}

if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
}

$Errors = @()
$Warnings = @()

function Test-Coords {
    param(
        [Parameter(Mandatory=$true)] $Coords,
        [Parameter(Mandatory=$true)] [string] $Context
    )
    if ($null -eq $Coords -or $Coords.Count -ne 2) {
        $script:Errors += "Coordenadas inválidas en $Context"
        return
    }
    $lat = [double]$Coords[0]
    $lng = [double]$Coords[1]
    # Rango amplio que cubre España (MAD ~40.48, -3.57) y Grecia (34..42, 19..30)
    if ($lat -lt 34.0 -or $lat -gt 43.0 -or $lng -lt -5.0 -or $lng -gt 31.0) {
        $script:Errors += "Coordenadas fuera de rango esperado [$lat, $lng] en $Context"
    }
}

$Parsed = @{}

foreach ($FileName in $ExpectedFiles) {
    $Src = Join-Path $SourceDir $FileName
    $Dst = Join-Path $TargetDir $FileName

    if (-not (Test-Path $Src)) {
        $Errors += "Falta el archivo obligatorio: $FileName"
        continue
    }

    Copy-Item -Path $Src -Destination $Dst -Force

    try {
        $Raw = Get-Content -Path $Dst -Raw -Encoding UTF8
        $Parsed[$FileName] = $Raw | ConvertFrom-Json
        $SizeKB = [math]::Round((Get-Item $Dst).Length / 1KB, 1)
        Write-Host ("  [OK] {0,-24} ({1,5} KB)" -f $FileName, $SizeKB) -ForegroundColor Green
    }
    catch {
        $Errors += "JSON inválido en $FileName : $($_.Exception.Message)"
    }
}

Write-Host "`n=== Validación de integridad ===" -ForegroundColor Cyan

if ($Parsed.ContainsKey("itinerario.json")) {
    $Days = $Parsed["itinerario.json"]
    Write-Host "  Días en itinerario.json   : $($Days.Count)"
    if ($Days.Count -ne 22) {
        $Errors += "Se esperaban 22 días en itinerario.json y hay $($Days.Count)"
    }
    foreach ($Day in $Days) {
        $DayNum = $Day.day
        if ($Day.mapCenter) {
            Test-Coords -Coords $Day.mapCenter -Context "itinerario Día $DayNum mapCenter"
        } else {
            $Errors += "Día $DayNum sin mapCenter"
        }
        if (-not $Day.waypoints -or $Day.waypoints.Count -eq 0) {
            $Warnings += "Día $DayNum sin waypoints"
        } else {
            foreach ($Wp in $Day.waypoints) {
                Test-Coords -Coords $Wp.coords -Context "Día $DayNum waypoint '$($Wp.name)'"
            }
        }
        if (-not $Day.gmapsUrl) {
            $Warnings += "Día $DayNum sin gmapsUrl"
        }
    }
}

if ($Parsed.ContainsKey("islas.json")) {
    $Islands = $Parsed["islas.json"]
    Write-Host "  Entradas en islas.json    : $($Islands.Count)"
    foreach ($Isl in $Islands) {
        Test-Coords -Coords $Isl.mapCenter -Context "isla '$($Isl.id)' mapCenter"
    }
}

if ($Parsed.ContainsKey("alojamientos.json")) {
    $Accs = $Parsed["alojamientos.json"]
    Write-Host "  Alojamientos              : $($Accs.Count)"
    if ($Accs.Count -ne 7) {
        $Errors += "Se esperaban 7 alojamientos y hay $($Accs.Count)"
    }
    foreach ($Acc in $Accs) {
        Test-Coords -Coords $Acc.coords -Context "alojamiento '$($Acc.id)'"
    }
}

if ($Parsed.ContainsKey("vuelos.json")) {
    $Flights = $Parsed["vuelos.json"]
    Write-Host "  Vuelos                    : $($Flights.Count)"
    foreach ($Fl in $Flights) {
        Test-Coords -Coords $Fl.airports.origin.coords -Context "vuelo '$($Fl.id)' origen"
        Test-Coords -Coords $Fl.airports.dest.coords -Context "vuelo '$($Fl.id)' destino"
        if ($Fl.airports.layover) {
            Test-Coords -Coords $Fl.airports.layover.coords -Context "vuelo '$($Fl.id)' escala"
        }
    }
}

if ($Parsed.ContainsKey("ferris.json")) {
    $Ferries = $Parsed["ferris.json"]
    Write-Host "  Ferris                    : $($Ferries.Count)"
    foreach ($Fe in $Ferries) {
        Test-Coords -Coords $Fe.ports.dep.coords -Context "ferry '$($Fe.id)' salida"
        Test-Coords -Coords $Fe.ports.arr.coords -Context "ferry '$($Fe.id)' llegada"
    }
}

if ($Parsed.ContainsKey("coches_alquiler.json")) {
    $Cars = $Parsed["coches_alquiler.json"]
    Write-Host "  Alquileres de coche       : $($Cars.rentals.Count)"
}

if ($Parsed.ContainsKey("monumentos.json")) {
    $MonGroups = $Parsed["monumentos.json"]
    $TotalSites = 0
    foreach ($Group in $MonGroups) {
        foreach ($Site in $Group.sites) {
            $TotalSites++
            if ($Site.coords) {
                Test-Coords -Coords $Site.coords -Context "monumento '$($Site.name)' ($($Group.island))"
            } else {
                $Warnings += "Monumento '$($Site.name)' ($($Group.island)) sin coords"
            }
        }
    }
    Write-Host "  Grupos monumentos / sitios: $($MonGroups.Count) / $TotalSites"
}

if ($Parsed.ContainsKey("presupuesto.json")) {
    Write-Host "  Presupuesto v2.0          : OK ($($Parsed['presupuesto.json'].resumen.presupuestoBase.totalDosPersonas) base Opción A)"
}

if ($Warnings.Count -gt 0) {
    Write-Host "`nAdvertencias ($($Warnings.Count)):" -ForegroundColor Yellow
    foreach ($W in $Warnings) {
        Write-Host "  [WARN] $W" -ForegroundColor Yellow
    }
}

if ($Errors.Count -gt 0) {
    Write-Host "`nErrores encontrados ($($Errors.Count)):" -ForegroundColor Red
    foreach ($E in $Errors) {
        Write-Host "  [ERR] $E" -ForegroundColor Red
    }
    exit 1
}

Write-Host "`nSincronización y validación completadas sin errores." -ForegroundColor Green
exit 0
