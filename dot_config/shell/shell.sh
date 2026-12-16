#!/usr/bin/env bash

alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

alias ls="ls --color=auto"
alias ll='ls -lahF'
alias lh='ls -ldF .*'
alias la='ls -A'
alias l='ls -CF'

alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'

alias rsmv='\rsync -avhPR --remove-source-files'
alias wget='\wget --hsts-file=$XDG_DATA_HOME/wget-hsts'
# adb は ANDROID_USER_HOME を見ず $HOME/.android を使うため HOME を差し替える
alias adb='HOME="$XDG_DATA_HOME/android" adb'

# Vim
alias vim='VIMINIT=":source $XDG_CONFIG_HOME/vim/vimrc" vim'

mkcd() {
	mkdir "$1" && cd "$1" || exit
}

bwx() {
	local status_json session

	if ! command -v bw >/dev/null 2>&1; then
		echo "bw not found" >&2
		return 1
	fi

	if [ -n "${BW_SESSION:-}" ]; then
		status_json=$(bw status --session "$BW_SESSION" 2>/dev/null) || status_json=""
	else
		status_json=$(bw status 2>/dev/null) || status_json=""
	fi

	case "$status_json" in
	*'"status":"unlocked"'* | *'"status": "unlocked"'*)
		return 0
		;;
	*'"status":"unauthenticated"'* | *'"status": "unauthenticated"'*)
		session=$(bw login --raw) || return
		;;
	*)
		session=$(bw unlock --raw) || return
		;;
	esac

	export BW_SESSION="$session"
}

set-window-title() {
	local title="$1"

	if [ -z "$title" ]; then
		title=${USER}@${HOST}
	fi
	echo -ne "\033]0; $title \007"
}
