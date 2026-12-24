#! /bin/sh
{
	# replaces apprun-hook-mmap.sh in builds which need no low memory setup (LOWMEM_SETUP=n).
	# drops its options, so existing shortcuts and scripts keep working.
	
	set -eu
	
	unset MACEMU_MMAP_PROMPT
	
	_count=$#
	while [ "$_count" -gt 0 ]
	do
		_arg="$1"
		shift
		_count=$((_count - 1))
		case "$_arg" in
			--no-mmap-check|--mmap-mode=*|--su-elevator=*)
				echo "mmap-hook: $_arg is no longer needed, ignored" >&2
				;;
			*)
				set -- "$@" "$_arg"
				;;
		esac
	done
	
	return
}
