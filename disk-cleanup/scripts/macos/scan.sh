#!/bin/bash
# scan.sh - read-only disk usage scan for macOS. Never deletes anything.
set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=/dev/null
. "$DIR/common.sh"

CONFIG="$DIR/../../assets/default-paths-macos.json"
OUT="$(pwd)/macos-disk-report.tsv"
INCLUDE_LARGE=0
MIN_MB=200

while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG="$2"; shift 2 ;;
        --output) OUT="$2"; shift 2 ;;
        --include-large-files) INCLUDE_LARGE=1; shift ;;
        --min-file-size-mb) MIN_MB="$2"; shift 2 ;;
        -h|--help)
            echo "usage: scan.sh [--config FILE] [--output FILE] [--include-large-files] [--min-file-size-mb N]"
            exit 0 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

if [[ ! -f "$CONFIG" ]]; then
    echo "config not found: $CONFIG" >&2
    exit 1
fi

echo "==== Disk usage ===="
df -h / | awk 'NR==1 || NR==2'
echo

printf 'risk\tname\tMB\tpaths\n' > "$OUT"

total_safe=0
total_app=0
total_confirm=0

rows="$(parse_config "$CONFIG")"
printf '%s\n' "$rows" | while IFS=$'\t' read -r name risk type paths include recurse desc; do
    [[ -z "$name" ]] && continue
    kb=$(target_kb "$type" "$paths" "$include" "$recurse")
    mb=$(awk -v k="$kb" 'BEGIN{printf "%.1f", k/1024}')
    printf '%-10s %10s MB  [%s] %s\n' "$name" "$mb" "$risk" "$desc"
    printf '%s\t%s\t%s\t%s\n' "$risk" "$name" "$mb" "$paths" >> "$OUT"
done

# Totals per risk.
while IFS=$'\t' read -r risk name mb paths; do
    [[ "$risk" == "risk" ]] && continue
    case "$risk" in
        safe) total_safe=$(awk -v a="$total_safe" -v b="$mb" 'BEGIN{print a+b}') ;;
        appcache) total_app=$(awk -v a="$total_app" -v b="$mb" 'BEGIN{print a+b}') ;;
        confirm) total_confirm=$(awk -v a="$total_confirm" -v b="$mb" 'BEGIN{print a+b}') ;;
    esac
done < "$OUT"

echo
printf 'TOTAL safe: %.2f GB\n' "$(awk -v k="$total_safe" 'BEGIN{print k/1024}')"
printf 'TOTAL appcache: %.2f GB\n' "$(awk -v k="$total_app" 'BEGIN{print k/1024}')"
printf 'TOTAL confirm: %.2f GB\n' "$(awk -v k="$total_confirm" 'BEGIN{print k/1024}')"

if [[ "$INCLUDE_LARGE" -eq 1 ]]; then
    echo
    echo "==== Large files (>= ${MIN_MB} MB) ===="
    find "$HOME" -type f -size +$((MIN_MB * 1024))k 2>/dev/null | while IFS= read -r f; do
        printf '%s\t%s\n' "$(stat -f%z "$f" 2>/dev/null || echo 0)" "$f"
    done | sort -rn | head -50 | awk -F'\t' '{printf "%8.1f MB  %s\n", $1/1048576, $2}'
fi

echo
echo "TSV report saved to: $OUT"
