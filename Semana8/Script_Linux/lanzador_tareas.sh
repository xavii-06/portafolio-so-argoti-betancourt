#!/usr/bin/env bash
# =============================================================================
#  lanzador_tareas.sh · Deber 8 · Sistemas Operativos · EPN
# -----------------------------------------------------------------------------
#  Lanza cada orden de una lista como un proceso hijo, las deja correr a la vez,
#  espera a cada una en el orden en que termina, anota su código de salida y su
#  duración real, e imprime un veredicto.
#  Código de salida: 0 si todas terminaron con 0; 1 si alguna falló;
#                    2 si hay un error de uso o la lista está vacía.
#  Uso:  ./lanzador_tareas.sh tareas_linux.txt
#  Integrantes: Betancourt · Argoti
#  Fecha: 2026-12-24
#  Uso de IA: Asistencia para completar las secciones 1 a 4 a partir del esqueleto.
# =============================================================================

ARCHIVO="${1:-}"

# ---------------------------------------------------------------- 1 · leer la lista
echo "== 1 · Lista de tareas =="
if [ -z "$ARCHIVO" ] || [ ! -r "$ARCHIVO" ]; then
    echo "Uso: $0 <archivo de tareas>" >&2
    exit 2
fi

TAREAS=()
while IFS= read -r linea || [ -n "$linea" ]; do
    # Descartar espacios iniciales/finales para evaluar si está vacía o es comentario
    recortada="${linea#"${linea%%[![:space:]]*}"}"
    case "$recortada" in
        ''|\#*) continue ;;
        *) TAREAS+=("$linea") ;;
    esac
done < "$ARCHIVO"

echo "Tareas leídas: ${#TAREAS[@]}"
if [ "${#TAREAS[@]}" -eq 0 ]; then
    echo "La lista está vacía."
    exit 2
fi

# ------------------------------------------------- 2 · lanzar cada tarea (fork + exec)
echo
echo "== 2 · Lanzamiento (el shell hace fork + exec por cada una) =="
PIDS=()
INICIO=()
declare -A INDICE

for i in "${!TAREAS[@]}"; do
    n=$((i + 1))
    INICIO[$i]=$(date +%s.%N)
    bash -c "${TAREAS[$i]}" &
    pid=$!
    PIDS[$i]=$pid
    INDICE[$pid]=$i
    echo "[$n] PID $pid PPID $$ ${TAREAS[$i]}"
done

# ------------------------- 3 · esperar a cada una en el orden en que terminan (wait)
echo
echo "== 3 · Espera y códigos de salida =="
CODIGOS=()
DURACION=()
total="${#TAREAS[@]}"

for ((k = 0; k < total; k++)); do
    TERMINO=""
    wait -n -p TERMINO
    codigo=$?
    fin=$(date +%s.%N)

    i="${INDICE[$TERMINO]}"
    n=$((i + 1))
    CODIGOS[$i]=$codigo
    DURACION[$i]=$(awk -v t0="${INICIO[$i]}" -v t1="$fin" 'BEGIN { printf "%.1f", t1 - t0 }')

    echo "[$n] PID $TERMINO terminó con código $codigo"
done

# ------------------------------------------------------------- 4 · tabla y veredicto
echo
echo "== 4 · Resumen =="
printf "%-4s %-8s %-8s %-10s %s\n" "N" "PID" "CÓDIGO" "DURACIÓN" "TAREA"
printf "%-4s %-8s %-8s %-10s %s\n" "---" "-------" "------" "--------" "-----"

fallas=0
for i in "${!TAREAS[@]}"; do
    n=$((i + 1))
    if [ "${CODIGOS[$i]}" -ne 0 ]; then
        fallas=$((fallas + 1))
    fi
    printf "%-4d %-8s %-8d %-10s %s\n" "$n" "${PIDS[$i]}" "${CODIGOS[$i]}" "${DURACION[$i]}s" "${TAREAS[$i]}"
done

echo
if [ "$fallas" -eq 0 ]; then
    echo "VEREDICTO: OK ($total de $total tareas terminaron con código 0)"
    exit 0
else
    echo "VEREDICTO: FALLA ($fallas de $total tareas terminaron con código distinto de 0)"
    exit 1
fi