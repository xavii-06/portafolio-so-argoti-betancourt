#!/usr/bin/env bash
# =============================================================================
#  Deber 7 · Informe del jefe de cocina (Linux)
#  Sistemas Operativos · EPN · Semana 7
# -----------------------------------------------------------------------------
#  Autores:   <Rodrigo Betancourt>, <Argoti Xavier>
#  Fecha:     <2026-12-16>
#  Uso de IA: Se utilizó IA generativa como apoyo para implementar las secciones
#             1 y 3 a partir del esqueleto base.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar cómo reparte el jefe de cocina (planificador) los
#  cocineros (cores) entre las líneas de pasos (hilos) del equipo y dar un veredicto.
#    1 · Cores y SMT           cores físicos, CPU lógicas y si hay SMT
#    2 · Carga                 carga promedio frente a CPU lógicas
#    3 · Procesos con más hilos  los 5 procesos con más hilos y el total de hilos
#    4 · Cambios involuntarios   los 5 con más cambios de contexto involuntarios
#    5 · Prioridades           procesos con nice distinto de 0 o en tiempo real
#    6 · Veredicto             ALERTA/OK por sección; código 0 (todo OK) o 1
#    Secciones 1 y 3       → en el Taller 2 (parte D).
#    Secciones 2, 4, 5 y 6 → en casa.
#  Uso:       chmod +x informe_jefe_cocina.sh
#             ./informe_jefe_cocina.sh                              (equipo real)
#             ./informe_jefe_cocina.sh -m muestras_jefe_linux.txt; echo $?
#             ./informe_jefe_cocina.sh -m muestras_jefe_linux.txt -u 1.5; echo $?
#             No necesita sudo.
#  Regla:     ALERTA en 2 si la carga de 1 minuto supera CPU_lógicas × UMBRAL
#             (UMBRAL 1.0 por defecto). Las demás secciones son informativas (OK).
#  Entrega:   semana07/informe_jefe_cocina.sh en el repositorio de la pareja.
# =============================================================================

set -u
export LC_ALL=C

UMBRAL=1.0               # carga por CPU lógica a partir de la cual hay ALERTA
MUESTRA=""
declare -A ESTADO

while getopts "u:m:h" op; do
    case "$op" in
        u) UMBRAL="$OPTARG" ;;
        m) MUESTRA="$OPTARG" ;;
        *) echo "Uso: $0 [-u UMBRAL_POR_CPU] [-m ARCHIVO_MUESTRA]"; exit 2 ;;
    esac
done
if [ -n "$MUESTRA" ] && [ ! -r "$MUESTRA" ]; then
    echo "No puedo leer la muestra: $MUESTRA"; exit 2
fi

EQUIPO="$(hostname -s 2>/dev/null || echo equipo)"
SALIDA="jefe_cocina_${EQUIPO}_$(date +%Y%m%d_%H%M).txt"
titulo() { printf '\n=== %s ===\n' "$1"; }
marca()  { ESTADO[$1]="$2"; printf '→ Sección %s: %s\n' "$1" "$2"; }

# --- Datos (YA ESTÁ HECHO) ----------------------------------------------------
# Cada función da los datos del equipo real o, con -m, la parte de la muestra.
seccion_muestra() { awk -v s="### $1" '$0==s{f=1;next} /^### /{f=0} f && NF' "$MUESTRA"; }
dato_lscpu()   { if [ -n "$MUESTRA" ]; then seccion_muestra lscpu;   else lscpu; fi; }
dato_loadavg() { if [ -n "$MUESTRA" ]; then seccion_muestra loadavg; else cat /proc/loadavg; fi; }
# ps: PID NLWP NI CLS NOMBRE   (NLWP = número de hilos; CLS = clase: TS normal, FF/RR tiempo real)
dato_ps()      { if [ -n "$MUESTRA" ]; then seccion_muestra ps;      else ps -eo pid=,nlwp=,ni=,cls=,comm=; fi; }
# ctxt: PID NOMBRE VOLUNTARIOS INVOLUNTARIOS   (de /proc/<PID>/status)
dato_ctxt() {
    if [ -n "$MUESTRA" ]; then seccion_muestra ctxt; return; fi
    for f in /proc/[0-9]*/status; do
        awk '/^Name:/{n=$2} /^Pid:/{p=$2} /^voluntary_ctxt_switches:/{v=$2}
             /^nonvoluntary_ctxt_switches:/{i=$2} END{if(p!="") print p, n, v, i}' "$f" 2>/dev/null
    done
}

LOGICAS=1   # CPU lógicas: lo llena la sección 1 y lo usa la sección 2

# --- 1 · Cores y SMT ------------------------------------------ (Taller 2) ---
seccion1() {
    titulo "1 · Cores y SMT (CPU lógicas)"
    local lscpu_out logicas hilos_core cores_socket sockets cores_fisicos smt
    lscpu_out="$(dato_lscpu)"

    # Extrae CPU lógicas, hilos por core, cores por socket y sockets (soporta sangría en AlmaLinux 10)
    logicas="$(printf '%s\n' "$lscpu_out" | awk -F: '/^CPU\(s\):/{gsub(/[[:space:]]/,"",$2); print $2; exit}')"
    hilos_core="$(printf '%s\n' "$lscpu_out" | awk -F: '/^[[:space:]]*Thread\(s\) per core:/{gsub(/[[:space:]]/,"",$2); print $2; exit}')"
    cores_socket="$(printf '%s\n' "$lscpu_out" | awk -F: '/^[[:space:]]*Core\(s\) per socket:/{gsub(/[[:space:]]/,"",$2); print $2; exit}')"
    sockets="$(printf '%s\n' "$lscpu_out" | awk -F: '/^[[:space:]]*Socket\(s\):/{gsub(/[[:space:]]/,"",$2); print $2; exit}')"

    logicas="${logicas:-1}"
    hilos_core="${hilos_core:-1}"
    cores_socket="${cores_socket:-1}"
    sockets="${sockets:-1}"

    # Guarda en la variable global LOGICAS para la sección 2
    LOGICAS="$logicas"
    cores_fisicos=$(( cores_socket * sockets ))

    if [ "$hilos_core" -gt 1 ]; then
        smt="sí ($hilos_core hilos de hardware por core)"
    else
        smt="no ($hilos_core hilo de hardware por core)"
    fi

    printf 'CPU lógicas: %s | Cores físicos: %s | SMT: %s\n' "$LOGICAS" "$cores_fisicos" "$smt"
    marca 1 OK
}

# --- 2 · Carga frente a cocineros --------------------------------- (casa) ----
seccion2() {
    titulo "2 · Carga frente a CPU lógicas (umbral: $UMBRAL por CPU)"
    # TODO (casa)
    echo "PENDIENTE: sección 2"
}

# --- 3 · Más líneas de pasos ---------------------------------- (Taller 2) ---
seccion3() {
    titulo "3 · Los 5 procesos con más hilos"
    local ps_out
    ps_out="$(dato_ps)"

    printf '%-8s %-6s %s\n' "PID" "HILOS" "PROCESO"
    # Ordena por columna 2 (NLWP) descendente y conserva nombres con espacios (desde $5 en adelante)
    printf '%s\n' "$ps_out" | sort -k2,2 -rn | head -n 5 | awk '{
        pid=$1; hilos=$2
        $1=$2=$3=$4=""
        sub(/^[[:space:]]+/, "")
        printf "%-8s %-6s %s\n", pid, hilos, $0
    }'
    printf '%s\n' "$ps_out" | awk '{p++; h+=$2} END{printf "Total: %d procesos y %d hilos\n", p+0, h+0}'
    marca 3 OK
}

# --- 4 · A quiénes les quitan el cocinero -------------------------- (casa) ----
seccion4() {
    titulo "4 · Los 5 con más cambios de contexto involuntarios"
    # TODO (casa)
    echo "PENDIENTE: sección 4"
}

# --- 5 · Prioridades ---------------------------------------------- (casa) ----
seccion5() {
    titulo "5 · Procesos con prioridad distinta de la normal"
    # TODO (casa)
    echo "PENDIENTE: sección 5"
}

# --- 6 · Veredicto ------------------------------------------------ (casa) ----
seccion6() {
    titulo "6 · Veredicto"
    # TODO (casa)
    echo "PENDIENTE: sección 6"
    return 0
}

principal() {
    echo "Informe del jefe de cocina · $EQUIPO · $(date '+%Y-%m-%d %H:%M')${MUESTRA:+ · muestra: $MUESTRA}"
    seccion1; seccion2; seccion3; seccion4; seccion5; seccion6
}

exec > >(tee "$SALIDA")
principal
codigo=$?
echo
echo "Informe guardado en: $SALIDA"
exit "$codigo"