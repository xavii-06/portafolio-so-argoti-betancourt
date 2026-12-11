# =============================================================================
#  Deber 6 · Radiografía de procesos (Windows)
#  Sistemas Operativos · EPN · Semana 6
# -----------------------------------------------------------------------------
#  Autores:   Xavier Argoti y Rodrigo Betancourt
#  Fecha:     2026-12-11
#  Uso de IA: Se utilizó ChatGPT como apoyo para completar, revisar y corregir el script de PowerShell, explicar su funcionamiento y verificar que las secciones solicitadas estén implementadas. Los autores deben ejecutar y validar el script en su equipo.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar el tablero de procesos del equipo y dar un veredicto.
#    1 · Tablero              procesos, hilos y procesos que no responden
#    2 · Procesos por dueño   cuántos procesos tiene cada usuario
#    3 · Los que más consumen los 5 con más CPU (s) y los 5 con más memoria (MB)
#    4 · Zombis y huérfanos   Windows no tiene zombis: se listan los huérfanos
#                             (su padre ya no existe) y los que no responden
#    5 · Servicios            en marcha y fallidos (automáticos, detenidos,
#                             con código de salida distinto de 0)
#    6 · Agenda               tareas programadas y su próxima ejecución
#    7 · Veredicto            ALERTA/OK por sección; código 0 (todo OK) o 1
#    Secciones 1 y 5          → en el Taller 2 (parte D).
#    Secciones 2, 3, 4, 6 y 7 → en casa.
#  Uso:       .\radiografia_procesos.ps1
#             .\radiografia_procesos.ps1 -Muestra .\muestras_procesos_windows.csv; $LASTEXITCODE
#             Sin administrador no se ve el dueño de los procesos de otros
#             usuarios: aparecen como «(sin permiso)». Con -Muestra se usan
#             los datos de una laptop tomados como administrador.
#  Reglas:    ALERTA en 4 si hay Umbral procesos o más que no responden;
#             ALERTA en 5 si hay algún servicio fallido. Las demás, informativas.
#             Si Windows bloquea el script, una sola vez:
#             Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
#  Entrega:   semana06/radiografia_procesos.ps1 en el repositorio de la pareja.
#
#  Implementación: las siete secciones están desarrolladas. Ejecuta el script
#  en Windows para obtener los datos reales del equipo y revisar el veredicto.
# =============================================================================
param(
    [int]$Umbral = 1,
    [string]$Muestra = ""
)

$estado = [ordered]@{}
$equipo = $env:COMPUTERNAME
$salida = "radiografia_{0}_{1}.txt" -f $equipo, (Get-Date -Format "yyyyMMdd_HHmm")

function Titulo([string]$t) { ""; "=== $t ===" }
function Marca([int]$n, [string]$v) { $script:estado["$n"] = $v; "→ Sección ${n}: $v" }

# Una sola foto del tablero, con las mismas columnas venga de donde venga.
# YA ESTÁ HECHO: usa la variable $tablero (una fila por proceso) con estas columnas:
#   Id, ParentId, Name, Owner, CPU (s), MemMB, Threads, Responding
function Foto {
    if ($Muestra) {
        Import-Csv $Muestra | ForEach-Object {
            [pscustomobject]@{
                Id = [int]$_.Id; ParentId = [int]$_.ParentId; Name = $_.Name
                Owner = $_.Owner; CPU = [double]$_.CPU; MemMB = [double]$_.MemMB
                Threads = [int]$_.Threads; Responding = ($_.Responding -eq 'True')
            }
        }
        return
    }
    $cim = @{}
    Get-CimInstance Win32_Process | ForEach-Object { $cim[[int]$_.ProcessId] = $_ }
    foreach ($p in Get-Process) {
        $c = $cim[$p.Id]
        $dueno = "(sin permiso)"
        if ($c) {
            $o = Invoke-CimMethod -InputObject $c -MethodName GetOwner -ErrorAction SilentlyContinue
            if ($o -and $o.ReturnValue -eq 0) { $dueno = $o.User }
        }
        [pscustomobject]@{
            Id = $p.Id; ParentId = $(if ($c) { [int]$c.ParentProcessId } else { 0 })
            Name = $p.ProcessName; Owner = $dueno
            CPU = [math]::Round([double]$p.CPU, 1); MemMB = [math]::Round($p.WorkingSet64 / 1MB, 1)
            Threads = $p.Threads.Count; Responding = $p.Responding
        }
    }
}
$tablero = @(Foto)

# --- 1 · Tablero ---------------------------------------- (Taller 2) --------
function Seccion1 {
    Titulo "1 · Tablero"
    # Pista: $tablero.Count                                  → cuántos procesos hay
    # Pista: ($tablero | Measure-Object Threads -Sum).Sum    → cuántos hilos (líneas de pasos)
    # Pista: @($tablero | Where-Object { -not $_.Responding }).Count  → cuántos no responden
    # Extra (sin -Muestra): en Windows el estado lo tiene cada HILO:
    #        Get-Process | ForEach-Object { try { $_.Threads } catch { } } | Group-Object ThreadState
    # Regla: informativa → Marca 1 "OK"
    $procesos = $tablero.Count
    $hilos = ($tablero | Measure-Object -Property Threads -Sum).Sum
    if ($null -eq $hilos) { $hilos = 0 }
    $noResponden = @($tablero | Where-Object { -not $_.Responding }).Count

    "Total de procesos : $procesos"
    "Total de hilos    : $hilos"
    "No responden      : $noResponden"

    if (-not $Muestra) {
        "Hilos por estado:"
        try {
            Get-Process -ErrorAction SilentlyContinue |
                ForEach-Object { try { $_.Threads } catch { } } |
                Group-Object -Property ThreadState |
                Sort-Object Count -Descending |
                ForEach-Object { "  {0,-15} {1,5}" -f $_.Name, $_.Count }
        } catch {
            "No fue posible consultar los estados de los hilos."
        }
    }

    Marca 1 "OK"
}

# --- 2 · Procesos por dueño ----------------------------- (en casa) ---------
function Seccion2 {
    Titulo "2 · Procesos por dueño"
    # Pista: $tablero | Group-Object Owner | Sort-Object Count -Descending | Select-Object -First 10
    #        Sin administrador, los procesos ajenos salen como «(sin permiso)»: es lo esperado.
    # Regla: informativa → Marca 2 "OK"
    $tablero |
        Group-Object -Property Owner |
        Sort-Object Count -Descending |
        Select-Object -First 10 |
        ForEach-Object {
            "{0,-25} {1,5} proceso(s)" -f $_.Name, $_.Count
        }

    Marca 2 "OK"
}

# --- 3 · Los que más consumen --------------------------- (en casa) ---------
function Seccion3 {
    Titulo "3 · Los que más consumen"
    # Pista: $tablero | Sort-Object CPU   -Descending | Select-Object -First 5
    # Pista: $tablero | Sort-Object MemMB -Descending | Select-Object -First 5
    # Muestra Id, dueño, valor y nombre con  "{0,6}  {1}" -f ...
    # Regla: informativa → Marca 3 "OK"
    "Cinco procesos con mayor consumo de CPU (segundos):"
    $tablero |
        Sort-Object -Property CPU -Descending |
        Select-Object -First 5 |
        ForEach-Object {
            "{0,6}  CPU: {1,10:N1} s  {2}" -f $_.Id, $_.CPU, $_.Name
        }

    ""
    "Cinco procesos con mayor uso de memoria (MB):"
    $tablero |
        Sort-Object -Property MemMB -Descending |
        Select-Object -First 5 |
        ForEach-Object {
            "{0,6}  MEM: {1,10:N1} MB  {2}" -f $_.Id, $_.MemMB, $_.Name
        }

    Marca 3 "OK"
}

# --- 4 · Zombis y huérfanos ----------------------------- (en casa) ---------
function Seccion4 {
    Titulo "4 · Zombis y huérfanos (umbral de «no responde»: $Umbral)"
    # Windows no tiene estado zombi: escribe una línea que lo explique.
    # Pista: guarda los Id en una tabla:  $ids = @{}; $tablero | ForEach-Object { $ids[$_.Id] = $true }
    # Pista: huérfano = su ParentId (mayor que 4) no está en $ids:
    #        $tablero | Where-Object { $_.ParentId -gt 4 -and -not $ids.ContainsKey($_.ParentId) }
    # Pista: los que no responden:  $tablero | Where-Object { -not $_.Responding }
    # Regla: ALERTA si los que no responden son $Umbral o más.
    "Windows no utiliza el estado zombi como Linux."
    "Se revisan procesos huérfanos y procesos que no responden."

    $ids = @{}
    $tablero | ForEach-Object { $ids[[int]$_.Id] = $true }

    $huerfanos = @(
        $tablero | Where-Object {
            $_.ParentId -gt 4 -and -not $ids.ContainsKey([int]$_.ParentId)
        }
    )
    "Procesos huérfanos encontrados: $($huerfanos.Count)"
    if ($huerfanos.Count -gt 0) {
        $huerfanos | ForEach-Object {
            "  PID: {0,6}  Padre inexistente: {1,6}  {2}" -f $_.Id, $_.ParentId, $_.Name
        }
    }

    $noResponden = @($tablero | Where-Object { -not $_.Responding })
    "Procesos que no responden: $($noResponden.Count)"
    if ($noResponden.Count -gt 0) {
        $noResponden | ForEach-Object {
            "  PID: {0,6}  {1}" -f $_.Id, $_.Name
        }
    }

    if ($noResponden.Count -ge $Umbral) {
        Marca 4 "ALERTA"
    } else {
        Marca 4 "OK"
    }
}

# --- 5 · Servicios -------------------------------------- (Taller 2) --------
function Seccion5 {
    Titulo "5 · Platos de la casa (servicios)"
    # Pista: $serv = @(Get-CimInstance Win32_Service)         (no necesita administrador)
    # Pista: en marcha:  $serv | Where-Object State -eq 'Running'
    # Pista: fallido = automático, detenido y con código de salida distinto de 0:
    #        $serv | Where-Object { $_.StartMode -eq 'Auto' -and $_.State -eq 'Stopped' -and $_.ExitCode -ne 0 }
    # Regla: ALERTA si hay algún servicio fallido; si no, OK.
    $serv = @(Get-CimInstance -ClassName Win32_Service -ErrorAction SilentlyContinue)
    $enMarcha = @($serv | Where-Object { $_.State -eq 'Running' })
    $fallidos = @(
        $serv | Where-Object {
            $_.StartMode -eq 'Auto' -and
            $_.State -eq 'Stopped' -and
            $_.ExitCode -ne 0
        }
    )

    "Servicios en marcha: $($enMarcha.Count)"
    $enMarcha |
        Select-Object -First 10 |
        ForEach-Object { "  {0,-40} {1}" -f $_.Name, $_.DisplayName }

    "Servicios automáticos detenidos con código de error: $($fallidos.Count)"
    if ($fallidos.Count -gt 0) {
        $fallidos | ForEach-Object {
            "  {0,-40} Estado: {1}  Código: {2}" -f $_.Name, $_.State, $_.ExitCode
        }
        Marca 5 "ALERTA"
    } else {
        "No se encontraron servicios fallidos según el criterio indicado."
        Marca 5 "OK"
    }
}

# --- 6 · Agenda ----------------------------------------- (en casa) ---------
function Seccion6 {
    Titulo "6 · Agenda del gerente (tareas programadas)"
    # Pista: Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object State -ne 'Disabled' |
    #        Get-ScheduledTaskInfo -ErrorAction SilentlyContinue | Where-Object { $_.NextRunTime } |
    #        Sort-Object NextRunTime | Select-Object -First 10
    # Muestra la fecha de la próxima ejecución y el nombre de la tarea.
    # Regla: informativa → Marca 6 "OK"
    "Próximas 10 tareas programadas:"
    try {
        $tareas = @(
            Get-ScheduledTask -ErrorAction Stop |
                Where-Object { $_.State -ne 'Disabled' } |
                ForEach-Object {
                    $tarea = $_
                    $info = Get-ScheduledTaskInfo -InputObject $tarea -ErrorAction SilentlyContinue
                    if ($info -and $info.NextRunTime -and $info.NextRunTime -gt [datetime]::MinValue) {
                        [pscustomobject]@{
                            NextRunTime = $info.NextRunTime
                            TaskName = $tarea.TaskName
                            TaskPath = $tarea.TaskPath
                        }
                    }
                } |
                Sort-Object -Property NextRunTime |
                Select-Object -First 10
        )

        if ($tareas.Count -gt 0) {
            $tareas | ForEach-Object {
                "{0:yyyy-MM-dd HH:mm}  {1}{2}" -f $_.NextRunTime, $_.TaskPath, $_.TaskName
            }
        } else {
            "No se encontraron tareas con próxima ejecución programada."
        }
    } catch {
        "No fue posible consultar las tareas programadas: $($_.Exception.Message)"
    }

    Marca 6 "OK"
}

# --- 7 · Veredicto -------------------------------------- (en casa) ---------
function Seccion7 {
    Titulo "7 · Veredicto"
    # Pista: recorre foreach ($n in 1..6) y muestra $script:estado["$n"].
    #        Cuenta las ALERTA y deja $script:codigo en 0 (ninguna) o 1 (alguna).
    $alertas = 0
    foreach ($n in 1..6) {
        $valor = $script:estado["$n"]
        if (-not $valor) { $valor = "SIN REGISTRO" }
        "Sección {0}: {1}" -f $n, $valor
        if ($valor -eq "ALERTA") { $alertas++ }
    }

    if ($alertas -eq 0) {
        "VEREDICTO GENERAL: OK"
        $script:codigo = 0
    } else {
        "VEREDICTO GENERAL: ALERTA ($alertas sección/es con alerta)"
        $script:codigo = 1
    }
}

$script:codigo = 0
& {
    $m = if ($Muestra) { " · muestra: $Muestra" } else { "" }
    "Radiografía de procesos · $equipo · $(Get-Date -Format 'yyyy-MM-dd HH:mm')$m"
    Seccion1; Seccion2; Seccion3; Seccion4; Seccion5; Seccion6; Seccion7
} | Tee-Object -FilePath $salida
""
"Informe guardado en: $salida"
exit $script:codigo

# -----------------------------------------------------------------------------
#  Subir al portafolio (GitHub), desde la carpeta del repositorio de la pareja:
#    git pull
#    git add semana06/radiografia_procesos.ps1 semana06/radiografia_*.txt
#    git commit -m "Semana 6: radiografía de procesos (Windows), secciones 1 y 5"
#    git push
#  Haz un commit al terminar el taller y otro al terminar en casa.
#  Cada integrante hace al menos un commit con su parte (criterio B4 de la rúbrica).
# -----------------------------------------------------------------------------
