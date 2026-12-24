#!/bin/sh
# Apply emulator patches, in order, to the macemu source tree in the current directory.
# usage: apply-patches.sh [ PATCH_DIR [ common | lowmem ] ]
#   common: patches for every build
#   lowmem: patches for the second SheepShaver x86_64 binary, on top of "common"
# Moved code is always accepted. If the lines around a change differ, the patch is applied with fuzz and a warning.
# If the changed lines themselves differ, the script stops.
# Patches are stacked: release-held-keys.patch must apply before xtest-key-reset.patch.
# sheepshaver-linux-x86_64-jit.patch must apply before sheepshaver-linux-x86_64-lowmem.patch.
set -eu

PATCH_DIR="${1:-/build}"

case "${2:-common}" in
	common) PATCHES="release-held-keys.patch xtest-key-reset.patch xtest-key-reset-sdl2.patch sheepshaver-x86_64-jit-r15.patch" ;;
	lowmem) PATCHES="sheepshaver-linux-x86_64-jit.patch sheepshaver-linux-x86_64-lowmem.patch" ;;
	*) echo "Invalid patch set: '$2' (use common or lowmem)" >&2; exit 1 ;;
esac

apply() {
	patch -p1 --batch --forward --no-backup-if-mismatch "$@"
}

for patch_file in $PATCHES; do
	if apply --fuzz=0 --dry-run -s < "$PATCH_DIR/$patch_file" > /dev/null 2>&1; then
		apply --fuzz=0 -s < "$PATCH_DIR/$patch_file"
	elif apply --fuzz=2 --dry-run -s < "$PATCH_DIR/$patch_file" > /dev/null 2>&1; then
		echo "WARNING: $patch_file does not match upstream exactly, applying it with fuzz. Check and regenerate it (see docker/build/PATCHES.md)." >&2
		apply --fuzz=2 < "$PATCH_DIR/$patch_file"
	else
		# show which hunks fail, without leaving a half patched tree
		apply --fuzz=2 --dry-run < "$PATCH_DIR/$patch_file" >&2 || true
		echo "ERROR: $patch_file does not apply to upstream HEAD $(git rev-parse --short HEAD 2>/dev/null || echo '(unknown)')." >&2
		echo "Regenerate it against the current source (see docker/build/PATCHES.md)." >&2
		exit 1
	fi
done
