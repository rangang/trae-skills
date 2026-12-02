#!/bin/bash
# common.sh - shared helpers for the disk-cleanup macOS scripts.
# Sourced by scan.sh and clean.sh. macOS ships bash 3.2, so avoid bash4+ features.

# Parse the JSON config into TAB-separated rows using JXA (always available on macOS).
parse_config() {
    local config="$1"
    local js
    js="$(cd "$(dirname "$0")" && pwd)/json2tsv.js"
    /usr/bin/osascript -l JavaScript "$js" "$config"
}

# Expand a semicolon-separated path list. Prints one existing path per line.
expand_paths() {
    local list="$1"
    local IFS=';'
    local raw p m
    for raw in $list; do
        p="$raw"
        p="${p/#\~/$HOME}"
        p="${p//\$HOME/$HOME}"
        p="${p//\$TMPDIR/${TMPDIR:-}}"
        if [[ "$p" == *'*'* ]]; then
            for m in $p; do [[ -e "$m" ]] && printf '%s\n' "$m"; done
        else
            [[ -e "$p" ]] && printf '%s\n' "$p"
        fi
    done
}

# Size in KB for a file or directory.
kb_path() {
    local p="$1"
    [[ -e "$p" ]] || { echo 0; return; }
    if [[ -d "$p" ]]; then
        du -sk "$p" 2>/dev/null | awk '{print $1}'
    else
        echo $(( $(stat -f%z "$p" 2>/dev/null || echo 0) / 1024 ))
    fi
}

# Size in KB of files matching include globs in a directory.
kb_files() {
    local dir="$1" include="$2" recurse="$3"
    [[ -d "$dir" ]] || { echo 0; return; }
    local maxdepth=()
    [[ "$recurse" != "1" ]] && maxdepth=(-maxdepth 1)
    local total=0
    local IFS=','
    local pat bytes
    for pat in $include; do
        [[ -z "$pat" ]] && continue
        bytes=$(find "$dir" "${maxdepth[@]}" -type f -iname "$pat" -print0 2>/dev/null |
            xargs -0 stat -f%z 2>/dev/null | awk '{s+=$1} END{print s+0}')
        total=$(( total + ${bytes:-0} ))
    done
    echo $(( total / 1024 ))
}

is_protected() {
    local p="$1"
    local norm="${p%/}"
    case "$norm" in
        ""|"/"|"$HOME"|"$HOME/Documents"|"$HOME/Desktop"|"$HOME/Downloads"|"/System"|"/usr"|"/bin"|"/etc"|"/Applications"|"/Users")
            return 0 ;;
    esac
    return 1
}

# Total KB for a target definition.
target_kb() {
    local type="$1" paths="$2" include="$3" recurse="$4"
    local kb=0 k rp
    if [[ "$type" == "recyclebin" ]]; then
        kb=$(du -sk "$HOME/.Trash" 2>/dev/null | awk '{print $1}')
        echo "${kb:-0}"
        return
    fi
    while IFS= read -r rp; do
        [[ -z "$rp" ]] && continue
        if [[ "$type" == "files" ]]; then
            k=$(kb_files "$rp" "$include" "$recurse")
        else
            k=$(kb_path "$rp")
        fi
        kb=$(( kb + ${k:-0} ))
    done < <(expand_paths "$paths")
    echo "$kb"
}

# Delete one resolved path according to its type.
clean_one() {
    local p="$1" type="$2" include="$3" recurse="$4"
    case "$type" in
        files)
            [[ -d "$p" ]] || return
            local md=()
            [[ "$recurse" != "1" ]] && md=(-maxdepth 1)
            local IFS=','
            local pat
            for pat in $include; do
                [[ -z "$pat" ]] && continue
                find "$p" "${md[@]}" -type f -iname "$pat" -exec rm -f {} + 2>/dev/null
            done
            ;;
        dirContents)
            is_protected "$p" && return
            [[ -d "$p" ]] || return
            find "$p" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null
            ;;
        path)
            is_protected "$p" && return
            rm -rf "$p" 2>/dev/null
            ;;
    esac
}

# Clean a whole target (handles recyclebin specially).
target_clean() {
    local type="$1" paths="$2" include="$3" recurse="$4"
    if [[ "$type" == "recyclebin" ]]; then
        find "$HOME/.Trash" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null
        local v
        for v in /Volumes/*; do
            [[ -d "$v/.Trashes" ]] && find "$v/.Trashes" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null
        done
        return
    fi
    local rp
    while IFS= read -r rp; do
        [[ -z "$rp" ]] && continue
        clean_one "$rp" "$type" "$include" "$recurse"
    done < <(expand_paths "$paths")
}
