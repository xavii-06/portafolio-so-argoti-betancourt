
#!/usr/bin/env bash
# =============================================================================
#  Deber 7 · Informe del jefe de cocina (Linux)
#  Sistemas Operativos · EPN · Semana 7
# -----------------------------------------------------------------------------
#  Autores:   Argoti Xavier, Betancourt Rodrigo
#  Fecha:     2026-12-17
#  Uso de IA: Se utilizó IA generativa como apoyo para completar y revisar
#             las secciones 1, 2, 3, 4, 5 y 6 del script.
# =============================================================================

set -u
export LC_ALL=C

UMBRAL=1.0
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
    echo "No puedo leer la muestra: $MUESTRA"
    exit 2
fi

EQUIPO="$(hostname -s 2>/dev/null || echo equipo)"
SALIDA="jefe_cocina_${EQUIPO}_$(date +%Y%m%d_%H%M).txt"

titulo() { printf '\n=== %s ===\n' "$1"; }
marca() {
    ESTADO[$1]="$2"
    printf '→ Sección %s: %s\n' "$1" "$2"
}

# --- Datos -------------------------------------------------------------------

seccion_muestra() {
    awk -v s="### $1" '$0==s{f=1;next} /^### /{f=0} f && NF' "$MUESTRA"
}

dato_lscpu() {
    if [ -n "$MUESTRA" ]; then
        seccion_muestra lscpu
    else
        lscpu
    fi
}

dato_loadavg() {
    if [ -n "$MUESTRA" ]; then
        seccion_muestra loadavg
    else
        cat /proc/loadavg
    fi
}

dato_ps() {
    if [ -n "$MUESTRA" ]; then
        seccion_muestra ps
    else
        ps -eo pid=,nlwp=,ni=,cls=,comm=
    fi
}

dato_ctxt() {
    if [ -n "$MUESTRA" ]; then
        seccion_muestra ctxt
        return
    fi

    for f in /proc/[0-9]*/status; do
        awk '
            /^Name:/{n=$2}
            /^Pid:/{p=$2}
            /^voluntary_ctxt_switches:/{v=$2}
            /^nonvoluntary_ctxt_switches:/{i=$2}
            END {
                if (p!="") print p, n, v, i
            }
        ' "$f" 2>/dev/null
    done
}

LOGICAS=1

# --- 1 · Cores y SMT ---------------------------------------------------------

seccion1() {
    titulo "1 · Cores y SMT (CPU lógicas)"

    local salida logicas hilos_core cores_socket sockets
    local cores_fisicos smt

    salida="$(dato_lscpu)"

    logicas="$(printf '%s\n' "$salida" |
        awk -F: '/^[[:space:]]*CPU\(s\):/ {
            gsub(/[[:space:]]/, "", $2); print $2; exit
        }')"

    hilos_core="$(printf '%s\n' "$salida" |
        awk -F: '/^[[:space:]]*Thread\(s\) per core:/ {
            gsub(/[[:space:]]/, "", $2); print $2; exit
        }')"

    cores_socket="$(printf '%s\n' "$salida" |
        awk -F: '/^[[:space:]]*Core\(s\) per socket:/ {
            gsub(/[[:space:]]/, "", $2); print $2; exit
        }')"

    sockets="$(printf '%s\n' "$salida" |
        awk -F: '/^[[:space:]]*Socket\(s\):/ {
            gsub(/[[:space:]]/, "", $2); print $2; exit
        }')"

    logicas="${logicas:-1}"
    hilos_core="${hilos_core:-1}"
    cores_socket="${cores_socket:-1}"
    sockets="${sockets:-1}"

    LOGICAS="$logicas"
    cores_fisicos=$((cores_socket * sockets))

    if [ "$hilos_core" -gt 1 ]; then
        smt="sí ($hilos_core hilos de hardware por core)"
    else
        smt="no ($hilos_core hilo de hardware por core)"
    fi

    printf 'CPU lógicas: %s\n' "$LOGICAS"
    printf 'Cores físicos: %s\n' "$cores_fisicos"
    printf 'SMT: %s\n' "$smt"

    marca 1 OK
}

# --- 2 · Carga frente a cocineros -------------------------------------------

seccion2() {
    titulo "2 · Carga frente a CPU lógicas (umbral: $UMBRAL por CPU)"

    local l1 l5 l15 tareas
    local estado="OK"

    read -r l1 l5 l15 tareas _ < <(dato_loadavg)

    if [ -z "${l1:-}" ] || [ -z "${l5:-}" ] || [ -z "${l15:-}" ]; then
        echo "No se pudieron obtener los datos de carga."
        marca 2 ALERTA
        return
    fi

    printf 'Carga de 1 minuto:  %s\n' "$l1"
    printf 'Carga de 5 minutos: %s\n' "$l5"
    printf 'Carga de 15 minutos: %s\n' "$l15"
    printf 'Tareas en ejecución/total: %s\n' "${tareas:-No disponible}"

    awk -v l="$l1" -v c="$LOGICAS" '
        BEGIN {
            printf "Carga por CPU lógica: %.2f\n", l/c
        }
    '

    if awk -v l="$l1" -v c="$LOGICAS" -v u="$UMBRAL" \
        'BEGIN { exit !(l > c*u) }'; then
        estado="ALERTA"
        echo "La carga de 1 minuto supera el umbral permitido."
    else
        echo "La carga de 1 minuto está dentro del umbral."
    fi

    marca 2 "$estado"
}

# --- 3 · Procesos con más hilos ---------------------------------------------

seccion3() {
    titulo "3 · Los 5 procesos con más hilos"

    local ps_out
    ps_out="$(dato_ps)"

    printf '%-8s %-8s %s\n' "PID" "HILOS" "PROCESO"

    printf '%s\n' "$ps_out" |
        sort -k2,2nr |
        head -n 5 |
        awk '{
            pid=$1
            hilos=$2
            $1=$2=$3=$4=""
            sub(/^[[:space:]]+/, "")
            printf "%-8s %-8s %s\n", pid, hilos, $0
        }'

    printf '%s\n' "$ps_out" |
        awk '{
            procesos++
            hilos+=$2
        }
        END {
            printf "Total: %d procesos y %d hilos\n",
                   procesos+0, hilos+0
        }'

    marca 3 OK
}

# --- 4 · Cambios de contexto involuntarios ----------------------------------

seccion4() {
    titulo "4 · Los 5 con más cambios de contexto involuntarios"

    local ctxt_out
    ctxt_out="$(dato_ctxt)"

    printf '%-8s %-18s %-15s %-15s %s\n' \
        "PID" "PROCESO" "VOLUNTARIOS" "INVOLUNTARIOS" "CAUSA"

    printf '%s\n' "$ctxt_out" |
        sort -k4,4nr |
        head -n 5 |
        awk '{
            if ($4 > $3) {
                causa="cálculo"
            } else {
                causa="E/S o espera"
            }

            printf "%-8s %-18s %-15s %-15s %s\n",
                   $1, $2, $3, $4, causa
        }'

    marca 4 OK
}

# --- 5 · Prioridades ---------------------------------------------------------

seccion5() {
    titulo "5 · Procesos con prioridad distinta de la normal"

    local ps_out
    ps_out="$(dato_ps)"

    printf '%-8s %-8s %-8s %-8s %s\n' \
        "PID" "NICE" "CLASE" "HILOS" "PROCESO"

    printf '%s\n' "$ps_out" |
        awk '
            $3 != "0" || $4 == "FF" || $4 == "RR" {
                printf "%-8s %-8s %-8s %-8s ", $1, $3, $4, $2
                $1=$2=$3=$4=""
                sub(/^[[:space:]]+/, "")
                print
            }
        '

    printf '%s\n' "$ps_out" |
        awk '
            $3 ~ /^-?[0-9]+$/ {
                if ($3 < 0) urgentes++
                if ($3 > 0) bajos++
            }

            $4 == "FF" || $4 == "RR" {
                tiempo_real++
            }

            END {
                printf "Nice menor que 0 (más urgentes): %d\n", urgentes+0
                printf "Nice mayor que 0 (menos urgentes): %d\n", bajos+0
                printf "Procesos de tiempo real: %d\n", tiempo_real+0
            }
        '

    marca 5 OK
}

# --- 6 · Veredicto -----------------------------------------------------------

seccion6() {
    titulo "6 · Veredicto"

    local alertas=0

    for n in 1 2 3 4 5; do
        printf 'Sección %s: %s\n' "$n" "${ESTADO[$n]}"

        if [ "${ESTADO[$n]}" = "ALERTA" ]; then
            ((alertas++))
        fi
    done

    if [ "$alertas" -eq 0 ]; then
        echo "VEREDICTO FINAL: OK"
        echo "Código de salida: 0"
        return 0
    else
        echo "VEREDICTO FINAL: ALERTA"
        echo "Código de salida: 1"
        return 1
    fi
}

# --- Programa principal ------------------------------------------------------

principal() {
    echo "Informe del jefe de cocina · $EQUIPO · $(date '+%Y-%m-%d %H:%M')${MUESTRA:+ · muestra: $MUESTRA}"

    seccion1
    seccion2
    seccion3
    seccion4
    seccion5
    seccion6
}

exec > >(tee "$SALIDA")
principal
codigo=$?

echo
echo "Informe guardado en: $SALIDA"

exit "$codigo"
