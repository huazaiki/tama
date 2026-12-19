_tama_complete() {
    COMPREPLY=()
    [[ $COMP_CWORD == 2 ]] || return 0
    case ${COMP_WORDS[1]} in
        show|edit|open|close) ;;
        *) return 0 ;;
    esac

    # Readline inserts COMPREPLY verbatim. Keep titles on a separate stream.
    local id title prefix=${COMP_WORDS[2]}
    while IFS=$'\t' read -r id title; do
        [[ $id == "$prefix"* ]] || continue
        COMPREPLY+=("$id")
        printf '\n%s  %s' "$id" "$title" >&2
    done < <(tama ls --completion 2>/dev/null)
    if (( ${#COMPREPLY[@]} )); then
        printf '\n%s' "${COMP_LINE:0:COMP_POINT}" >&2
    fi
}
complete -F _tama_complete tama
