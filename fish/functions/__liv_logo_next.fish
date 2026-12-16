function __liv_logo_next --description 'Show the next logo in the rotation now (and in new shells after it)'
    set -l files (find ~/.config/fastfetch/logos -maxdepth 1 -name '*.txt' | sort)
    set -l n (count $files)
    if test $n -eq 0
        echo "No logos found."
        return 1
    end
    set -l idx (cat ~/.cache/fastfetch-logo-index 2>/dev/null; or echo 0)
    # the greeting shows position idx % n and then stores the following position,
    # so setting idx to the position we want makes the greeting show it now
    echo (math "$idx % $n") > ~/.cache/fastfetch-logo-index
    fish_greeting
end
