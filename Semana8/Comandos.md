### S.O. Windows con PowerShell 7 (`pwsh`)

* `Start-Process ping -ArgumentList '-n','60','127.0.0.1' -PassThru -WindowStyle Minimized` — Crea un proceso hijo independiente (`CreateProcess`) y devuelve su objeto con el `Id` (PID).
* `(Get-CimInstance Win32_Process -Filter "ProcessId=$($n.Id)").ParentProcessId` — Consulta el `ParentProcessId` del proceso hijo (en Windows no hay adopción de huérfanos).
* `Stop-Process -Id <PID>` — Termina el proceso indicado por su PID.
* `Start-Process pwsh -ArgumentList '-NoProfile','-Command','exit 7' -NoNewWindow -PassThru -Wait` — Lanza un subproceso de PowerShell 7, espera su fin y permite leer `$p.ExitCode`.
* `$LASTEXITCODE` — Guarda el código numérico de salida del último programa externo ejecutado.
* `$?` — Indica con un booleano (`True`/`False`) si el último comando o cmdlet tuvo éxito.
* `Receive-Job (Start-Job { $PID }) -Wait -AutoRemoveJob` — Ejecuta el bloque en un proceso `pwsh` nuevo (otro PID, aislado) y recoge su salida.
* `Receive-Job (Start-ThreadJob { $PID }) -Wait -AutoRemoveJob` — Ejecuta el bloque en un hilo del mismo proceso (mismo `$PID`, memoria compartida).
* `pwsh -File .\semana08\lanzador_tareas.ps1 .\semana08\tareas_windows.txt` — Ejecuta el lanzador de tareas del Deber 8 con su lista de entrada.
* `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` — Habilita la ejecución de scripts `.ps1` locales para el usuario actual sin privilegios de administrador.
* `Get-Job | Remove-Job -Force` — Detiene y elimina todos los trabajos en segundo plano de la sesión.
* `Get-Process ping -ErrorAction SilentlyContinue | Stop-Process` — Limpia cualquier instancia residual de `ping` sin arrojar error si no existe.

---

### S.O. Linux con Bash

* `gcc -Wall -o platos_fork platos_fork.c` — Compila el programa de bifurcación en bucle con advertencias activadas.
* `./platos_fork 3 0 | wc -l` — Cuenta las líneas emitidas por el árbol de procesos (`2ⁿ` procesos totales).
* `./platos_fork 3 30 &` y `pstree -p $!` — Lanza el árbol en segundo plano y dibuja la jerarquía `PID`/`PPID`.
* `kill $!` y `ps -o pid,ppid,stat,comm -C platos_fork` — Mata la raíz para provocar orfandad y verifica la adopción (`PPID` = `1` o `systemd --user`).
* `strace -f -e trace=clone,execve,wait4 ./paso3_wait 2>&1 | grep -v SIGCHLD` — Rastrea las llamadas al sistema reales detrás de `fork`, `exec` y `waitpid`.
* `strace -f -e trace=execve ./paso4_lanzador tareas_linux.txt 2>&1 | grep -c 'execve("/bin/sh"'` — Cuenta cuántas tareas activas disparan un `execve` de `/bin/sh`.
* `./paso3_wait; echo "código: $?"` — Muestra el código de salida del último comando (`0–255`, o `128 + N` si murió por señal).
* `gcc -Wall -pthread -o proceso_o_hilo proceso_o_hilo.c` — Compila el comparador de proceso hijo frente a hilo con soporte `pthread`.
* `ps -L -o pid,tid,stat,comm -p $!` — Muestra una fila por hilo (`TID`) dentro del mismo `PID`.
* `ps -o pid,ppid,stat,comm --ppid $!` — Lista los procesos hijos directos de un `PID` dado.
* `ls /proc/$!/task | wc -l` — Cuenta los hilos activos de un proceso mediante su carpeta `task` en `/proc`.
* `./semana08/lanzador_tareas.sh semana08/tareas_linux.txt` — Ejecuta el lanzador de tareas de Bash con su archivo de lista.
* `ps -o pid,stat,comm --ppid <PID del minishell>` — Verifica que no queden procesos zombis (`Z`) tras agregar `waitpid` en el Reto.
* `pkill -x platos_fork; pkill -x proceso_o_hilo; pkill -x cocina_hilos; pkill -x minishell` — Finaliza los procesos de prueba del taller por nombre exacto.