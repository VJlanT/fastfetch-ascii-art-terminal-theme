# Tab completion for wall (desktop wallpaper slideshow)
set -l cmds on off next prev set shell name list every pause resume order browse drop restore help
complete -c wall -f
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a on     -d 'start the slideshow'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a off    -d 'stop, put back your wallpaper'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a next   -d 'next picture'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a prev   -d 'the picture before'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a set    -d 'show a picture by name'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a shell  -d 'show the logo of the terminal'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a name   -d 'picture on screen'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a list   -d 'every picture'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a every  -d 'how often it changes'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a pause  -d 'keep this picture'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a resume -d 'change again'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a order  -d 'random or name order'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a browse  -d 'look through the wallpapers'
complete -c wall -n "__fish_seen_subcommand_from browse" -l desktop-only -d 'only those not in the terminal'
complete -c wall -n "__fish_seen_subcommand_from browse" -l since -x -a "30m 2h 1d yesterday" -d 'added since'
complete -c wall -n "__fish_seen_subcommand_from browse" -l last -x -d 'the N newest'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a drop    -d 'remove a wallpaper (logo stays)'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a restore -d 'bring a wallpaper back'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a help   -d 'all commands'
complete -c wall -n "__fish_seen_subcommand_from set drop browse" -a "(path basename -E ~/Pictures/logo-wallpapers/*.png)"
complete -c wall -n "__fish_seen_subcommand_from order" -a "random name"
complete -c wall -n "__fish_seen_subcommand_from every on" -a "1m 5m 10m 30m 1h 6h 1d"
