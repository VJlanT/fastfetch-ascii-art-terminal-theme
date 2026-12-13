function logo-browse --description 'Look through the logos; press d to remove the one on screen'
    # logo-browse                  every logo, by name
    # logo-browse --since 2h       logos added in the last 2 hours, newest first
    #             --since 30m / 3d / 2w     minutes, hours, days, weeks
    #             --since today / yesterday / monday / "3 days ago"
    #             --since 2026-12-01 / "2026-12-13 14:00"
    # logo-browse --last 5         the 5 most recently added logos, newest first
    # The two can be combined. "Added" = when the photo was converted to a logo.
    argparse h/help 's/since=' 'l/last=' -- $argv
    or return 2
    if set -q _flag_help
        functions logo-browse | string match -r '^\s+# .*' | string replace -r '^\s+# ' ''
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
                echo "logo-browse: don't understand --since '$_flag_since' (try 2h, 3d, yesterday, 2026-12-01)" >&2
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
            echo "logo-browse: --last needs a number above 0, not '$_flag_last'" >&2
            return 2
        end
        set files $files[1..(math "min($_flag_last, "(count $files)")")]
    end

    set -l n (count $files)
    if test $n -eq 0
        echo "No logos added in that time."
        return 1
    end
    set -l k 0
    for f in $files
        set k (math $k + 1)
        clear
        cat $f
        echo
        set -l info "[$k/$n] "(basename $f .txt)
        if test $timed = 1
            set info "$info   added "(__logo_age (stat -c %Y $f))
        end
        echo $info
        read -P "Enter = next   d = remove this one   q = quit : " ans
        switch $ans
            case d D
                logo-drop $f
                sleep 1
            case q Q
                break
        end
    end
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
