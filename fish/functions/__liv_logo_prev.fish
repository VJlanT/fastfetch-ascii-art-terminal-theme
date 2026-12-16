function __liv_logo_prev --description 'Show the previous logo in the rotation now (and in new shells after it)'
    set -l files (find ~/.config/fastfetch/logos -maxdepth 1 -name '*.txt' | sort)
    set -l n (count $files)
    if test $n -eq 0
        echo "No logos found."
        return 1
    end
    set -l idx (cat ~/.cache/fastfetch-logo-index 2>/dev/null; or echo 0)
    # the logo on screen is position idx-1, so the previous one is idx-2 (wrapping around)
    echo (math "($idx - 2 + 2 * $n) % $n") > ~/.cache/fastfetch-logo-index
    fish_greeting
end
