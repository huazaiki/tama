complete -c tama -f -n '__fish_seen_subcommand_from show edit open close'
complete -c tama -n '__fish_seen_subcommand_from show edit open close; and test (count (commandline -opc)) -eq 2' \
    -a '(command tama ls --completion 2>/dev/null)'
