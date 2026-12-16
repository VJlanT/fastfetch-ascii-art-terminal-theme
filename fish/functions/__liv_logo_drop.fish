function __liv_logo_drop --description 'Remove a logo from the terminal only (liv remove --terminal)'
    set -l lib (__liv_lib)
    $lib/art-drop shell $argv
end
