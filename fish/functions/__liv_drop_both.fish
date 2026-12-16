function __liv_drop_both --description 'Remove a logo from the terminal AND its wallpaper from the desktop (default: the logo shown last in a terminal)'
    set -l lib (__liv_lib)
    $lib/art-drop both $argv
end
