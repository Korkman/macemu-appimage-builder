#! /bin/sh
{
	# i386 and x86_64 (LOWMEM_SETUP=y): SheepShaver maps low memory there. Checks whether vm.mmap_min_addr or
	# SELinux block that and tells AppRun.sh to start the launcher, which offers solutions.
	# x86_64 also has SheepShaver-lowmem, a slower binary which works without low memory (mode "patched").
	# Other platforms get apprun-hook-mmap-compat.sh instead.
	
	set -eu
	
	_self=$(readlink -f "$0")
	_lowmemBinary=0
	if [ -e "${_self%/*}/usr/bin/SheepShaver-lowmem" ]
	then
		_lowmemBinary=1
	fi
	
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
			--mmap-mode=patched)
				if [ "$_lowmemBinary" = "1" ]
				then
					export MACEMU_MMAP_MODE=patched
				else
					echo "mmap-hook: this build has no patched binary, ignored: $_arg" >&2
				fi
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
		if [ "$_lowmemBinary" = "1" ]
		then
			echo "  --mmap-mode=ask|patched|only-app|all-until-exit|all-until-reboot"
		else
			echo "  --mmap-mode=ask|only-app|all-until-exit|all-until-reboot|skip"
		fi
		echo "    Pick the low memory choice without the dialog. only-app runs SheepShaver with"
		echo "    CAP_SYS_RAWIO only; all-until-exit and all-until-reboot change system settings;"
		if [ "$_lowmemBinary" = "1" ]
		then
			echo "    patched always runs the patched, slightly slower SheepShaver, which needs no changes."
		else
			echo "    skip starts SheepShaver without changes."
		fi
		echo "    ask shows the dialog whenever low memory is blocked. Default: the choice saved with"
		echo "    \"Do not show this again\" (~/.config/SheepShaver/appimage-mmap-mode), else ask."
		echo "  --su-elevator=sudo|pkexec (MACEMU_SU_ELEVATOR)"
		echo "    Force the elevation tool. Default: pkexec, then sudo."
		echo "  --no-mmap-check (MACEMU_MMAP_CHECK=0)"
		if [ "$_lowmemBinary" = "1" ]
		then
			echo "    Never ask. Runs the patched SheepShaver if low memory is blocked."
		else
			echo "    Skip the mmap_min_addr and SELinux checks."
		fi
		return
	fi

	if [ "$_lowmemBinary" = "1" ] && [ "${MACEMU_MMAP_MODE:-auto}" = "patched" ]
	then
		# chosen explicitly, so it applies even if low memory is allowed
		export MACEMU_MMAP_PROMPT=1
		return
	fi
	if [ "${MACEMU_MMAP_CHECK:-1}" = "0" ] && [ "$_lowmemBinary" = "0" ]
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
		if [ "${MACEMU_MMAP_CHECK:-1}" = "0" ]
		then
			# no dialog wanted, but the regular binary cannot start
			export MACEMU_MMAP_MODE=patched
		fi
	fi
	
	return
}
