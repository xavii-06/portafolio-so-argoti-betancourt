# =============================================================================
#  lanzador_tareas.ps1 · Deber 8 · Sistemas Operativos · EPN
# -----------------------------------------------------------------------------
#  Lanza cada orden de una lista como un proceso hijo (pwsh -Command), las deja
#  correr a la vez, espera a cada una según va terminando, anota su código de
#  salida y su duración real, e imprime un veredicto.
#  Código de salida: 0 si todas terminaron con 0; 1 si alguna falló;
#                    2 si hay un error de uso o la lista está vacía.
#  No requiere administrador.
#  Uso:  pwsh -File .\lanzador_tareas.ps1 .\tareas_windows.txt
#  Integrantes: Betancourt · Argoti
#  Fecha: 2026-12-24
#  Uso de IA: Asistencia para completar las secciones 1 a 4 a partir del esqueleto.
# =============================================================================
param([string]$Archivo)

# ---------------------------------------------------------------- 1 · leer la lista
Write-Output "== 1 · Lista de tareas =="
if (-not $Archivo -or -not (Test-Path -LiteralPath $Archivo)) {
    Write-Error "Uso: pwsh -File lanzador_tareas.ps1 <archivo de tareas>"
    exit 2
}

$tareas = @(Get-Content -LiteralPath $Archivo | Where-Object {
    $trim = $_.Trim()
    $trim -ne '' -and -not $trim.StartsWith('#')
})

Write-Output "Tareas leídas: $($tareas.Count)"
if ($tareas.Count -eq 0) {
    Write-Output "La lista está vacía."
    exit 2
}

# --------------------------------- 2 · lanzar cada tarea (CreateProcess: crear y cargar a la vez)
Write-Output ""
Write-Output "== 2 · Lanzamiento (Start-Process llama a CreateProcess por cada una) =="
$pwshExe = (Get-Process -Id $PID).Path
$procesos = @()

for ($i = 0; $i -lt $tareas.Count; $i++) {
    $n = $i + 1
    $orden = $tareas[$i]
    $inicio = Get-Date

    $p = Start-Process -FilePath $pwshExe -ArgumentList '-NoProfile', '-Command', $orden -NoNewWindow -PassThru
    $null = $p.Handle   # Retiene el handle para evitar que ExitCode quede vacío al terminar

    $procesos += [PSCustomObject]@{
        N        = $n
        Proceso  = $p
        PID      = $p.Id
        Inicio   = $inicio
        Tarea    = $orden
        Codigo   = $null
        Duracion = $null
    }

    Write-Output "[$n] PID $($p.Id) PPID $PID $orden"
}

# ------------------------------------------- 3 · esperar a cada una (wait = retirar la ficha)
Write-Output ""
Write-Output "== 3 · Espera y códigos de salida =="
$pendientes = [System.Collections.Generic.List[object]]::new()
foreach ($item in $procesos) { $pendientes.Add($item) }

while ($pendientes.Count -gt 0) {
    $terminado = $pendientes | Where-Object { $_.Proceso.HasExited } | Select-Object -First 1

    if ($null -eq $terminado) {
        Start-Sleep -Milliseconds 50
        continue
    }

    $terminado.Proceso.WaitForExit()
    $terminado.Codigo = $terminado.Proceso.ExitCode
    $duracionSeg = ($terminado.Proceso.ExitTime - $terminado.Inicio).TotalSeconds
    $terminado.Duracion = "{0:F1}s" -f $duracionSeg

    Write-Output "[$($terminado.N)] PID $($terminado.PID) terminó con código $($terminado.Codigo)"
    $null = $pendientes.Remove($terminado)
}

# ------------------------------------------------------------- 4 · tabla y veredicto
Write-Output ""
Write-Output "== 4 · Resumen =="
Write-Output ("{0,-4} {1,-8} {2,-8} {3,-10} {4}" -f "N", "PID", "CÓDIGO", "DURACIÓN", "TAREA")
Write-Output ("{0,-4} {1,-8} {2,-8} {3,-10} {4}" -f "---", "-------", "------", "--------", "-----")

$fallas = 0
foreach ($item in $procesos) {
    if ($item.Codigo -ne 0) {
        $fallas++
    }
    Write-Output ("{0,-4} {1,-8} {2,-8} {3,-10} {4}" -f $item.N, $item.PID, $item.Codigo, $item.Duracion, $item.Tarea)
}

Write-Output ""
if ($fallas -eq 0) {
    Write-Output "VEREDICTO: OK ($($procesos.Count) de $($procesos.Count) tareas terminaron con código 0)"
    exit 0
} else {
    Write-Output "VEREDICTO: FALLA ($fallas de $($procesos.Count) tareas terminaron con código distinto de 0)"
    exit 1
}