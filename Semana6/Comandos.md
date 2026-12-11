# Lista de Comandos básicos - Semana 6

## S.O. Windows con PowerShell
* **Get-Process**: Lista todos los procesos que se encuentran actualmente en ejecución en el sistema (equivalente a consultar el tablero de fichas, aunque sin columna de estado global porque en Windows el estado se guarda por hilo).
* **Get-CimInstance Win32_Process**: Consulta información detallada de los procesos mediante WMI/CIM, permitiendo visualizar propiedades como `ProcessId` (PID), `ParentProcessId` (PPID) y el propietario del proceso (`GetOwner()`).
* **Start-Process <programa> -PriorityClass <clase>**: Inicia un nuevo proceso asignándole una clase de prioridad específica (`Idle`, `BelowNormal`, `Normal`, `AboveNormal`, `High`), equivalente al uso de `nice` en Linux.
* **$p.PriorityClass = '<clase>'**: Modifica dinámicamente la prioridad de un proceso que ya se encuentra en ejecución (donde `$p` es un objeto obtenido con `Get-Process`), equivalente a `renice`.
* **$p.CloseMainWindow()**: Solicita el cierre ordenado de una aplicación con interfaz gráfica enviándole un mensaje a su ventana principal (permite guardar cambios, similar a `SIGTERM`).
* **Stop-Process -Id <PID> -Force**: Termina de forma inmediata y forzosa un proceso sin darle oportunidad de limpiar recursos ni guardar datos (equivalente a `SIGKILL` / `kill -9`).
* **taskkill /F /PID <PID>**: Comando clásico de consola para forzar (`/F`) la terminación inmediata de un proceso a partir de su identificador (`PID`).
* **Start-Sleep -Seconds <segundos>**: Pausa la ejecución del script o hilo actual durante el número de segundos indicado, dejando el hilo en estado de espera.
* **Wait-Job <job> -Timeout <segundos>**: Espera a que un trabajo en segundo plano (`Job`) finalice estableciendo un tiempo máximo límite antes de continuar.
* **Get-ScheduledTask**: Lista las tareas programadas configuradas en el Programador de tareas de Windows (la agenda del sistema).
* **New-ScheduledTaskTrigger -Weekly -DaysOfWeek <dia> -At <hora>**: Define un disparador de tiempo (por ejemplo, semanalmente a una hora específica) para asociarlo a una tarea programada.
* **Register-ScheduledTask -TaskName '<nombre>' -Action <accion> -Trigger <disparador>**: Registra y crea una nueva tarea programada en el sistema.
* **Unregister-ScheduledTask -TaskName '<nombre>'**: Elimina una tarea programada existente para limpiar configuraciones temporales o de prueba.
* **Get-Service**: Lista los servicios del sistema (los "platos de la casa" gestionados por `services.exe` / SCM en la sesión 0), permitiendo filtrar por estado (ej. `Where-Object Status -eq Running`).
* **Get-CimInstance Win32_Service**: Muestra información avanzada de los servicios de Windows, incluyendo el `ProcessId` que los aloja y su estado de inicio.
* **tasklist /svc**: Muestra la lista de procesos activos junto con los servicios de Windows hospedados dentro de cada instancia de `svchost.exe`.
* **$env:<VARIABLE> = '<valor>'**: Define o modifica una variable de entorno en la sesión actual de PowerShell, la cual se heredará como copia hacia los procesos hijos que se lancen desde ella.

## S.O. Linux con Bash
* **ps -eo pid,ppid,user,tty,stat,ni,pcpu,comm**: Muestra el tablero de procesos en formato personalizado (`-o`) para todos los procesos (`-e`), incluyendo PID, padre (PPID), dueño, terminal (`TTY`), estado (`STAT`), valor *nice* (`NI`), uso de CPU y comando.
* **ps -o pid,ppid,tty,user,comm -C <comando>**: Filtra y muestra los procesos en ejecución que corresponden exactamente al nombre del comando o demonio especificado (`-C`).
* **ps -o pid,ppid,stat,cmd --ppid <PID>**: Lista todos los procesos hijos que dependen directamente de un proceso padre específico (`--ppid`), útil para detectar procesos zombis (`Z`).
* **pstree -p -s <PID>**: Muestra el árbol jerárquico de procesos indicando los PID (`-p`) y destacando los ancestros y descendientes de un proceso en particular (`-s`).
* **nproc**: Muestra el número de unidades de procesamiento (núcleos/"cocineros") disponibles en el sistema para ejecutar tareas en paralelo.
* **grep -E '^(Name|State|Pid|PPid|Uid|Threads|vol)' /proc/$$/status**: Lee directamente la ficha (PCB) del shell actual (`$$`) desde el sistema de archivos virtual `/proc` (`/proc/self/status` muestra la del propio comando `grep`).
* **sleep <segundos> &**: Lanza un proceso en segundo plano (`&`) que permanece bloqueado (`S`) esperando que venza su reloj interno durante el tiempo indicado.
* **yes > /dev/null &**: Ejecuta un proceso continuo en segundo plano que consume el 100% de un núcleo de CPU, útil para observar el estado en ejecución (`R`) y probar prioridades.
* **fg / bg**: Reanuda un proceso que fue pausado y apartado (`T`) con `Ctrl+Z` (señal `SIGTSTP`), enviándole la señal `SIGCONT` para traerlo a primer plano (`fg`) o continuarlo en segundo plano (`bg`).
* **nice -n <valor> <comando>**: Inicia un proceso asignándole un valor de amabilidad (*nice*) desde `-20` (máxima prioridad) hasta `19` (mínima prioridad) para repartir el tiempo de CPU cuando hay competencia.
* **renice -n <valor> -p <PID>**: Modifica el valor *nice* de un proceso que ya está en marcha; cualquier usuario puede ceder prioridad (subir el número), pero reducirlo requiere privilegios de `root`.
* **taskset -c <nucleo> <comando>**: Fija la afinidad de CPU de un proceso para obligarlo a ejecutarse en un núcleo específico (`-c`), permitiendo observar cómo se reparte la CPU entre procesos con distinto `nice`.
* **kill -l**: Lista los números y nombres de todas las señales disponibles en el sistema (como `HUP` 1, `INT` 2, `KILL` 9, `TERM` 15, `CONT` 18, `STOP` 19, `TSTP` 20).
* **kill -<SEÑAL> <PID>**: Envía una señal específica a un proceso (por defecto envía `SIGTERM` / `15` para cierre ordenado; `kill -9` o `kill -KILL` fuerza la terminación inmediata sin opción a atraparla).
* **pkill -x <nombre>**: Envía una señal (por defecto `SIGTERM`) a todos los procesos cuyo nombre coincida exactamente (`-x`) con el patrón indicado.
* **trap '<ordenes>' <SEÑALES>**: Define un manejador dentro de un script de Bash para atrapar señales específicas (como `INT`, `TERM` o `EXIT`) y ejecutar tareas de limpieza antes de terminar.
* **timeout <segundos> <comando>**: Ejecuta un comando con un límite de tiempo máximo; si expira, le envía `SIGTERM` (devolviendo código `124`), o la señal indicada con `-s` (ej. `-s KILL` devuelve `137` = $128 + 9$).
* **export <VARIABLE>=<valor>**: Exporta una variable de entorno para que los procesos hijos creados a partir del shell actual reciban una copia de ella.
* **crontab -e / crontab -l**: Edita (`-e`) o lista (`-l`) la tabla de tareas programadas periódicas clásicas (`cron`) del usuario actual.
* **systemd-run --user --on-active=<segundos> <comando>**: Crea un temporizador transitorio de usuario en `systemd` que ejecutará una orden tras transcurrir el tiempo indicado.
* **systemctl list-timers**: Muestra todos los temporizadores (`.timer`) activos en `systemd`, indicando cuándo fue su última ejecución y cuándo será la próxima.
* **systemctl --user stop '<patron>'**: Detiene unidades o temporizadores temporales gestionados por la instancia de usuario de `systemd`.
* **systemctl status <servicio>**: Consulta el estado actual, el PID principal y los últimos registros de un servicio o demonio gestionado por `systemd`.
* **systemctl --failed**: Lista todas las unidades o servicios del sistema que han fallado al arrancar o durante su ejecución.
* **logger -t <etiqueta> "<mensaje>"**: Envía un mensaje personalizado con una etiqueta identificativa (`-t`) directamente a la bitácora del sistema (`journald`).
* **journalctl -u <unidad> / journalctl -t <etiqueta>**: Consulta los registros de la bitácora de `systemd` filtrando por el nombre de un servicio/unidad (`-u`) o por una etiqueta específica (`-t`).