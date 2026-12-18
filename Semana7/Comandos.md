# Lista de Comandos importantes - Semana 7

## S.O. Windows con PowerShell

-   **Get-Process** — Muestra los procesos que se están ejecutando.
-   **Get-Process -Id `<PID>`** — Consulta un proceso específico mediante su identificador.
-   **Get-CimInstance Win32_Process** — Obtiene información detallada de los procesos.
-   **Get-CimInstance Win32_Processor \| Select-Object NumberOfCores,NumberOfLogicalProcessors** — Muestra los núcleos físicos y procesadores lógicos.
-   **$env:NUMBER_OF_PROCESSORS** — Indica la cantidad de procesadores lógicos disponibles para Windows.
-   **Get-CimInstance Win32_PerfFormattedData_PerfOS_System** — Consulta métricas generales del rendimiento del sistema.
-   **Get-CimInstance Win32_PerfFormattedData_PerfProc_Process** — Consulta contadores de rendimiento de los procesos.
-   **Get-CimInstance Win32_PerfFormattedData_PerfProc_Thread** — Consulta contadores de rendimiento de los hilos.
-   **Get-CimInstance Win32_PerfFormattedData_PerfProc_Thread -Filter "IDProcess=`<PID>`"** — Filtra los hilos pertenecientes a un proceso.
-   **Get-Process -Id `<PID>` \| Select-Object -ExpandProperty Threads** — Muestra los hilos de un proceso.
-   **(Get-Process -Id `<PID>`).Threads.Id** — Obtiene los identificadores de los hilos de un proceso.
-   **gps -Id $PID \| Select-Object Name,BasePriority,PriorityClass** — Muestra el nombre y las prioridades del proceso actual.
-   **$p = Get-Process -Id `<PID>`** — Guarda un proceso en la variable `$p` para consultarlo o modificarlo.
-   **$p.PriorityClass** — Consulta la clase de prioridad del proceso.
-   **$p.PriorityClass = 'BelowNormal'** — Establece la prioridad del proceso por debajo de lo normal.
-   **$p.ProcessorAffinity** — Consulta los procesadores en los que puede ejecutarse un proceso.
-   **$p.ProcessorAffinity = 1** — Restringe el proceso al primer procesador lógico.
-   **$p.ProcessorAffinity = 3** — Permite al proceso ejecutarse en los dos primeros procesadores lógicos.
-   **[Convert]::ToString([int64]$p.ProcessorAffinity, 2)** — Convierte la máscara de afinidad a formato binario.
-   **Start-Process powershell -ArgumentList '-NoProfile','-Command','while($true){}' -WindowStyle Minimized -PassThru** — Inicia otro proceso de PowerShell que mantiene ocupada la CPU.
-   **Start-Job -ScriptBlock { `<comando>` }** — Ejecuta un comando como trabajo en segundo plano.
-   **Get-Job** — Lista los trabajos iniciados en la sesión.
-   **Wait-Job -Id `<ID>`** — Espera a que termine un trabajo específico.
-   **Receive-Job -Id `<ID>`** — Recupera los resultados de un trabajo.
-   **Get-Job \| Remove-Job -Force** — Elimina los trabajos de la sesión.
-   **Measure-Command { `<comando>` }** — Mide cuánto tarda en ejecutarse un comando.
-   **Stop-Process -Id `<PID>` -Force** — Finaliza un proceso de forma forzada.
-   **Set-ExecutionPolicy -Scope CurrentUser RemoteSigned** — Permite ejecutar scripts locales y scripts descargados que estén firmados, para el usuario actual.

## S.O. Linux con Bash

-   **nproc** — Muestra la cantidad de procesadores disponibles para el proceso.
-   **lscpu** — Presenta información detallada de la arquitectura y las CPU.
-   **cat /proc/loadavg** — Muestra la carga promedio del sistema y datos de la cola de procesos.
-   **vmstat 1 5** — Muestra estadísticas del sistema cada segundo, durante cinco reportes.
-   **ps -eo pid,ppid,user,stat,ni,pcpu,comm** — Lista procesos con PID, proceso padre, usuario, estado, prioridad nice y uso de CPU.
-   **ps -o pid,cls,ni,pri,comm -p `<PID>`** — Muestra la clase y los valores de prioridad de un proceso.
-   **ps -o pid,psr,pcpu,comm -C `<comando>`** — Muestra procesos por nombre, CPU asignada y uso de CPU.
-   **top** — Presenta procesos y consumo de recursos en tiempo real.
-   **top -H** — Muestra los hilos individuales en lugar de agruparlos por proceso.
-   **cat /proc/`<PID>`/status** — Consulta información y métricas de un proceso.
-   **grep ctxt /proc/`<PID>`/status** — Muestra los cambios de contexto voluntarios e involuntarios del proceso.
-   **grep -E '^(Pid|Threads)' /proc/`<PID>`/status** — Muestra el PID y la cantidad de hilos de un proceso.
-   **taskset -c 0 `<comando>`** — Ejecuta un comando con afinidad al procesador lógico 0.
-   **taskset -c 0,1 `<comando>`** — Ejecuta un comando permitiendo su uso en los procesadores lógicos 0 y 1.
-   **taskset -p `<PID>`** — Consulta la máscara de afinidad de un proceso.
-   **taskset -cp `<PID>`** — Consulta la lista de CPU permitidas para un proceso.
-   **nice -n `<valor>` `<comando>`** — Inicia un comando con un valor nice determinado.
-   **renice -n `<valor>` -p `<PID>`** — Modifica el valor nice de un proceso existente.
-   **gcc -pthread `<archivo.c>` -o `<programa>`** — Compila un programa en C que utiliza hilos POSIX.
-   **ps -o pid,nlwp,comm -C `<comando>`** — Muestra los procesos seleccionados y la cantidad de hilos de cada uno.
-   **ps -L -o pid,tid,psr,stat,comm -p `<PID>`** — Lista los hilos de un proceso, su CPU asignada y su estado.
-   **ps -L -o pid,tid,cls,pri,psr,comm -p `<PID>`** — Muestra los hilos junto con su clase y prioridad de planificación.
-   **ps -L -o pid,tid,psr,stat,pcpu,comm -p `<PID>`** — Muestra el uso de CPU y estado de cada hilo.
-   **ls /proc/`<PID>`/task** — Lista los directorios de los hilos de un proceso.
-   **./cocina_hilos -n 1** — Ejecuta el programa de prueba con un hilo.
-   **./cocina_hilos -n 2** — Ejecuta el programa de prueba con dos hilos.
-   **./cocina_hilos -n 4** — Ejecuta el programa de prueba con cuatro hilos.
-   **taskset -c 0 ./cocina_hilos -n 4** — Ejecuta cuatro hilos limitándolos al procesador lógico 0.
-   **./cocina_hilos -n 4 -t 8000** — Ejecuta cuatro hilos indicando el valor de duración o trabajo configurado por el programa.
-   **pkill -x `<nombre>`** — Finaliza procesos cuyo nombre coincida exactamente.
-   **kill `<PID>`** — Envía la señal normal de terminación a un proceso.
-   **kill -9 `<PID>`** — Fuerza la finalización inmediata de un proceso.
-   **jobs** — Muestra los trabajos que se ejecutan en segundo plano desde la terminal.
-   **chmod +x `<archivo.sh>`** — Da permiso de ejecución a un script.
-   **./`<archivo.sh>`** — Ejecuta un script desde el directorio actual.
