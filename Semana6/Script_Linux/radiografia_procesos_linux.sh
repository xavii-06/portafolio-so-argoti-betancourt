#!/usr/bin/env bash
# =============================================================================
#  Deber 6 · Radiografía de procesos (Linux)
#  Sistemas Operativos · EPN · Semana 6
# -----------------------------------------------------------------------------
#  Autores:   Xavier Argoti, Rodrigo Betancourt
#  Fecha:     2026-12-11
#  Uso de IA: Se utilizó ChatGPT como apoyo para completar, revisar y explicar
#             el script. Los autores deben ejecutarlo y validar sus resultados.
# -----------------------------------------------------------------------------
#  Qué debe hacer: revisar el tablero de procesos y dar un veredicto.
#    1 · Tablero por estado   cuántos procesos hay en cada estado (R, S, D, T, Z, I)
#    2 · Procesos por dueño   cuántos procesos tiene cada usuario
#    3 · Mayor consumo        los 5 con más %CPU y los 5 con más %MEM
#    4 · Zombis y su padre    procesos Z y el proceso padre que debe recogerlos
#    5 · Servicios            servicios en marcha y servicios fallidos
#    6 · Agenda               temporizadores de systemd y crontab del usuario
#    7 · Veredicto            ALERTA/OK por sección; código 0 (todo OK) o 1
#  Uso: chmod +x radiografia_procesos_linux.sh
#       ./radiografia_procesos_linux.sh
#       ./radiografia_procesos_linux.sh -m muestras_ps_linux.txt -u 1; echo $?
#  No necesita sudo. Algunas columnas de procesos o servicios pueden estar
#  limitadas por los permisos del usuario.
# =============================================================================

set -u
export LC_ALL=C

UMBRAL=1
MUESTRA=""
declare -A ESTADO

while getopts "u:m:h" op; do
    case "$op" in
        u) UMBRAL="$OPTARG" ;;
        m) MUESTRA="$OPTARG" ;;
        h)
            echo "Uso: $0 [-u UMBRAL_ZOMBIS] [-m ARCHIVO_MUESTRA]"
            exit 0
            ;;
        *)
            echo "Uso: $0 [-u UMBRAL_ZOMBIS] [-m ARCHIVO_MUESTRA]"
            exit 2
            ;;
    esac
done

if ! [[ "$UMBRAL" =~ ^[0-9]+$ ]]; then
    echo "Error: el umbral debe ser un número entero no negativo."
    exit 2
fi

if [ -n "$MUESTRA" ] && [ ! -r "$MUESTRA" ]; then
    echo "No puedo leer la muestra: $MUESTRA"
    exit 2
fi

EQUIPO="$(hostname -s 2>/dev/null || echo equipo)"
SALIDA="radiografia_${EQUIPO}_$(date +%Y%m%d_%H%M%S).txt"
titulo() { printf '\n=== %s ===\n' "$1"; }
marca()  { ESTADO[$1]="$2"; printf '→ Sección %s: %s\n' "$1" "$2"; }

# Una sola fotografía para que las secciones 1–4 trabajen con los mismos datos.
# Formato: PID PPID USUARIO ESTADO %CPU %MEM NOMBRE
if [ -n "$MUESTRA" ]; then
    FOTO="$(grep -v -e '^ *PID' -e '^#' -e '^ *$' "$MUESTRA")"
else
    FOTO="$(ps -eo pid=,ppid=,user=,stat=,pcpu=,pmem=,comm= 2>/dev/null)"
fi
tablero() { printf '%s\n' "$FOTO"; }

# --- 1 · Tablero por estado --------------------------------------------------
seccion1() {
    titulo "1 · Tablero por estado"
    local total
    total="$(tablero | awk 'NF {n++} END {print n+0}')"
    printf 'Total de procesos: %s\n' "$total"
    echo "Procesos por estado:"
    tablero | awk 'NF {estado=substr($4,1,1); cuenta[estado]++}
        END {
            orden[1]="R"; orden[2]="S"; orden[3]="D";
            orden[4]="T"; orden[5]="Z"; orden[6]="I";
            for (i=1; i<=6; i++) {
                e=orden[i]; n=cuenta[e]+0;
                if (e=="R") nombre="Ejecución/listo";
                else if (e=="S") nombre="Sueño interrumpible";
                else if (e=="D") nombre="Sueño no interrumpible";
                else if (e=="T") nombre="Detenido";
                else if (e=="Z") nombre="Zombi";
                else nombre="Inactivo (I)";
                printf "  %-2s %-28s %d\n", e, nombre, n;
            }
        }'
    marca 1 OK
}

# --- 2 · Procesos por dueño --------------------------------------------------
seccion2() {
    titulo "2 · Procesos por dueño"
    tablero | awk 'NF {print $3}' | sort | uniq -c | sort -rn | head -n 10
    marca 2 OK
}

# --- 3 · Los que más consumen -----------------------------------------------
seccion3() {
    titulo "3 · Los que más consumen"
    echo "Cinco procesos con mayor consumo de CPU (%):"
    tablero | sort -k5,5nr | head -n 5 | 
        awk 'NF {printf "  PID: %-7s Usuario: %-12s CPU: %7s%%  Nombre: %s\n", $1,$3,$5,$7}'
    echo
echo "Cinco procesos con mayor uso de memoria (%):"
    tablero | sort -k6,6nr | head -n 5 |
        awk 'NF {printf "  PID: %-7s Usuario: %-12s MEM: %7s%%  Nombre: %s\n", $1,$3,$6,$7}'
    marca 3 OK
}

# --- 4 · Zombis y su padre ---------------------------------------------------
seccion4() {
    titulo "4 · Zombis y su padre (umbral: $UMBRAL)"
    local zombis cantidad pid ppid nombre padre
    zombis="$(tablero | awk 'NF && substr($4,1,1)=="Z" {print $1, $2, $7}')"
    cantidad="$(printf '%s\n' "$zombis" | awk 'NF {n++} END {print n+0}')"
    printf 'Procesos zombi encontrados: %s\n' "$cantidad"
    if [ "$cantidad" -gt 0 ]; then
        while read -r pid ppid nombre; do
            [ -n "${pid:-}" ] || continue
            padre="$(tablero | awk -v p="$ppid" '$1==p {print $7; exit}')"
            [ -n "$padre" ] || padre="no aparece en la fotografía"
            printf '  PID: %-7s PPID: %-7s Proceso: %-18s Padre: %s\n' \
                "$pid" "$ppid" "$nombre" "$padre"
        done <<< "$zombis"
        echo "El proceso padre debe recoger al proceso zombi mediante wait() o waitpid()."
    else
        echo "No se encontraron procesos zombi."
    fi
    if [ "$cantidad" -ge "$UMBRAL" ]; then
        marca 4 ALERTA
    else
        marca 4 OK
    fi
}

# --- 5 · Servicios -----------------------------------------------------------
seccion5() {
    titulo "5 · Platos de la casa (servicios)"
    if ! command -v systemctl >/dev/null 2>&1; then
        echo "systemctl no está disponible en este sistema."
        marca 5 ALERTA
        return
    fi
    local en_marcha fallidos cantidad
    en_marcha="$(systemctl list-units --type=service --state=running --no-legend --plain 2>/dev/null)"
    cantidad="$(printf '%s\n' "$en_marcha" | awk 'NF {n++} END {print n+0}')"
    printf 'Servicios en marcha: %s\n' "$cantidad"
    if [ -n "$en_marcha" ]; then
        printf '%s\n' "$en_marcha" | awk '{print "  " $1}' | head -n 10
    fi
    fallidos="$(systemctl list-units --type=service --state=failed --no-legend --plain 2>/dev/null | awk 'NF {print $1}')"
    if [ -n "$fallidos" ]; then
        echo "Servicios fallidos:"
        printf '%s\n' "$fallidos" | sed 's/^/  /'
        marca 5 ALERTA
    else
        echo "No se encontraron servicios fallidos."
        marca 5 OK
    fi
}

# --- 6 · Agenda --------------------------------------------------------------
seccion6() {
    titulo "6 · Agenda del gerente (temporizadores)"
    if command -v systemctl >/dev/null 2>&1; then
        echo "Próximos temporizadores de systemd (máximo 10):"
        systemctl list-timers --no-pager --no-legend 2>/dev/null | head -n 10
    else
        echo "systemctl no está disponible; no se pueden consultar temporizadores."
    fi
    echo
    echo "Crontab del usuario:"
    if command -v crontab >/dev/null 2>&1; then
        cron="$(crontab -l 2>/dev/null || true)"
        if [ -n "$cron" ]; then
            printf '%s\n' "$cron"
        else
            echo "No hay tareas programadas en el crontab del usuario (o no existe)."
        fi
    else
        echo "El comando crontab no está instalado."
    fi
    marca 6 OK
}

# --- 7 · Veredicto -----------------------------------------------------------
seccion7() {
    titulo "7 · Veredicto"
    local n alertas=0 estado
    for n in 1 2 3 4 5 6; do
        estado="${ESTADO[$n]:-NO EJECUTADA}"
        printf 'Sección %s: %s\n' "$n" "$estado"
        [ "$estado" = "ALERTA" ] && ((alertas+=1))
    done
    if [ "$alertas" -eq 0 ]; then
        echo "VEREDICTO GENERAL: OK"
        return 0
    else
        echo "VEREDICTO GENERAL: ALERTA ($alertas sección/es con alerta)"
        return 1
    fi
}

principal() {
    echo "Radiografía de procesos · $EQUIPO · $(date '+%Y-%m-%d %H:%M')${MUESTRA:+ · muestra: $MUESTRA}"
    seccion1
    seccion2
    seccion3
    seccion4
    seccion5
    seccion6
    seccion7
}

# Guardar simultáneamente la salida en pantalla y en el informe.
exec > >(tee "$SALIDA")
principal
codigo=$?
echo
echo "Informe guardado en: $SALIDA"
exit "$codigo"
