if status is-interactive
    set -g fish_greeting
    set -g fish_color_command brmagenta
    set -g fish_color_autosuggestion brblack
    alias ll 'ls -lah --color=auto'
    alias gs 'git status -sb'
    alias nd 'noctis doctor'
    if type -q starship
        starship init fish | source
    end
end
