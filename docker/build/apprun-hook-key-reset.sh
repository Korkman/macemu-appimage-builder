#! /bin/sh
{
	# SDL sometimes receives phantom key presses when the window is created or focused.
	# MACEMU_FIX_PHANTOM_KEYS selects the workaround (default: set-repeat).

	set -eu

	_count=$#
	while [ "$_count" -gt 0 ]
	do
		_arg="$1"
		shift
		_count=$((_count - 1))
		case "$_arg" in
			--help)
				echo "  --fix-phantom-keys=MODE (MACEMU_FIX_PHANTOM_KEYS=MODE)"
				echo "    Work around SDL receiving phantom key presses when the window is created or focused."
				echo "    MODE is one of:"
				echo "      set-repeat (default): turn off X server autorepeat while the emulator runs,"
				echo "                            restore the original setting on exit"
				echo "      send-key: release all keys the X server reports as held, via XTest,"
				echo "                and drop keyboard input until those releases arrive"
				echo "                (KWin may ask for remote control permission)"
				echo "      none: disable the workaround"
				set -- "$@" "$_arg"
				;;
			--fix-phantom-keys=*)
				_mode="${_arg#--fix-phantom-keys=}"
				case "$_mode" in
					set-repeat|send-key|none)
						export MACEMU_FIX_PHANTOM_KEYS="$_mode"
						;;
					*)
						echo "Invalid --fix-phantom-keys mode: '$_mode' (use set-repeat, send-key or none)" >&2
						exit 1
						;;
				esac
				;;
			*)
				set -- "$@" "$_arg"
				;;
		esac
	done
}
