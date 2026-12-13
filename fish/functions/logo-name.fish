function logo-name --description 'Show the name of the logo the greeting displayed last'
    set -l f (cat ~/.cache/fastfetch-logo-current-name 2>/dev/null)
    if test -z "$f"
        echo "No logo shown yet. Open a new tab first."
        return 1
    end
    echo (basename $f .txt)
end
