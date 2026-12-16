# Tab completion for wall (desktop wallpaper slideshow)
set -l cmds on off next prev set shell name list every pause resume order browse drop restore live fx random preset test panel commands help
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
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a live   -d 'pictures drawn live (on/off)'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a fx     -d 'living wallpaper settings'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a test   -d 'test mode: try pictures, then back'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a panel  -d 'open or close the sidebar'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a help   -d 'all wall commands'
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a commands -d 'every command of living-ascii'
complete -c wall -n "__fish_seen_subcommand_from set drop browse" -a "(path basename -E ~/Pictures/logo-wallpapers/*.png)"
complete -c wall -n "__fish_seen_subcommand_from order" -a "random name"
complete -c wall -n "__fish_seen_subcommand_from every on" -a "1m 5m 10m 30m 1h 6h 1d"
complete -c wall -n "__fish_seen_subcommand_from live" -a "on off"
complete -c wall -n "__fish_seen_subcommand_from panel; and not __fish_seen_subcommand_from key" -a key -d 'set its keyboard shortcut'
complete -c wall -n "__fish_seen_subcommand_from key" -a "Meta+Shift+W none"
# wall fx NAME VALUE: the names, then the values of that setting
set -l fxnames transition transition-colour speed columns breathe breathe-min breathe-max breathe-period shimmer shimmer-amount sweep sweep-every night-dim colour-mode colour-by-hour cycle cycle-source cycle-period custom1 custom2 custom3 colour-sweep fps
complete -c wall -n "__fish_seen_subcommand_from fx; and not __fish_seen_subcommand_from $fxnames" -a "$fxnames"
complete -c wall -n "__fish_seen_subcommand_from fx; and __fish_seen_subcommand_from transition" -a "morph focus typein fade cut"
complete -c wall -n "__fish_seen_subcommand_from fx; and __fish_seen_subcommand_from colour-mode" -a "original palette mono duo white boosted"
complete -c wall -n "__fish_seen_subcommand_from fx; and __fish_seen_subcommand_from cycle-source" -a "picture synthwave sunset ocean forest fire ice neon gold tour custom"
complete -c wall -n "__fish_seen_subcommand_from fx; and __fish_seen_subcommand_from transition-colour breathe shimmer sweep night-dim colour-by-hour cycle colour-sweep" -a "on off"
complete -c wall -n "__fish_seen_subcommand_from test; and not __fish_seen_subcommand_from on off next prev set folder" -a "on off next prev set folder"
complete -c wall -n "__fish_seen_subcommand_from test; and __fish_seen_subcommand_from on folder" -F
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a random -d 'a new mix of effects at every picture'
complete -c wall -n "__fish_seen_subcommand_from random; and not __fish_seen_subcommand_from on off now" -a "on off now"
complete -c wall -n "not __fish_seen_subcommand_from $cmds" -a preset -d 'saved configurations'
complete -c wall -n "__fish_seen_subcommand_from preset; and not __fish_seen_subcommand_from save use check uncheck delete random" -a "save use check uncheck delete random"
complete -c wall -n "__fish_seen_subcommand_from preset; and __fish_seen_subcommand_from use check delete" -a "(python3 -c 'import json,os; [print(p[\"name\"]) for p in json.load(open(os.path.expanduser(\"~/.config/logo-wall-presets.json\")))[\"presets\"]]' 2>/dev/null)"
