
# =============================================================================
#  Deber 7 · Informe del jefe de cocina (Windows)
#  Sistemas Operativos · EPN · Semana 7
# -----------------------------------------------------------------------------
#  Autores:   Argoti Xavier, Rodrigo Betancourt
#  Fecha:     2026-12-17
#  Uso de IA: Se utilizó IA generativa como apoyo para completar y revisar
#             las secciones del script.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar cómo reparte el planificador de Windows los cores
#  entre los hilos del equipo y dar un veredicto.
# =============================================================================

param(
    [double]$Umbral = 2,
    [string]$Muestra = ""
)

$estado = [ordered]@{}
$equipo = $env:COMPUTERNAME
if (-not $equipo) { $equipo = "equipo" }
$salida = "jefe_cocina_{0}_{1}.txt" -f $equipo, (Get-Date -Format "yyyyMMdd_HHmm")

function Titulo([string]$t) { ""; "=== $t ===" }
function Marca([int]$n, [string]$v) {
    $script:estado["$n"] = $v
    "→ Sección ${n}: $v"
}

# --- Datos -------------------------------------------------------------------
function Datos {
    if ($Muestra) {
        return (Get-Content $Muestra -Raw -Encoding UTF8 | ConvertFrom-Json)
    }

    $cpu = @(Get-CimInstance Win32_Processor)
    $sis = Get-CimInstance Win32_PerfFormattedData_PerfOS_System
    $tot = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"

    $procs = foreach ($p in Get-Process) {
        [pscustomobject]@{
            Id = $p.Id
            Name = $p.ProcessName
            Threads = $p.Threads.Count
            BasePriority = $p.BasePriority
        }
    }

    $nombres = @{}
    foreach ($p in $procs) {
        $nombres[[int]$p.Id] = $p.Name
    }

    $cambios = Get-CimInstance Win32_PerfFormattedData_PerfProc_Thread -ErrorAction SilentlyContinue |
        Where-Object { $_.IDProcess -gt 0 } |
        Group-Object IDProcess |
        ForEach-Object {
            [pscustomobject]@{
                Id = [int]$_.Name
                Name = $nombres[[int]$_.Name]
                CambiosPorSeg = ($_.Group | Measure-Object ContextSwitchesPersec -Sum).Sum
            }
        }

    [pscustomobject]@{
        Procesador = [pscustomobject]@{
            Cores = ($cpu | Measure-Object NumberOfCores -Sum).Sum
            Logicos = ($cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum
        }
        Sistema = [pscustomobject]@{
            ColaListos = $sis.ProcessorQueueLength
            CambiosPorSeg = $sis.ContextSwitchesPersec
            CpuPct = $tot.PercentProcessorTime
        }
        Procesos = @($procs)
        Cambios = @($cambios)
    }
}

$d = Datos

# --- 1 · Cores y SMT ---------------------------------------------------------
function Seccion1 {
    Titulo "1 · Cores y SMT (procesadores lógicos)"

    $cores = $d.Procesador.Cores
    $logicos = $d.Procesador.Logicos

    "Cores físicos: $cores"
    "Procesadores lógicos: $logicos"

    if ($cores -gt 0) {
        $hilosPorCore = [double]$logicos / [double]$cores
        "Hilos de hardware por core: {0:N0}" -f $hilosPorCore

        if ($logicos -gt $cores) {
            "SMT: sí (más de un hilo de hardware por core)"
        }
        else {
            "SMT: no (un hilo de hardware por core)"
        }
    }

    Marca 1 "OK"
}

# --- 2 · Carga frente a procesadores lógicos --------------------------------
function Seccion2 {
    Titulo "2 · Cola de listos frente a procesadores lógicos (umbral: $Umbral por procesador)"

    $cola = $d.Sistema.ColaListos
    $logicos = $d.Procesador.Logicos

    "Hilos en cola de listos: $cola"
    "Procesadores lógicos: $logicos"
    "Uso total de CPU: {0:N2} %" -f $d.Sistema.CpuPct
    "Cambios de contexto por segundo: {0:N2}" -f $d.Sistema.CambiosPorSeg

    if ($logicos -gt 0) {
        $colaPorProcesador = [double]$cola / [double]$logicos
        "Cola por procesador lógico: {0:N2}" -f $colaPorProcesador
    }

    $limite = $logicos * $Umbral
    "Límite permitido de la cola: $limite"

    if ($cola -gt $limite) {
        "La cola de listos supera el umbral permitido."
        Marca 2 "ALERTA"
    }
    else {
        "La cola de listos está dentro del umbral permitido."
        Marca 2 "OK"
    }
}

# --- 3 · Procesos con más hilos ----------------------------------------------
function Seccion3 {
    Titulo "3 · Los 5 procesos con más hilos"

    $top = $d.Procesos |
        Sort-Object Threads -Descending |
        Select-Object -First 5 Id, Name, Threads

    $top | Format-Table -AutoSize | Out-String -Width 120

    $totalProcesos = @($d.Procesos).Count
    $totalHilos = ($d.Procesos | Measure-Object Threads -Sum).Sum

    "Total de procesos: $totalProcesos"
    "Total de hilos: $totalHilos"

    Marca 3 "OK"
}

# --- 4 · Cambios de contexto -------------------------------------------------
function Seccion4 {
    Titulo "4 · Los 5 procesos con más cambios de contexto por segundo"

    $top = $d.Cambios |
        Sort-Object CambiosPorSeg -Descending |
        Select-Object -First 5 Id, Name, CambiosPorSeg

    $top | Format-Table -AutoSize | Out-String -Width 120

    Marca 4 "OK"
}

# --- 5 · Prioridades ----------------------------------------------------------
function Seccion5 {
    Titulo "5 · Procesos con prioridad base distinta de Normal (8)"

    $prioridad = @(
        $d.Procesos |
        Where-Object {
            $_.BasePriority -ne 8 -and $_.Id -ne 0
        }
    )

    $prioridad |
        Select-Object Id, Name, BasePriority |
        Format-Table -AutoSize |
        Out-String -Width 120

    $urgentes = @(
        $prioridad | Where-Object { $_.BasePriority -gt 8 }
    ).Count

    $menosUrgentes = @(
        $prioridad | Where-Object { $_.BasePriority -lt 8 }
    ).Count

    "Procesos con prioridad mayor que 8 (más urgentes): $urgentes"
    "Procesos con prioridad menor que 8 (menos urgentes): $menosUrgentes"
    "Total de procesos con prioridad distinta de Normal: $($prioridad.Count)"

    Marca 5 "OK"
}

# --- 6 · Veredicto ------------------------------------------------------------
function Seccion6 {
    Titulo "6 · Veredicto"

    $alertas = 0

    foreach ($n in 1..5) {
        $resultado = $script:estado["$n"]
        "Sección ${n}: $resultado"

        if ($resultado -eq "ALERTA") {
            $alertas++
        }
    }

    if ($alertas -gt 0) {
        $script:codigo = 1
        "VEREDICTO FINAL: ALERTA"
    }
    else {
        $script:codigo = 0
        "VEREDICTO FINAL: OK"
    }

    "Código de salida: $script:codigo"
}

# --- Ejecución principal ------------------------------------------------------
$script:codigo = 0

& {
    "Informe del jefe de cocina · $equipo · $(Get-Date -Format 'yyyy-MM-dd HH:mm')" +
        $(if ($Muestra) { " · muestra: $Muestra" })

    Seccion1
    Seccion2
    Seccion3
    Seccion4
    Seccion5
    Seccion6

} | Tee-Object -FilePath $salida

""
"Informe guardado en: $salida"

exit $script:codigo
