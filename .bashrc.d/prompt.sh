case $- in
	*i*) ;;
	*) return ;;
esac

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

case ${PROMPT_COMMAND-} in
	__setprompt|__setprompt\;*) ;;
	'') PROMPT_COMMAND=__setprompt ;;
	*)
		# Array hooks each get the original exit status.
		if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 1) )); then
			PROMPT_COMMAND=(__setprompt "${PROMPT_COMMAND[@]}")
		else
			PROMPT_COMMAND="__setprompt; $PROMPT_COMMAND"
		fi
		;;
esac
