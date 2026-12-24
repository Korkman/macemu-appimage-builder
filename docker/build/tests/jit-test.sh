#! /bin/bash
# Builds jit-test.cpp against the compiled SheepShaver objects and runs it.
# usage: jit-test.sh regular|lowmem [ SHEEPSHAVER_UNIX_DIR ]
set -eu

HERE=$(dirname "$(readlink -f "$0")")
VARIANT="$1"
cd "${2:-/usr/local/src/macemu/SheepShaver/src/Unix}"

if ! grep -q -- '-DUSE_JIT' Makefile; then
	case "$(uname -m)" in
		x86_64|i?86) echo "FAILED: SheepShaver was built without JIT" >&2; exit 1 ;;
	esac
	echo "JIT test: skipped, no JIT on this platform"
	exit
fi

makevar() { sed -n "s/^$1 *= *//p" Makefile; }
FLAGS=(-O1 -w -std=gnu++17 -fpermissive -no-pie)
[ "$VARIANT" != lowmem ] || FLAGS+=(-DEXPECT_PAGE_ZERO)
# see run_block() in jit-test.cpp
[ -z "$(g++ -dM -E -x c++ /dev/null | grep -w __x86_64__)" ] || FLAGS+=(-ffixed-r15)
OBJS=()
for obj in ppc-cpu ppc-decode ppc-execute ppc-translate ppc-dyngen ppc-jit ppc-dis basic-dyngen jit-cache \
	ieeefp mathlib utils-cpuinfo sigsegv vm_alloc; do
	OBJS+=("obj/$obj.o")
done

OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
# word splitting is intended for the flags from the Makefile
# shellcheck disable=SC2046
g++ "${FLAGS[@]}" -I. -I../include -I../CrossPlatform -I../kpx_cpu/include -I../kpx_cpu/src \
	$(makevar CPPFLAGS) $(makevar DEFS) "$HERE/jit-test.cpp" "${OBJS[@]}" \
	$(grep -oE -m1 -- '-Wl,-T,ldscripts/[^ ]*' Makefile || true) -lpthread -o "$OUT/jit-test"
timeout 300 "$OUT/jit-test"
