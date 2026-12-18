function __liv_logo_browse --description 'Look through the logos: next, previous, show on the desktop, remove'
    set -l lib (__liv_lib)
    set -l walls ($lib/settings get wallpapers_dir)
    # __liv_logo_browse                  every logo, by name
    # __liv_logo_browse NAME             start at that logo (part of the name is enough)
    # __liv_logo_browse --since 2h       logos added in the last 2 hours, newest first
    #             --since 30m / 3d / 2w     minutes, hours, days, weeks
    #             --since today / yesterday / monday / "3 days ago"
    #             --since 2026-12-01 / "2026-12-13 14:00"
    # __liv_logo_browse --last 5         the 5 most recently added logos, newest first
    # The two can be combined. "Added" = when the photo was converted to a logo.
    # Keys: Enter or n = next, p = previous, c = compare the terminal and desktop
    # versions side by side, o = the original photo (press c or o again to go back),
    # w = show its 150-column wallpaper on the desktop, d = remove from the terminal,
    # b = remove from both, q = quit.
    argparse h/help 's/since=' 'l/last=' -- $argv
    or return 2
    if set -q _flag_help
        functions __liv_logo_browse | string match -r '^\s+# .*' | string replace -r '^\s+# ' ''
        return 0
    end

    set -l files ~/.config/fastfetch/logos/*.txt
    set -l timed 0
    if set -q _flag_since; or set -q _flag_last
        set timed 1
        # newest first: "<seconds since 1970> <path>" sorted, then the path kept
        set files (for f in $files; printf '%s %s\n' (stat -c %Y $f) $f; end | sort -rn | string replace -r '^\d+ ' '')
    end

    if set -q _flag_since
        set -l now (date +%s)
        set -l from
        set -l m (string match -r '^(\d+)\s*(m|min|h|d|w)$' -- $_flag_since)
        if set -q m[1]
            switch $m[3]
                case m min
                    set from (math "$now - $m[2] * 60")
                case h
                    set from (math "$now - $m[2] * 3600")
                case d
                    set from (math "$now - $m[2] * 86400")
                case w
                    set from (math "$now - $m[2] * 604800")
            end
        else
            set -l when $_flag_since
            # `date` reads "today" as right now; here today/yesterday start at midnight
            switch (string lower -- $when)
                case today
                    set when "today 00:00"
                case yesterday
                    set when "yesterday 00:00"
            end
            set from (date -d "$when" +%s 2>/dev/null)
            if test -z "$from"
                echo "__liv_logo_browse: don't understand --since '$_flag_since' (try 2h, 3d, yesterday, 2026-12-01)" >&2
                return 2
            end
        end
        set -l kept
        for f in $files
            test (stat -c %Y $f) -ge $from; and set -a kept $f
        end
        set files $kept
    end

    if set -q _flag_last
        if not string match -qr '^[1-9]\d*$' -- $_flag_last
            echo "__liv_logo_browse: --last needs a number above 0, not '$_flag_last'" >&2
            return 2
        end
        set files $files[1..(math "min($_flag_last, "(count $files)")")]
    end

    set -l n (count $files)
    if test $n -eq 0
        echo "No logos added in that time."
        return 1
    end
    set -l k 1
    if set -q argv[1]
        # start at the logo asked for: exact name, else start of a name, else part of one
        set -l want (string lower -- (string replace -r '\.txt$' '' -- (basename -- $argv[1])))
        set -l names (for f in $files; string lower -- (basename $f .txt); end)
        set -l hits
        for test in exact start part
            set hits
            for i in (seq (count $names))
                switch $test
                    case exact
                        test "$names[$i]" = "$want"; and set -a hits $i
                    case start
                        string match -q -- "$want*" $names[$i]; and set -a hits $i
                    case part
                        string match -q -- "*$want*" $names[$i]; and set -a hits $i
                end
            end
            set -q hits[1]; and break
        end
        if not set -q hits[1]
            set -l where ""
            test $timed = 1; and set where " in that selection"
            echo "__liv_logo_browse: no logo called '$argv[1]'$where" >&2
            return 1
        else if set -q hits[2]
            echo "__liv_logo_browse: '$argv[1]' matches "(count $hits)" logos:" >&2
            for i in $hits[1..12]
                echo "  "(basename $files[$i] .txt) >&2
            end
            return 1
        end
        set k $hits[1]
    end
    set -l view text          # text, compare (c) or photo (o)
    while test $k -ge 1 -a $k -le (count $files)
        set -l f $files[$k]
        set -l name (basename $f .txt)
        set n (count $files)
        test $view != text; and $lib/logo-compare --clear
        clear
        set -l info "[$k/$n] $name"
        switch $view
            case compare
                $lib/logo-compare $f
            case photo
                $lib/logo-compare $f --photo
        end
        if test $view = text
            cat $f
            echo
        else if test -e $walls/$name.png
            set info "$info   terminal: yes   desktop: yes"
        else
            set info "$info   terminal: yes   desktop: no"
        end
        if test $timed = 1
            set info "$info   added "(__logo_age (stat -c %Y $f))
        end
        echo $info
        read -P "Enter/n = next  p = previous  c = compare  o = photo  w = on the desktop  d = remove from terminal  b = remove both  q = quit : " ans
        switch (string lower -- $ans)
            case '' n
                set k (math $k + 1)
            case p
                if test $k -gt 1
                    set k (math $k - 1)
                else
                    echo "This is the first one."
                    sleep 1
                end
            case c o
                set -l want compare
                test $ans = o; and set want photo
                $lib/logo-compare --clear
                if test $view = $want
                    set view text
                else
                    set view $want
                end
            case w
                # the slideshow has to be on to show a picture; starting it saves your wallpaper
                if test "$($lib/wall name)" = "liv: off"
                    $lib/wall on >/dev/null; or begin; sleep 2; continue; end
                end
                if $lib/wall set $name >/dev/null
                    echo "On the desktop: $name (liv slideshow pause keeps it there)"
                end
                sleep 1.5
            case d
                if __liv_logo_drop $f
                    set -e files[$k]          # the next one moves into this place
                end
                sleep 1.5
            case b
                if __liv_drop_both $f </dev/null
                    set -e files[$k]
                end
                sleep 1.5
            case q
                break
            case '*'
                echo "Unknown key '$ans'."
                sleep 1
        end
    end
    test $view != text; and $lib/logo-compare --clear
end

# "5 min ago", "3 h ago", "2 days ago", or the date for anything older than a week
function __logo_age -a t
    set -l s (math (date +%s) - $t)
    if test $s -lt 60
        echo "just now"
    else if test $s -lt 3600
        echo (math -s0 "$s / 60")" min ago"
    else if test $s -lt 86400
        echo (math -s0 "$s / 3600")" h ago"
    else if test $s -lt 604800
        echo (math -s0 "$s / 86400")" days ago"
    else
        date -d @$t '+%Y-%m-%d'
    end
end
