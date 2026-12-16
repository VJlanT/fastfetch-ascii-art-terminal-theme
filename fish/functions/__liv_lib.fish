function __liv_lib --description 'Where the internal programs of living-ascii are (not on the PATH)'
    if test -x ~/.local/lib/living-ascii/wall
        echo ~/.local/lib/living-ascii
    else                                     # straight from the repo
        path resolve (status filename) | path dirname | path dirname | path dirname | read -l repo
        echo $repo/bin
    end
end
