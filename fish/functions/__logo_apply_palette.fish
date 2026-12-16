function __logo_apply_palette --description 'Colour the prompt, typed commands and command output with only the colours of a logo'
    set -l lib (__liv_lib)
    # Rule: only the logo's 3 main colours (and the normal text colour, which is set
    # to the brightest of them) are used. Every colour setting below is overridden,
    # so no tool falls back to its own built-in colours.
    set -l pal ($lib/logo-palette $argv[1] 2>/dev/null)
    set -l dir ~/.cache/logo-palette
    set -l cfg $dir/starship-$fish_pid.toml
    set -l fishvars fish_color_normal fish_color_command fish_color_quote fish_color_redirection \
        fish_color_end fish_color_operator fish_color_escape fish_color_param fish_color_comment \
        fish_color_error fish_color_autosuggestion fish_color_valid_path fish_color_cwd \
        fish_color_cwd_root fish_color_user fish_color_host fish_color_host_remote fish_color_status \
        fish_color_cancel fish_color_history_current fish_color_search_match fish_color_selection \
        fish_pager_color_prefix fish_pager_color_completion fish_pager_color_description \
        fish_pager_color_progress fish_pager_color_selected_background
    # only send terminal codes to a real terminal (not to pipes or scripts)
    set -l tty 0
    if status is-interactive; and isatty stdout
        set tty 1
    end

    if test (count $pal) -lt 3
        # logo without colours: go back to the normal look
        set -e -g $fishvars
        set -e -g STARSHIP_CONFIG EZA_COLORS LS_COLORS GREP_COLORS __logo_palette __logo_fastfetch_colors
        set -e -g GIT_CONFIG_COUNT (set -n | string match -r '^GIT_CONFIG_(KEY|VALUE)_\d+$')
        rm -f $cfg
        test $tty = 1; and printf '\e]110\a'      # Konsole: default text colour back to normal
        return
    end

    # "38;2;R;G;B" for each colour, for programs that take ANSI colour codes
    set -l rgb
    for h in $pal
        set -a rgb (math 0x(string sub -s 1 -l 2 $h))";"(math 0x(string sub -s 3 -l 2 $h))";"(math 0x(string sub -s 5 -l 2 $h))
    end
    set -l c1 "38;2;$rgb[1]"
    set -l c2 "38;2;$rgb[2]"
    set -l c3 "38;2;$rgb[3]"
    set -g __logo_palette $pal

    # --- fastfetch system information next to the logo ----------------------------
    # keys, title and separators in the logo colours, values in the normal text colour,
    # and the green/yellow/red of percentages and temperatures replaced too
    set -g __logo_fastfetch_colors \
        --color-keys "1;$c1" --color-title "1;$c2" --color-separator $c3 --color-output 0 \
        --percent-color-green $c1 --percent-color-yellow $c2 --percent-color-red $c3 \
        --temp-color-green $c1 --temp-color-yellow $c2 --temp-color-red $c3 \
        --bar-color-elapsed $c1 --bar-color-total $c3 --bar-color-border $c3

    # normal text colour = the brightest of the 3, so long output stays readable
    set -l bright $pal[1]
    set -l best -1
    for h in $pal
        set -l l (math -s0 "0.299 * 0x"(string sub -s 1 -l 2 $h)" + 0.587 * 0x"(string sub -s 3 -l 2 $h)" + 0.114 * 0x"(string sub -s 5 -l 2 $h))
        if test $l -gt $best
            set best $l
            set bright $h
        end
    end
    test $tty = 1; and printf '\e]10;#%s\a' $bright   # Konsole: default text colour

    # --- commands you type, and the Tab completion menu ---------------------------
    set -g fish_color_normal normal
    set -g fish_color_command $pal[1]
    set -g fish_color_param normal
    set -g fish_color_quote $pal[2]
    set -g fish_color_escape $pal[2]
    set -g fish_color_redirection $pal[3]
    set -g fish_color_end $pal[3]
    set -g fish_color_operator $pal[3]
    set -g fish_color_comment $pal[3]
    set -g fish_color_error $pal[2] --underline
    set -g fish_color_autosuggestion normal --dim
    set -g fish_color_valid_path --underline
    set -g fish_color_cwd $pal[1]
    set -g fish_color_cwd_root $pal[2]
    set -g fish_color_user $pal[2]
    set -g fish_color_host $pal[3]
    set -g fish_color_host_remote $pal[3]
    set -g fish_color_status $pal[2]
    set -g fish_color_cancel --reverse
    set -g fish_color_history_current --bold
    set -g fish_color_search_match --reverse
    set -g fish_color_selection --reverse
    set -g fish_pager_color_prefix $pal[1] --bold --underline
    set -g fish_pager_color_completion normal
    set -g fish_pager_color_description $pal[3]
    set -g fish_pager_color_progress $pal[2] --bold
    set -g fish_pager_color_selected_background --reverse

    # --- ls (eza): every colour key set, built-in file-type colours cleared -------
    set -l e reset
    for k in di hd sn nb nk nm ng nt ur gr tr ga Gm mp
        set -a e "$k=$c1"
    end
    for k in ex uw gw tw uu uR gu gR lc lm gm Go sb ub uk um ug ut cc
        set -a e "$k=$c2"
    end
    for k in ln lp ux ue gx tx su sf xa un gn da in bl gd gv gt gi gc Gc Gd df ds pi so bd cd oc Sn Su Sr St Sl ff to at
        set -a e "$k=$c3"
    end
    for k in fi xx sp im vi mu lo cr do co tm cm bu sc ic bO
        set -a e "$k=0"
    end
    set -a e "or=4;$c2"
    set -gx EZA_COLORS (string join : $e | string replace -a 'di=' 'di=1;' | string replace 'hd=' 'hd=1;' | string replace 'ex=' 'ex=1;')

    # --- other tools that read LS_COLORS (GNU ls, tree, fd, ...) ------------------
    set -gx LS_COLORS "rs=0:fi=0:mh=0:ca=0:di=1;$c1:tw=1;$c1:ow=1;$c1:st=1;$c1:ex=1;$c2:ln=$c3:pi=$c3:so=$c3:do=$c3:bd=$c3:cd=$c3:su=$c3:sg=$c3:or=4;$c2:mi=4;$c2"

    # --- grep ---------------------------------------------------------------------
    set -gx GREP_COLORS "ms=1;$c1:mc=1;$c1:sl=:cx=:fn=$c2:ln=$c3:bn=$c3:se=$c3"

    # --- git: every colour git uses, passed as environment settings ---------------
    # (GIT_CONFIG_COUNT/KEY/VALUE act like `git -c`, so ~/.gitconfig is not touched)
    set -l g1 "#$pal[1]"
    set -l g2 "#$pal[2]"
    set -l g3 "#$pal[3]"
    set -l git \
        color.diff.context normal         color.diff.meta "$g3 bold"       color.diff.frag $g3 \
        color.diff.func $g3                color.diff.old $g2               color.diff.new $g1 \
        color.diff.commit $g2              color.diff.whitespace "$g2 reverse" \
        color.diff.oldMoved "$g2 bold"     color.diff.newMoved "$g1 bold" \
        color.diff.oldMovedAlternative "$g2 ul"       color.diff.newMovedAlternative "$g1 ul" \
        color.diff.oldMovedDimmed "$g2 dim"           color.diff.newMovedDimmed "$g1 dim" \
        color.diff.oldMovedAlternativeDimmed "$g2 dim ul" color.diff.newMovedAlternativeDimmed "$g1 dim ul" \
        color.diff.contextDimmed "normal dim" color.diff.oldDimmed "$g2 dim" color.diff.newDimmed "$g1 dim" \
        color.diff.contextBold "normal bold"  color.diff.oldBold "$g2 bold" color.diff.newBold "$g1 bold" \
        color.status.header normal         color.status.added $g1           color.status.updated $g1 \
        color.status.changed $g2           color.status.untracked $g3       color.status.branch "$g1 bold" \
        color.status.nobranch "$g2 bold"   color.status.localBranch $g1     color.status.remoteBranch $g3 \
        color.status.unmerged "$g2 bold" \
        color.branch.current "$g1 bold"    color.branch.local normal        color.branch.remote $g3 \
        color.branch.upstream $g3          color.branch.plain normal \
        color.decorate.branch "$g1 bold"   color.decorate.remoteBranch "$g3 bold" color.decorate.tag "$g2 bold" \
        color.decorate.stash $g3           color.decorate.HEAD "$g1 bold"   color.decorate.grafted $g3 \
        color.decorate.symbol $g3 \
        color.grep.context normal          color.grep.filename $g2          color.grep.function $g3 \
        color.grep.lineNumber $g3          color.grep.column $g3            color.grep.match "$g1 bold" \
        color.grep.matchContext "$g1 bold" color.grep.matchSelected "$g1 bold" color.grep.selected normal \
        color.grep.separator $g3 \
        color.interactive.prompt "$g1 bold" color.interactive.header "$g3 bold" color.interactive.help $g3 \
        color.interactive.error "$g2 bold" \
        color.remote.hint $g3              color.remote.warning $g2         color.remote.success $g1 \
        color.remote.error "$g2 bold"      color.push.error "$g2 bold"      color.transport.rejected "$g2 bold" \
        color.advice.hint $g3              color.blame.repeatedLines $g3    color.blame.highlightRecent $g3 \
        log.graphColors "$g1,$g2,$g3"
    set -l old (set -n | string match -r '^GIT_CONFIG_(KEY|VALUE)_\d+$')
    set -q old[1]; and set -e -g $old
    set -l n 0
    for i in (seq 1 2 (count $git))
        set -gx GIT_CONFIG_KEY_$n $git[$i]
        set -gx GIT_CONFIG_VALUE_$n $git[(math $i + 1)]
        set n (math $n + 1)
    end
    set -gx GIT_CONFIG_COUNT $n

    # --- prompt: a Starship config for this shell only ----------------------------
    # The standard colour names are redefined as logo colours, so every Starship
    # module (git, languages, errors...) uses them instead of its own.
    mkdir -p $dir
    printf '%s\n' \
        'palette = "logo"' \
        '' \
        '[palettes.logo]' \
        "c1 = \"#$pal[1]\"" \
        "c2 = \"#$pal[2]\"" \
        "c3 = \"#$pal[3]\"" \
        "green = \"#$pal[1]\"" \
        "cyan = \"#$pal[1]\"" \
        "red = \"#$pal[2]\"" \
        "yellow = \"#$pal[2]\"" \
        "blue = \"#$pal[3]\"" \
        "purple = \"#$pal[3]\"" \
        "bright-green = \"#$pal[1]\"" \
        "bright-cyan = \"#$pal[1]\"" \
        "bright-red = \"#$pal[2]\"" \
        "bright-yellow = \"#$pal[2]\"" \
        "bright-blue = \"#$pal[3]\"" \
        "bright-purple = \"#$pal[3]\"" \
        "white = \"#$bright\"" \
        "bright-white = \"#$bright\"" \
        '' \
        '[directory]' \
        'style = "bold c1"' \
        '' \
        '[character]' \
        'success_symbol = "[❯](bold c1)"' \
        'error_symbol = "[✗](bold c2)"' \
        '' \
        '[git_branch]' \
        'style = "bold c2"' \
        '' \
        '[git_status]' \
        'style = "bold c3"' \
        '' \
        '[username]' \
        'style_user = "bold c2"' \
        '' \
        '[hostname]' \
        'style = "bold c3"' \
        '' \
        '[cmd_duration]' \
        'style = "bold c3"' > $cfg
    set -gx STARSHIP_CONFIG $cfg

    # remove palette files left by shells that are no longer running
    for f in $dir/starship-*.toml
        set -l pid (string replace -r '.*starship-(\d+)\.toml$' '$1' -- $f)
        if test "$pid" != "$fish_pid"; and not test -d /proc/$pid
            rm -f $f
        end
    end
end
