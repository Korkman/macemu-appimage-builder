#!/bin/sh
# Apply the emulator patches, in order, to the macemu source tree in the current directory.
# Fuzz is disabled so a hunk is never placed on a loosely matching context.
# Patches are stacked: release-held-keys.patch must apply before xtest-key-reset.patch.
set -eu

PATCH_DIR="${1:-/build}"

for patch_file in release-held-keys.patch xtest-key-reset.patch xtest-key-reset-sdl2.patch; do
	if ! patch -p1 --fuzz=0 --no-backup-if-mismatch -s < "$PATCH_DIR/$patch_file"; then
		echo "ERROR: $patch_file does not apply to upstream HEAD $(git rev-parse --short HEAD 2>/dev/null || echo '(unknown)')." >&2
		echo "Regenerate it against the current source (see docker/build/*.patch)." >&2
		exit 1
	fi
done
