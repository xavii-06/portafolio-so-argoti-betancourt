# =============================================================================
#  Deber 7 · Informe del jefe de cocina (Windows)
#  Sistemas Operativos · EPN · Semana 7
# -----------------------------------------------------------------------------
#  Autores:   <Rodrigo Betancourt>, <Argoti Xavier>
#  Fecha:     <2026-12-16>
#  Uso de IA: Se utilizó IA generativa como apoyo para implementar las secciones
#             1 y 3 a partir del esqueleto base.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar cómo reparte el planificador de Windows los cores
#  entre los hilos del equipo y dar un veredicto.
#    1 · Cores y SMT           cores físicos, procesadores lógicos y si hay SMT
#    2 · Carga                 hilos listos en cola frente a procesadores lógicos
#    3 · Procesos con más hilos  los 5 procesos con más hilos y el total de hilos
#    4 · Cambios de contexto   los 5 procesos cuyos hilos más cambian de contexto por segundo
#    5 · Prioridades           procesos con prioridad base distinta de Normal (8)
#    6 · Veredicto             ALERTA/OK por sección; código 0 (todo OK) o 1
#    Secciones 1 y 3       → en el Taller 2 (parte D).
#    Secciones 2, 4, 5 y 6 → en casa.
#  Uso:       .\informe_jefe_cocina.ps1
#             .\informe_jefe_cocina.ps1 -Muestra .\muestras_jefe_windows.json; $LASTEXITCODE
#             .\informe_jefe_cocina.ps1 -Muestra .\muestras_jefe_windows.json -Umbral 3; $LASTEXITCODE
#             No necesita administrador. Usa clases CIM (no Get-Counter): sus
#             nombres no cambian con el idioma de Windows.
#  Regla:     ALERTA en 2 si la cola de listos supera ProcesadoresLógicos × Umbral
#             (Umbral 2 por defecto). Las demás secciones son informativas (OK).
#             Si Windows bloquea el script, una sola vez:
#             Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
#  Entrega:   semana07/informe_jefe_cocina.ps1 en el repositorio de la pareja.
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
function Marca([int]$n, [string]$v) { $script:estado["$n"] = $v; "→ Sección ${n}: $v" }

# --- Datos (YA ESTÁ HECHO) -----------------------------------------------------
# Una sola foto con las mismas propiedades venga de donde venga:
#   $d.Procesador : Cores, Logicos
#   $d.Sistema    : ColaListos, CambiosPorSeg, CpuPct
#   $d.Procesos   : Id, Name, Threads, BasePriority      (una fila por proceso)
#   $d.Cambios    : Id, Name, CambiosPorSeg               (suma de sus hilos)
function Datos {
    if ($Muestra) { return (Get-Content $Muestra -Raw -Encoding UTF8 | ConvertFrom-Json) }
    $cpu = @(Get-CimInstance Win32_Processor)
    $sis = Get-CimInstance Win32_PerfFormattedData_PerfOS_System
    $tot = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
    $procs = foreach ($p in Get-Process) {
        [pscustomobject]@{ Id = $p.Id; Name = $p.ProcessName; Threads = $p.Threads.Count; BasePriority = $p.BasePriority }
    }
    $nombres = @{}; foreach ($p in $procs) { $nombres[[int]$p.Id] = $p.Name }
    $cambios = Get-CimInstance Win32_PerfFormattedData_PerfProc_Thread -ErrorAction SilentlyContinue |
        Where-Object { $_.IDProcess -gt 0 } | Group-Object IDProcess | ForEach-Object {
            [pscustomobject]@{ Id = [int]$_.Name; Name = $nombres[[int]$_.Name]
                               CambiosPorSeg = ($_.Group | Measure-Object ContextSwitchesPersec -Sum).Sum }
        }
    [pscustomobject]@{
        Procesador = [pscustomobject]@{ Cores = ($cpu | Measure-Object NumberOfCores -Sum).Sum
                                        Logicos = ($cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum }
        Sistema    = [pscustomobject]@{ ColaListos = $sis.ProcessorQueueLength
                                        CambiosPorSeg = $sis.ContextSwitchesPersec
                                        CpuPct = $tot.PercentProcessorTime }
        Procesos   = @($procs)
        Cambios    = @($cambios)
    }
}
$d = Datos

# --- 1 · Cores y SMT ------------------------------------------ (Taller 2) ---
function Seccion1 {
    Titulo "1 · Cores y SMT (procesadores lógicos)"
    $logicos = [int]$d.Procesador.Logicos
    $cores   = [int]$d.Procesador.Cores

    if ($cores -gt 0 -and $logicos -gt $cores) {
        $hilosPorCore = [math]::Round($logicos / $cores, 2)
        $smt = "sí ($hilosPorCore hilos de hardware por core)"
    } else {
        $smt = "no (1 hilo de hardware por core)"
    }

    "Procesadores lógicos: $logicos | Cores físicos: $cores | SMT: $smt"
    Marca 1 "OK"
}

# --- 2 · Carga frente a cocineros --------------------------------- (casa) ----
function Seccion2 {
    Titulo "2 · Cola de listos frente a procesadores lógicos (umbral: $Umbral por procesador)"
    # TODO (casa)
    "PENDIENTE: sección 2"
}

# --- 3 · Más líneas de pasos ---------------------------------- (Taller 2) ---
function Seccion3 {
    Titulo "3 · Los 5 procesos con más hilos"
    $top5 = $d.Procesos | Sort-Object Threads -Descending | Select-Object -First 5 Id, Name, Threads
    ($top5 | Format-Table -AutoSize | Out-String -Width 120).Trim("`r", "`n")

    $totalProcesos = @($d.Procesos).Count
    $totalHilos    = ($d.Procesos | Measure-Object Threads -Sum).Sum
    "Total: $totalProcesos procesos y $totalHilos hilos"
    Marca 3 "OK"
}

# --- 4 · Cambios de contexto ---------------------------------------- (casa) ----
function Seccion4 {
    Titulo "4 · Los 5 procesos con más cambios de contexto por segundo"
    # TODO (casa)
    "PENDIENTE: sección 4"
}

# --- 5 · Prioridades ------------------------------------------------ (casa) ----
function Seccion5 {
    Titulo "5 · Procesos con prioridad base distinta de Normal (8)"
    # TODO (casa)
    "PENDIENTE: sección 5"
}

# --- 6 · Veredicto -------------------------------------------------- (casa) ----
function Seccion6 {
    Titulo "6 · Veredicto"
    # TODO (casa)
    "PENDIENTE: sección 6"
}

$script:codigo = 0
& {
    "Informe del jefe de cocina · $equipo · $(Get-Date -Format 'yyyy-MM-dd HH:mm')" + $(if ($Muestra) { " · muestra: $Muestra" })
    Seccion1; Seccion2; Seccion3; Seccion4; Seccion5; Seccion6
} | Tee-Object -FilePath $salida
""
"Informe guardado en: $salida"
exit $script:codigo