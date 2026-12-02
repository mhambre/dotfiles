#!/bin/bash

case $- in
	*i*) ;;
	*) return ;;
esac

for homebrew_prefix in /opt/homebrew /home/linuxbrew/.linuxbrew; do
	if [[ -d "$homebrew_prefix/bin" && ":$PATH:" != *":$homebrew_prefix/bin:"* ]]; then
		export PATH="$homebrew_prefix/bin:$homebrew_prefix/sbin:$PATH"
	fi
done
unset homebrew_prefix

#################
## Global Prep ##
#################
if [ -f /etc/bashrc ]; then
	 . /etc/bashrc
fi

if [ -f /usr/share/bash-completion/bash_completion ]; then
	. /usr/share/bash-completion/bash_completion
elif [ -f /etc/bash_completion ]; then
	. /etc/bash_completion
fi

#####################
## Default Exports ##
#####################
export HISTFILESIZE=10000
export HISTSIZE=500
export HISTCONTROL=erasedups:ignoredups:ignorespace
shopt -s checkwinsize
shopt -s histappend
if [[ -t 0 ]]; then
	stty -ixon
fi
bind "set completion-ignore-case on"
bind "set show-all-if-ambiguous On"

# Set the default editor
export EDITOR=$(command -v nvim >/dev/null 2>&1 && echo nvim || echo vim)
export VISUAL=$(command -v nvim >/dev/null 2>&1 && echo nvim || echo vim)

# Colors for ls and grep* 
export CLICOLOR=1
export LS_COLORS='no=00:fi=00:di=00;34:ln=01;36:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:ex=01;32:*.tar=01;31:*.tgz=01;31:*.arj=01;31:*.taz=01;31:*.lzh=01;31:*.zip=01;31:*.z=01;31:*.Z=01;31:*.gz=01;31:*.bz2=01;31:*.deb=01;31:*.rpm=01;31:*.jar=01;31:*.jpg=01;35:*.jpeg=01;35:*.gif=01;35:*.bmp=01;35:*.pbm=01;35:*.pgm=01;35:*.ppm=01;35:*.tga=01;35:*.xbm=01;35:*.xpm=01;35:*.tif=01;35:*.tiff=01;35:*.png=01;35:*.mov=01;35:*.mpg=01;35:*.mpeg=01;35:*.avi=01;35:*.fli=01;35:*.gl=01;35:*.dl=01;35:*.xcf=01;35:*.xwd=01;35:*.ogg=01;35:*.mp3=01;35:*.wav=01;35:*.xml=00;31:'
alias grep="/usr/bin/grep $GREP_OPTIONS"
unset GREP_OPTIONS

# Color for manpages in less
export LESS_TERMCAP_mb=$'\E[01;31m'
export LESS_TERMCAP_md=$'\E[01;31m'
export LESS_TERMCAP_me=$'\E[0m'
export LESS_TERMCAP_se=$'\E[0m'
export LESS_TERMCAP_so=$'\E[01;44;33m'
export LESS_TERMCAP_ue=$'\E[0m'
export LESS_TERMCAP_us=$'\E[01;32m'

############
## Prompt ##
############
__prompt_segment()
{
	local color=$1 label=$2 value=${3-} text_color=${4:-30}
	local background=$((color + 10))
	local slash='\' dollar='$' backtick='`'

	# Keep branch and environment names literal during prompt expansion.
	value=${value//[[:cntrl:]]/?}
	if shopt -q promptvars || [[ -o posix ]]; then
		value=${value//"$slash"/"$slash$slash$slash$slash"}
		value=${value//"$dollar"/"$slash$slash$dollar"}
		value=${value//"$backtick"/"$slash$slash$backtick"}
	else
		value=${value//"$slash"/"$slash$slash"}
	fi

	if [[ -n $previous_segment_color ]]; then
		PS1+="\[\e[${previous_segment_color};${background}m\]"
	else
		input_color=${input_color:-$color}
		PS1+="\[\e[${color}m\]${start_cap}"
	fi
	PS1+="\[\e[${text_color};${background}m\] ${label}${value} "
	previous_segment_color=$color
}

__prompt_end_strip()
{
	local end_cap=$1
	PS1+="\[\e[0;${previous_segment_color}m\]${end_cap}\[\e[0m\]"
	previous_segment_color=''
}

__setprompt()
{
	local status=$?
	local error venv repo branch total file_count
	local input_color='' previous_segment_color='' start_cap=''

	PS1=''
	if [[ -n ${VIRTUAL_ENV-} ]]; then
		venv=${VIRTUAL_ENV%/}
		__prompt_segment 32 '  ' "${venv##*/}"
	fi

	if [[ -n ${SSH_CONNECTION-}${SSH_CLIENT-}${SSH2_CLIENT-} ]]; then
		__prompt_segment 96 '  \u@\h'
	else
		__prompt_segment 96 '  \u'
	fi
	__prompt_segment 90 '  \w' '' 37

	if repo=$(git rev-parse --show-toplevel 2>/dev/null); then
		branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) ||
			branch=$(git rev-parse --short HEAD 2>/dev/null) || branch=HEAD
		__prompt_segment 33 '󰊢  ' "${repo##*/}    ${branch}"
	else
		total=$(LC_ALL=C command ls -lah | command sed -n '1s/^total //p')
		file_count=$(command ls -A1q | command wc -l)
		__prompt_segment 32 '  ' "${total:-?}    $((file_count))"
	fi

	__prompt_end_strip ''
	if (( status != 0 )); then
		case $status in
			1) error='General error' ;;
			2) error='Usage or syntax error' ;;
			126) error='Cannot execute command' ;;
			127) error='Command not found' ;;
			130) error='Interrupted' ;;
			129|13[1-7]) error="Signal $((status - 128))" ;;
			*) error='' ;;
		esac
		PS1+=' '
		start_cap=''
		__prompt_segment 91 "  Exit ${status}${error:+ · ${error}}"
		__prompt_end_strip ''
	fi

	PS1+="\n  \[\e[${input_color}m\]┗▶\[\e[0m\] "
	PS2='\[\e[96m\]›\[\e[0m\] '
	PS3='Please enter a number from above list: '
}

PROMPT_COMMAND='__setprompt; history -a'

# Loads individual ~/.bashrc.d files
if [ -d ~/.bashrc.d ]; then
    for file in ~/.bashrc.d/*.sh; do
        [ -r "$file" ] && . "$file"
    done
    unset file
fi

############# BELOW IS FOR SCRIPTS TO APPEND TO #############
