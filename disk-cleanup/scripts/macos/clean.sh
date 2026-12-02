#!/bin/bash
# clean.sh - guarded cleanup for macOS. Dry-run by default; deletes only with --execute.
set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=/dev/null
. "$DIR/common.sh"

CONFIG="$DIR/../../assets/default-paths-macos.json"
LOG="$(pwd)/macos-disk-cleanup.log"
CATEGORIES=""
TARGETS=""
EXECUTE=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG="$2"; shift 2 ;;
        --log) LOG="$2"; shift 2 ;;
        --categories) CATEGORIES="$2"; shift 2 ;;
        --targets) TARGETS="$2"; shift 2 ;;
        --execute) EXECUTE=1; shift ;;
        -h|--help)
            echo "usage: clean.sh --categories safe,appcache,confirm [--targets name1,name2] [--execute] [--config FILE] [--log FILE]"
            exit 0 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

if [[ -z "$CATEGORIES" && -z "$TARGETS" ]]; then
    echo "refusing to run: provide --categories (safe|appcache|confirm) and/or --targets <name>. Nothing deleted." >&2
    exit 1
fi
if [[ ! -f "$CONFIG" ]]; then
    echo "config not found: $CONFIG" >&2
    exit 1
fi

mode="DRY-RUN"
[[ "$EXECUTE" -eq 1 ]] && mode="EXECUTE"

free_before=$(df -k / | awk 'NR==2 {print $4}')

echo "==== disk-cleanup macOS [$mode] ===="
echo

sel_names=""
total_kb=0
log_lines=""

printf '%s\n' "$(parse_config "$CONFIG")" | while IFS=$'\t' read -r name risk type paths include recurse desc; do
    [[ -z "$name" ]] && continue
    [[ "$risk" == "never" ]] && continue

    by_cat=0
    if [[ -n "$CATEGORIES" && ",$CATEGORIES," == *",$risk,"* ]]; then by_cat=1; fi
    by_name=0
    if [[ -n "$TARGETS" && ",$TARGETS," == *",$name,"* ]]; then by_name=1; fi
    if [[ "$by_cat" -eq 0 && "$by_name" -eq 0 ]]; then continue; fi

    kb=$(target_kb "$type" "$paths" "$include" "$recurse")
    mb=$(awk -v k="$kb" 'BEGIN{printf "%.1f", k/1024}')
    printf '%10s MB  [%s] %s\n' "$mb" "$risk" "$name"

    if [[ "$EXECUTE" -eq 1 ]]; then
        target_clean "$type" "$paths" "$include" "$recurse"
    fi
done

echo
if [[ "$EXECUTE" -eq 1 ]]; then
    free_after=$(df -k / | awk 'NR==2 {print $4}')
    delta=$(awk -v a="$free_before" -v b="$free_after" 'BEGIN{printf "%.2f", (b-a)/1048576}')
    printf 'Free space: %.2f GB -> %.2f GB (freed %s GB)\n' \
        "$(awk -v k="$free_before" 'BEGIN{print k/1048576}')" \
        "$(awk -v k="$free_after" 'BEGIN{print k/1048576}')" "$delta"
else
    echo "Dry-run only. Re-run with --execute after the user confirms the categories above."
fi

# Log the run.
{
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] mode=$mode categories=$CATEGORIES targets=$TARGETS"
} >> "$LOG"
