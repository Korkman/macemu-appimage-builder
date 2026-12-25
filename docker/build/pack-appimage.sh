#! /bin/bash
# Packs ./AppDir as $1.AppImage. Builds of the same input result in the same file: all file times are the time of the
# macemu commit, and permissions do not depend on the umask used for the checkout.
# Reads RELEASE_UPDATE_INFO and LXDEPLOY_ARCH from the environment.
set -eu
set -o pipefail

NAME="$1"
export SOURCE_DATE_EPOCH="$(/build/source-date.sh)"
chmod -R u=rwX,go=rX AppDir
find AppDir -exec touch --no-dereference --date="@$SOURCE_DATE_EPOCH" {} +

# lets AppImage tools find updates (releases only)
if [ -n "${RELEASE_UPDATE_INFO:-}" ]
then
	export LDAI_UPDATE_INFORMATION="$RELEASE_UPDATE_INFO|$NAME-$LXDEPLOY_ARCH.AppImage.zsync"
fi
export LDAI_RUNTIME_FILE=/usr/local/share/appimage-runtime
export LDAI_OUTPUT="$NAME.AppImage"
/usr/local/bin/linuxdeploy.appdir/usr/bin/linuxdeploy-plugin-appimage --appdir AppDir
touch --date="@$SOURCE_DATE_EPOCH" "$NAME.AppImage"
