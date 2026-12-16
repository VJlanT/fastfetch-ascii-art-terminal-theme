# logo-palette: the 3 colours of a logo; --hues NAME: colour families for one logo;
# --spread LOGO: the 3 colours farthest apart
complete -c logo-palette -f
complete -c logo-palette -n "not __fish_seen_subcommand_from --hues --spread" -l hues -d 'colour families for a logo (again: back to normal)'
complete -c logo-palette -n "not __fish_seen_subcommand_from --hues --spread" -l spread -d 'the 3 colours farthest apart'
complete -c logo-palette -n "__fish_seen_subcommand_from --hues" -a "(path change-extension '' ~/.config/fastfetch/logos/*.txt | path basename)"
complete -c logo-palette -n "__fish_seen_subcommand_from --spread; or not __fish_seen_subcommand_from --hues" -F -a "(path filter ~/.config/fastfetch/logos/*.txt)"
