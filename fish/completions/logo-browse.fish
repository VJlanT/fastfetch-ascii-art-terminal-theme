# names of the logos, for: logo-browse NAME
complete -c logo-browse -f -a "(path basename -E ~/.config/fastfetch/logos/*.txt)"
complete -c logo-browse -l since -s s -x -a "30m 2h 1d 2w today yesterday" -d 'added since'
complete -c logo-browse -l last -s l -x -d 'the N newest'
complete -c logo-browse -l help -s h -d 'help'
