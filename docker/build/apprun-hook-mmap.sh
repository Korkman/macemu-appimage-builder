#! /bin/sh
{
	# fix SheepShaver startup: test for and change vm.mmap_min_addr if not set to 0,
	# give instructions for permanent solution. advise not to use it.
	
	set -eu
	
	if [ "${skipMmapChecks:-no}" = "yes" ]
	then
		export MACEMU_MMAP_CHECK=0
	fi

	_count=$#
	while [ "$_count" -gt 0 ]
	do
		_arg="$1"
		shift
		_count=$((_count - 1))
		case "$_arg" in
			--no-mmap-check)
				export MACEMU_MMAP_CHECK=0
				;;
			--mmap-mode=ask|--mmap-mode=only-app|--mmap-mode=all-until-exit|--mmap-mode=all-until-reboot|--mmap-mode=skip)
				export MACEMU_MMAP_MODE="${_arg#--mmap-mode=}"
				;;
			--su-elevator=sudo|--su-elevator=pkexec)
				export MACEMU_SU_ELEVATOR="${_arg#--su-elevator=}"
				;;
			--mmap-mode=*|--su-elevator=*)
				echo "mmap-hook: invalid option: $_arg" >&2
				;;
			*)
				set -- "$@" "$_arg"
				;;
		esac
	done
	
	if [ "${1:-nada}" = "--help" ]
	then
		echo "  --mmap-mode=ask|only-app|all-until-exit|all-until-reboot|skip"
		echo "    Pick the low memory choice without the dialog. only-app runs SheepShaver with"
		echo "    CAP_SYS_RAWIO only; all-until-exit and all-until-reboot change system settings;"
		echo "    skip starts SheepShaver without changes. ask always shows the dialog. Default: the"
		echo "    choice saved with \"Remember this choice\" (~/.config/SheepShaver/appimage-mmap-mode), else ask."
		echo "  --su-elevator=sudo|pkexec (MACEMU_SU_ELEVATOR)"
		echo "    Force the elevation tool. Default: pkexec, then sudo."
		echo "  --no-mmap-check (MACEMU_MMAP_CHECK=0)"
		echo "    Skip the mmap_min_addr and SELinux checks (same as MACEMU_MMAP_CHECK=0)."
		return
	fi

	if [ "${MACEMU_MMAP_CHECK:-1}" = "0" ]
	then
		return
	fi
	
	# CAP_SYS_RAWIO (bit 17) lets SheepShaver mmap below vm.mmap_min_addr
	mmapRawioGranted() {
		_capEff=$(sed -n 's/^CapEff:[[:space:]]*//p' /proc/self/status)
		[ $(( (0x$_capEff >> 17) & 1 )) -eq 1 ]
	}
	
	# ask the launcher (AppRun.sh) when SELinux blocks low memory mmap, or when vm.mmap_min_addr
	# is not 0 and CAP_SYS_RAWIO is missing. The launcher works out what exactly needs changing.
	_mmapPrompt=0
	if command -v selinuxenabled > /dev/null && selinuxenabled && sestatus -b | grep -E "mmap_low_allowed\\s+off" > /dev/null
	then
		_mmapPrompt=1
	fi
	
	if [ "$(cat /proc/sys/vm/mmap_min_addr)" != "0" ] && ! mmapRawioGranted
	then
		_mmapPrompt=1
	fi
	
	if [ "$_mmapPrompt" = "1" ]
	then
		export MACEMU_MMAP_PROMPT=1
	fi
	
	return
}
