# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# disable flow control
# <C-S> normally pauses terminal output
# <C-Q> resumes it
# this line makes <C-S> & <C-Q> pass through normally instead
[[ -t 0 ]] && stty -ixon

for file in ~/.dotfiles/.{exports,}; do
    [ -r "$file" ] && [ -f "$file" ] && source "$file"
done
unset file

# HISTSIZE set in .exports
export SAVEHIST=$HISTSIZE
export HISTFILE=~/.zsh_history

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# remove duplicate PATH entries
#export PATH="$(echo "$PATH" | tr ':' '\n' | awk '!seen[$0]++' | paste -s -d ':')"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
zstyle :omz:update mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# from https://github.com/TamCore/autoupdate-oh-my-zsh-plugins
# turn off the "Upgrading custom plugins" message since i'm using using p10k's instant prompt
# ZSH_CUSTOM_AUTOUPDATE_QUIET=true

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(aliases autoupdate command-not-found copybuffer copyfile copypath encode64 eza fzf-tab genpass git-commit isodate nmap pip procs python rsync rust safe-paste ssh ssh-agent systemd timer vi-mode virtualenv zoxide)

export ZSH_COMPDUMP=$HOME/.cache/oh-my-zsh/.zcompdump-$HOST-$ZSH_VERSION

# eza
zstyle :omz:plugins:eza git-status yes
zstyle :omz:plugins:eza header     yes
zstyle :omz:plugins:eza icons      yes
zstyle :omz:plugins:eza show-group no

# ssh-agent
# zstyle :omz:plugins:ssh-agent lifetime 1h
zstyle :omz:plugins:ssh-agent lazy     yes

source $ZSH/oh-my-zsh.sh

unalias 1
unalias 2
unalias 3
unalias 4
unalias 5
unalias 6
unalias 7
unalias 8
unalias 9
unalias l
unalias lsa
# unalias _ # alias for sudo

alias -- -='z -'
alias aliases='als'

for file in ~/.dotfiles/.{aliases,}; do
    [[ -r "$file" ]] && [[ -f "$file" ]] && source "$file"
done
unset file

exit_session() {
    . "$HOME/.zsh_logout"
}
trap exit_session EXIT SIGHUP SIGQUIT SIGKILL SIGALRM SIGTERM


# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# dedup PATH
# also put unix paths before windows paths, but keep relative order
export PATH=$(
    tr ':' '\n' <<< "$PATH" \
    | awk '
        !seen[$0]++ {
            if (substr($0, 1, 7) != "/mnt/c/") {
                print $0
            } else {
                win_paths[idx++] = $0
            }
        }
        END {
            for (i = 0; i < idx; i++) {
                print win_paths[i]
            }
        }' \
    | paste -s -d':'
)

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
