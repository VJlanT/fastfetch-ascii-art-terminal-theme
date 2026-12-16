function liv --description 'living-ascii in a few letters: liv ? for the list'
    # One short command for everything: the desktop (wall), the terminal logos
    # (logo-*) and the phone inbox. liv alone opens or closes the sidebar.
    # A word liv does not know goes to wall as it is (liv preset save X = wall preset save X).
    set -l cmd $argv[1]
    set -l rest $argv[2..-1]
    # liv -b, liv --b: the same as liv b
    string match -qr '^--?[a-z?]' -- "$cmd"; and set cmd (string replace -r '^--?' '' -- $cmd)

    switch "$cmd"
        case ''
            wall panel $rest
        case '?' h help
            echo "liv: living-ascii in a few letters    (liv alone: open or close the sidebar)

  desktop
    n / p            next / previous wallpaper
    s NAME           show this one (part of the name is enough)
    sh               show the logo of this terminal on the desktop
    w                name of the wallpaper on screen
    st               what is on screen, and when it changes
    ls               every wallpaper
    e 10m            change every 10 minutes (m, h, d)
    z / g            stay on this one / go again
    o r | o n        random order / by name
    on / off         slideshow on / off (off: your old wallpaper back)
    lv on | lv off   living wallpaper (drawn live as ASCII) / still pictures

  effects
    r                a new random mix now   (r on, r off, r calm on|off)
    f                every setting   (f NAME: one, f NAME VALUE: change it)
    pr               saved configurations: pr s NAME save, pr c NAME check
                     (on now, kept), pr x uncheck (your settings back),
                     pr r a random one (pr r all: anything), pr d NAME delete

  remove
    d [NAME]         remove a wallpaper (the terminal logo stays)
    ld [NAME]        remove a terminal logo (the wallpaper stays)
    dd [NAME]        remove both
    u                undo the last removal
    rs [NAME]        bring one back from the Trash (no NAME: the list)

  terminal logos
    l                name of the logo in this terminal
    ln / lp          next / previous logo
    b                browse the logos   (b NAME, b -s 2h, b -l 5)
    bw               browse the wallpapers
    c [NAME]         terminal logo and wallpaper side by side

  phone
    i                fetch from Drive, name them, into logos-in
    is               what is waiting in Drive

  other
    t                test mode   (t on FOLDER, t n, t p, t off)
    all              every command of living-ascii, not only liv
    anything else    goes to wall: liv help-wall shows everything wall knows"
        case help-wall
            wall help
        case all cmds commands
            wall commands
        # desktop
        case n
            wall next $rest
        case p
            wall prev $rest
        case s
            wall set $rest
        case sh
            wall shell $rest
        case w
            wall name $rest
        case st
            wall status $rest
        case ls
            wall list $rest
        case e
            wall every $rest
        case z
            wall pause $rest
        case g
            wall resume $rest
        case o
            switch "$rest[1]"
                case r
                    set rest[1] random
                case n
                    set rest[1] name
            end
            wall order $rest
        case lv
            wall live $rest
        # effects
        case r
            if test (count $rest) -eq 0
                wall random now
            else
                wall random $rest
            end
        case f
            wall fx $rest
        case pr
            switch "$rest[1]"
                case s
                    set rest[1] save
                case u
                    set rest[1] use
                case c
                    set rest[1] check
                case x
                    set rest[1] uncheck
                case d
                    set rest[1] delete
                case r
                    set rest[1] random
            end
            wall preset $rest
        # remove
        case d
            wall drop $rest
        case ld
            logo-drop $rest
        case dd
            drop-both $rest
        case u
            logo-undo $rest
        case rs
            logo-restore $rest
        # terminal logos
        case l
            logo-name
        case ln
            logo-next
        case lp
            logo-prev
        case b
            logo-browse $rest
        case bw
            wall browse $rest
        case c
            if test (count $rest) -eq 0
                set rest (logo-name); or return 1
            end
            logo-compare $rest
        # phone
        case i
            logo-inbox name $rest
        case is
            logo-inbox status $rest
        # other
        case t
            switch "$rest[1]"
                case n
                    set rest[1] next
                case p
                    set rest[1] prev
            end
            wall test $rest
        case '*'
            wall $argv
    end
end
