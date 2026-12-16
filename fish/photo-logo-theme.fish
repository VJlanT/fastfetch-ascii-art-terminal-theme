# fastfetch-ascii-art-terminal-theme: shows a logo from ~/.config/fastfetch/logos each time a fish shell
# opens, and colours the prompt, typed commands and output with the logo's colours.
# Loaded from ~/.config/fish/config.fish (install.sh adds the line).

# Starship prompt, if installed and not started yet by config.fish
if status is-interactive; and command -q starship; and not set -q STARSHIP_SESSION_KEY
    starship init fish | source
end

# Delete this shell's prompt palette file when the shell closes
function __logo_palette_cleanup --on-event fish_exit
    rm -f ~/.cache/logo-palette/starship-$fish_pid.toml
    if status is-interactive; and isatty stdout
        printf '\e]110\a'   # give the terminal its normal text colour back
    end
end

# Print fastfetch output centred in the terminal. The block (logo + information) is
# measured once, so every line gets the same left padding and nothing is cut.
function __logo_print_centred
    set -l cols (tput cols 2>/dev/null; or echo 80)
    set -l width 0
    for line in $argv
        set -l w (string length --visible -- $line)
        test $w -gt $width; and set width $w
    end
    set -l sp (string repeat -n (math "max(0, floor(($cols - $width) / 2))") " ")
    printf '%s\n' "$sp"$argv
end

# Show the next logo each time a shell opens: logo on the left, system information
# on the right in the logo's colours, centred. Only the logo if the window is too narrow.
function fish_greeting
    set -l dir ~/.config/fastfetch/logos
    set -l files (find $dir -maxdepth 1 -name '*.txt' 2>/dev/null | sort)
    set -l cols (tput cols 2>/dev/null; or echo 80)
    if test (count $files) -eq 0
        __logo_print_centred (fastfetch --pipe false)
        return
    end
    mkdir -p ~/.cache
    set -l idxfile ~/.cache/fastfetch-logo-index
    set -l idx (cat $idxfile 2>/dev/null; or echo 0)
    set -l n (count $files)
    set -l i (math "$idx % $n + 1")
    echo (math "$i % $n") > $idxfile
    echo $files[$i] > ~/.cache/fastfetch-logo-current-name   # used by __liv_logo_name / __liv_logo_drop
    set -gx __logo_current $files[$i]                        # this terminal's own logo (others may show another)
    __logo_apply_palette $files[$i]                          # prompt + typed text + output take the logo's colours
    # fastfetch reads a single $ followed by a digit as a colour code, so double every $
    set -l tmp ~/.cache/fastfetch-logo-current.txt
    sed 's/\$/$$/g' $files[$i] > $tmp
    set -l out (fastfetch --logo $tmp --pipe false --logo-padding-left 0 --logo-padding-right 4 $__logo_fastfetch_colors)
    set -l width 0
    for line in $out
        set -l w (string length --visible -- $line)
        test $w -gt $width; and set width $w
    end
    if test $width -gt $cols
        # not enough room for the information: logo only
        set out (cat $files[$i])
    end
    __logo_print_centred $out
end
