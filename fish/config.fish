set fish_greeting ネオンフィッシュ

# Aliases
alias fishload "source ~/.config/fish/config.fish"
alias tmuxinit "set TERM tmux-256color && tmux"
alias clear "TERM=xterm /usr/bin/clear"
alias g git
alias ls "ls -p -G"
alias la "ls -A"
alias ll "ls -l"
alias lla "ll -A"
alias c clear
alias m aerc
alias news eilmeldung
alias neomail neomutt
alias gif ascii-image-converter
alias art "php artisan"
alias pint "./vendor/bin/pint"
alias notes "cd ~/Library/Mobile\ Documents/iCloud~md~obsidian/Documents/バッシュ"
command -qv vim && alias vim nvim
alias v vim
alias l hledger
alias z zoxide
alias p "~/puffin -v3"
alias matrix "cmatrix -K '' -abk -C cyan"

alias twt taskwarrior-tui
alias tw task
alias twa "task add "
alias tmw timew
alias tmws "timew start "
alias tmwc "timew continue "
alias tmwp "timew stop"
alias tmwm "timew modify "
alias tmwst "timew summary :ids today"
alias tmwsy "timew summary :ids yesterday"
alias tmwsw "timew summary :ids week"
alias tmwsm "timew summary :ids month"
alias tmwsq "timew summary :ids quarter"
alias tmwsum "timew summary :ids "

# FZF
fzf --fish | source
alias f "fd --type f --strip-cwd-prefix --hidden --follow --exclude .git | fzf --border --preview 'bat --color=always --style=header,grid --line-range :500 {}' --preview-window '~3' --print0 | xargs -0 -o nvim"
# alias finder "open -R $(fzf --height 40%)"
# open . --> This can just open the current directory (pwd) in Finder

if type -q eza
    alias ll "eza -l -g --icons"
    alias lla "ll -a"
end

function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

set -gx PATH bin $PATH
set -gx PATH ~/bin $PATH
set -gx PATH ~/.local/bin $PATH

function fish_user_key_bindings
    fish_vi_key_bindings
end

# Tmux
fish_add_path $HOME/.tmux/plugins/t-smart-tmux-session-manager/bin

# NodeJS
set -gx PATH node_modules/.bin $PATH

# NVM (nvm-sh is bash-only: run it in bash, then import the env it leaves behind)
set -gx NVM_DIR $HOME/.nvm

function nvm --description 'Node Version Manager (nvm-sh via bash)'
    if not test -s $NVM_DIR/nvm.sh
        echo "nvm: $NVM_DIR/nvm.sh not found" >&2
        return 1
    end
    set -l envfile (mktemp)
    bash -c 'source "$NVM_DIR/nvm.sh" --no-use; nvm "$@"; rc=$?; env -0 > "$0"; exit $rc' $envfile $argv
    set -l code $status
    set -l imported
    for line in (string split0 < $envfile)
        set -l kv (string split -m 1 = -- $line)
        switch $kv[1]
            case PATH MANPATH
                set -gx $kv[1] (string split : -- $kv[2])
                set -a imported $kv[1]
            case NVM_BIN NVM_INC
                set -gx $kv[1] $kv[2]
                set -a imported $kv[1]
        end
    end
    for var in MANPATH NVM_BIN NVM_INC
        contains $var $imported; or set -e $var
    end
    rm -f $envfile
    return $code
end

complete -c nvm -f -n __fish_use_subcommand -a 'install uninstall use exec run current ls ls-remote version version-remote deactivate alias unalias install-latest-npm reinstall-packages which cache unload'
complete -c nvm -f -n '__fish_seen_subcommand_from use uninstall exec run which' -a '(path basename $NVM_DIR/versions/node/v* 2>/dev/null) system default node lts/\*'

function __nvm_find_nvmrc
    set -l dir $PWD
    while true
        test -f $dir/.nvmrc; and echo $dir/.nvmrc; and return 0
        test "$dir" = /; and return 1
        set dir (path dirname $dir)
    end
end

function __nvm_auto_use --on-variable PWD
    status is-interactive; or return
    test -s $NVM_DIR/nvm.sh; or return
    set -l nvmrc (__nvm_find_nvmrc)
    if test -n "$nvmrc"
        test "$nvmrc" = "$__nvm_active_rc"; and return
        set -g __nvm_active_rc $nvmrc
        nvm use --silent; or echo "nvm: run 'nvm install' for $nvmrc" >&2
    else if set -q __nvm_active_rc
        set -e __nvm_active_rc
        test -s $NVM_DIR/alias/default; and nvm use --silent default
    end
end

if status is-interactive; and test -s $NVM_DIR/alias/default
    set -l want (string trim < $NVM_DIR/alias/default | string replace -r '^v' '')
    set -l bins $NVM_DIR/versions/node/v$want/bin $NVM_DIR/versions/node/v$want.*/bin
    if string match -qr '^[0-9.]+$' -- $want; and set -q bins[1]
        set -l bin (printf '%s\n' $bins | sort -V | tail -n 1)
        set -gx NVM_BIN $bin
        set -gx NVM_INC (path dirname $bin)/include/node
        fish_add_path -gPm $bin
    else
        nvm use --silent default
    end
end
__nvm_auto_use
# Herd
# fish_add_path -U $HOME/Library/Application\ Support/Herd/bin/

# Load API secrets from encrypted file
if test -f ~/.config/fish/secrets.fish
    source ~/.config/fish/secrets.fish
end

# π ---------------------------------------------------------//
# // :: THEME
# // : ----------------------------------------------------- #}
set -U fish_prompt_pwd_dir_length 50
set -U theme_display_user yes

set -U tide_left_prompt_items vi_mode os pwd git
set -U tide_right_prompt_items status cmd_duration context jobs node python rustc java php ruby go kubectl toolbox terraform aws nix_shell crystal time
set -U tide_left_prompt_frame_enabled false
set -U tide_right_prompt_frame_enabled false
set -U tide_left_prompt_suffix \ue0b0
set -U tide_left_prompt_separator_diff_color \ue0b0
set -U tide_left_prompt_separator_same_color \ue0b1
set -U tide_right_prompt_prefix \ue0b2
set -U tide_right_prompt_separator_diff_color \ue0b2
set -U tide_right_prompt_separator_same_color \ue0b3
set -U tide_prompt_add_newline_before true
set -U tide_prompt_pad_items true
set -U tide_prompt_icon_connection ' '
set -U tide_prompt_min_cols 34
set -U tide_prompt_color_frame_and_connection 6C6C6C
set -U tide_prompt_color_separator_same_color 949494

set -U tide_os_bg_color fede5d
set -U tide_os_color 000000
set -U tide_os_icon 👽 - 碌- バッシュ
#set -U tide_os_icon 👽

set -U tide_pwd_bg_color 463465
set -U tide_pwd_color 463465
set -U tide_pwd_color_truncated_dirs 00ffff
set -U tide_pwd_color_dirs 03edf9
set -U tide_pwd_color_anchors e5fe5d
set -U tide_pwd_icon_home 🔮
set -U tide_pwd_icon 💀

set -U tide_vi_mode_bg_color_default 5f3fff
set -U tide_vi_mode_color_default ffffff
set -U tide_vi_mode_icon_default 󰊠
set -U tide_vi_mode_bg_color_insert ff00ff
set -U tide_vi_mode_color_insert ffffff
set -U tide_vi_mode_icon_insert ⛧
set -U tide_vi_mode_bg_color_replace 038AF9
set -U tide_vi_mode_color_replace ffffff
set -U tide_vi_mode_icon_replace 󱥒
set -U tide_vi_mode_bg_color_visual 03edf9
set -U tide_vi_mode_icon_visual 

set -U tide_git_bg_color 72f1b8
set -U tide_git_bg_color_unstable ff8b39
set -U tide_git_bg_color_urgent 8086b7
set -U tide_git_color_operation ffffff
set -U tide_git_icon 
#
set -U tide_status_bg_color 191726
set -U tide_status_bg_color_failure fe4450
set -U tide_status_color 72f1b8
set -U tide_status_color_failure ffffff
set -U tide_status_icon  ╶┄┄
set -U tide_status_icon_failure 

set -U tide_cmd_duration_bg_color fede5d

set -U tide_node_bg_color 7ee787
set -U tide_php_bg_color 3F59FF
set -U tide_php_color ffefae

set -U tide_time_bg_color ff7edb
set -U tide_time_color 191726

zoxide init fish | source

# bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

# pnpm
set -gx PNPM_HOME "$HOME/Library/pnpm"
if test "$PATH[1]" != "$PNPM_HOME/bin"
    set -gx PATH "$PNPM_HOME/bin" $PATH
end
# pnpm end
