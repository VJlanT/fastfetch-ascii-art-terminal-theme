function logo-drop --description 'Remove a logo (default: the one shown last) and its photo. Both go to the Trash, so they can be restored from Dolphin.'
    set -l f $argv[1]
    if test -z "$f"
        set f (cat ~/.cache/fastfetch-logo-current-name 2>/dev/null)
    end
    if test -z "$f"; or not test -f "$f"
        echo "Nothing to remove: logo not found."
        return 1
    end
    set -l name (basename $f .txt)

    # the photo it came from, plus any duplicate copies (name-1.jpg, name-2.jpeg, ...)
    set -l photos
    for p in ~/Pictures/logos-in/done/*
        set -l base (basename $p)
        set -l stem (string replace -r '\.(?i:jpe?g)$' '' -- $base)
        if test "$stem" != "$base"; and string match -q -r -- '^'(string escape --style=regex -- $name)'(-[0-9]+)?$' $stem
            set -a photos $p
        end
    end

    gio trash $f; or return 1
    # remember what was removed, so logo-undo can bring it back
    printf '%s\n' $f $photos > ~/.cache/logo-last-drop
    echo "Removed logo $name"
    if test (count $photos) -gt 0
        gio trash $photos
        for p in $photos
            echo "Removed photo "(basename $p)
        end
    else
        echo "(no photo found for $name in ~/Pictures/logos-in/done)"
    end
    echo "Both are in the Trash if you change your mind."
end
