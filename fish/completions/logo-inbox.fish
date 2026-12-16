complete -c logo-inbox -f
complete -c logo-inbox -n "__fish_use_subcommand" -a status -d 'where it looks, what is waiting in Drive'
complete -c logo-inbox -n "__fish_use_subcommand" -a name -d 'fetch, let Claude name them, move them to logos-in'
complete -c logo-inbox -n "__fish_seen_subcommand_from name" -l yes -d 'no questions'
complete -c logo-inbox -n "__fish_seen_subcommand_from name" -l model -x -a "sonnet opus haiku" -d 'another model'
complete -c logo-inbox -s h -l help -d 'help'
