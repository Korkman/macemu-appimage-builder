#! /bin/sh
{
	# keep the terminal open after the emulator exits (MACEMU_PAUSE_AFTER_RUN=1)
	# legacy name pauseAfterExecution=yes is still honored

	set -eu

	if [ "${pauseAfterExecution:-no}" = "yes" ]
	then
		export MACEMU_PAUSE_AFTER_RUN=1
	fi

	_count=$#
	while [ "$_count" -gt 0 ]
	do
		_arg="$1"
		shift
		_count=$((_count - 1))
		case "$_arg" in
			--help)
				echo "  --pause-after-run (MACEMU_PAUSE_AFTER_RUN=1)"
				echo "    Wait for Enter after the emulator exits."
				set -- "$@" "$_arg"
				;;
			--pause-after-run)
				export MACEMU_PAUSE_AFTER_RUN=1
				;;
			*)
				set -- "$@" "$_arg"
				;;
		esac
	done
}
