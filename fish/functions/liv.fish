function liv --description 'living-ascii in one command: liv help for the list'
    # The liv program does everything (bin/liv). Here only what has to happen in this
    # very shell: the terminal logo (next / prev show it here and recolour the prompt,
    # name reads this terminal's), and browsing the logos.
    switch "$argv[1]"
        case logo
            switch "$argv[2]"
                case next
                    __liv_logo_next; return
                case prev
                    __liv_logo_prev; return
                case name
                    __liv_logo_name; return
            end
        case browse
            if contains -- --logos $argv
                __liv_logo_browse (string match -v -- --logos $argv[2..-1]); return
            end
    end
    command liv $argv
end
