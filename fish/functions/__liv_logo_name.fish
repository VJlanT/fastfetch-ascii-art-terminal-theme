function __liv_logo_name --description 'Show the name of the logo shown in this terminal'
    set -l f $__logo_current
    test -z "$f"; and set f (cat ~/.cache/fastfetch-logo-current-name 2>/dev/null)
    if test -z "$f"
        echo "No logo shown yet. Open a new tab first."
        return 1
    end
    echo (basename $f .txt)
end
