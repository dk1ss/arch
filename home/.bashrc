#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '
alias matugen-update='matugen image ~/Pictures/wallpapers/img.jpg --type scheme-monochrome'
eval "$(starship init bash)"
alias matugen-mono='matugen image ~/Pictures/wallpapers/img.jpg --type scheme-monochrome'
~/.config/figlet/banner.sh
export PATH="$HOME/.cargo/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
