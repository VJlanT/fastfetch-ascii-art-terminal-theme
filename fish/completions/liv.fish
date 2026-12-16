# Tab completion for liv (living-ascii in a few letters)
complete -c liv -f
# only the first word is a letter
complete -c liv -n '__fish_is_first_arg' -a n -d "next wallpaper"
complete -c liv -n '__fish_is_first_arg' -a p -d "previous wallpaper"
complete -c liv -n '__fish_is_first_arg' -a s -d "show a wallpaper by name"
complete -c liv -n '__fish_is_first_arg' -a sh -d "show this terminal's logo on the desktop"
complete -c liv -n '__fish_is_first_arg' -a w -d "name of the wallpaper on screen"
complete -c liv -n '__fish_is_first_arg' -a st -d "what is on screen, when it changes"
complete -c liv -n '__fish_is_first_arg' -a ls -d "every wallpaper"
complete -c liv -n '__fish_is_first_arg' -a e -d "change every…"
complete -c liv -n '__fish_is_first_arg' -a z -d "stay on this wallpaper"
complete -c liv -n '__fish_is_first_arg' -a g -d "go again"
complete -c liv -n '__fish_is_first_arg' -a o -d "order: r random, n by name"
complete -c liv -n '__fish_is_first_arg' -a on -d "slideshow on"
complete -c liv -n '__fish_is_first_arg' -a off -d "slideshow off"
complete -c liv -n '__fish_is_first_arg' -a lv -d "living wallpaper on/off"
complete -c liv -n '__fish_is_first_arg' -a r -d "new random mix now (on/off/calm)"
complete -c liv -n '__fish_is_first_arg' -a f -d "living wallpaper settings"
complete -c liv -n '__fish_is_first_arg' -a pr -d "saved configurations"
complete -c liv -n '__fish_is_first_arg' -a d -d "remove a wallpaper"
complete -c liv -n '__fish_is_first_arg' -a ld -d "remove a terminal logo"
complete -c liv -n '__fish_is_first_arg' -a dd -d "remove both"
complete -c liv -n '__fish_is_first_arg' -a u -d "undo the last removal"
complete -c liv -n '__fish_is_first_arg' -a rs -d "bring one back"
complete -c liv -n '__fish_is_first_arg' -a l -d "logo of this terminal"
complete -c liv -n '__fish_is_first_arg' -a ln -d "next terminal logo"
complete -c liv -n '__fish_is_first_arg' -a lp -d "previous terminal logo"
complete -c liv -n '__fish_is_first_arg' -a b -d "browse the logos"
complete -c liv -n '__fish_is_first_arg' -a bw -d "browse the wallpapers"
complete -c liv -n '__fish_is_first_arg' -a c -d "logo and wallpaper side by side"
complete -c liv -n '__fish_is_first_arg' -a i -d "phone inbox: fetch, name, move"
complete -c liv -n '__fish_is_first_arg' -a is -d "what waits in Drive"
complete -c liv -n '__fish_is_first_arg' -a t -d "test mode"
complete -c liv -n '__fish_is_first_arg' -a all -d "every command of living-ascii"
complete -c liv -n '__fish_is_first_arg' -a '?' -d "all the letters"
set -l walls '(path basename -E ~/Pictures/logo-wallpapers/*.png)'
set -l logos '(path basename -E ~/.config/fastfetch/logos/*.txt)'
complete -c liv -n '__fish_seen_subcommand_from s d bw' -a "$walls"
complete -c liv -n '__fish_seen_subcommand_from ld dd b c' -a "$logos"
complete -c liv -n '__fish_seen_subcommand_from rs' -a '(logo-restore 2>/dev/null | string match -rg "^\s*(\S+)")'
complete -c liv -n '__fish_seen_subcommand_from e' -a '1m 5m 10m 30m 1h 6h 1d'
complete -c liv -n '__fish_seen_subcommand_from o; and not __fish_seen_subcommand_from r n' -a r -d 'random order'
complete -c liv -n '__fish_seen_subcommand_from o; and not __fish_seen_subcommand_from r n' -a n -d 'by name'
complete -c liv -n '__fish_seen_subcommand_from lv' -a 'on off'
complete -c liv -n '__fish_seen_subcommand_from r; and not __fish_seen_subcommand_from on off calm' -a 'on off calm'
complete -c liv -n '__fish_seen_subcommand_from calm' -a 'on off'
complete -c liv -n '__fish_seen_subcommand_from pr; and not __fish_seen_subcommand_from s u c x d r' -a s -d 'save the settings as NAME'
complete -c liv -n '__fish_seen_subcommand_from pr; and not __fish_seen_subcommand_from s u c x d r' -a u -d 'use one now'
complete -c liv -n '__fish_seen_subcommand_from pr; and not __fish_seen_subcommand_from s u c x d r' -a c -d 'check: on now, kept'
complete -c liv -n '__fish_seen_subcommand_from pr; and not __fish_seen_subcommand_from s u c x d r' -a x -d 'uncheck: your settings back'
complete -c liv -n '__fish_seen_subcommand_from pr; and not __fish_seen_subcommand_from s u c x d r' -a d -d 'delete'
complete -c liv -n '__fish_seen_subcommand_from pr; and not __fish_seen_subcommand_from s u c x d r' -a r -d 'a random one (r all: anything)'
complete -c liv -n '__fish_seen_subcommand_from pr; and __fish_seen_subcommand_from r' -a all -d 'a random mix of everything'
complete -c liv -n '__fish_seen_subcommand_from pr; and __fish_seen_subcommand_from u c x d' -a "(python3 -c 'import json,os; [print(p[\"name\"]) for p in json.load(open(os.path.expanduser(\"~/.config/logo-wall-presets.json\")))[\"presets\"]]' 2>/dev/null)"
complete -c liv -n '__fish_seen_subcommand_from t; and not __fish_seen_subcommand_from on off n p set folder' -a on -d 'test mode on (FOLDER)'
complete -c liv -n '__fish_seen_subcommand_from t; and not __fish_seen_subcommand_from on off n p set folder' -a off -d 'back to your desktop'
complete -c liv -n '__fish_seen_subcommand_from t; and not __fish_seen_subcommand_from on off n p set folder' -a n -d 'next test picture'
complete -c liv -n '__fish_seen_subcommand_from t; and not __fish_seen_subcommand_from on off n p set folder' -a p -d 'previous test picture'
complete -c liv -n '__fish_seen_subcommand_from t; and not __fish_seen_subcommand_from on off n p set folder' -a set -d 'the Nth test picture'
complete -c liv -n '__fish_seen_subcommand_from t; and not __fish_seen_subcommand_from on off n p set folder' -a folder -d 'change the folder'
complete -c liv -n '__fish_seen_subcommand_from t; and __fish_seen_subcommand_from on folder' -F
complete -c liv -n '__fish_seen_subcommand_from b' -s s -l since -x -a '30m 2h 1d yesterday' -d 'added since'
complete -c liv -n '__fish_seen_subcommand_from b' -s l -l last -x -d 'the N newest'
complete -c liv -n '__fish_seen_subcommand_from i' -l yes -d 'no questions'
complete -c liv -n '__fish_seen_subcommand_from f; and test (count (commandline -opc)) -eq 2' -a 'transition transition-colour speed columns breathe shimmer sweep night-dim colour-mode colour-by-hour cycle cycle-source cycle-period colour-sweep fps'
