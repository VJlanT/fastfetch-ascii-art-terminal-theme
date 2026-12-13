function logo-browse --description 'Look through every logo; press d to remove the one on screen'
    set -l files ~/.config/fastfetch/logos/*.txt
    set -l n (count $files)
    set -l k 0
    for f in $files
        set k (math $k + 1)
        clear
        cat $f
        echo
        echo "[$k/$n] "(basename $f .txt)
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
