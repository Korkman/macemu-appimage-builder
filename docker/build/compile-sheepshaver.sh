#! /bin/bash
# Compiles SheepShaver in /usr/local/src/macemu. Used for both the regular and the low memory redirecting binary,
# so they are always built with the same options.
# Reads SDL, SKIP_BINCUE, SKIP_VHD, SKIP_NATMEM and LOWMEM_REDIRECT from the environment.
set -eu

cd /usr/local/src/macemu/SheepShaver
make links
cd src/Unix
NO_CONFIGURE=1 ./autogen.sh

OPTS=(--with-x --without-esd --with-vdeplug)
#OPTS+=(--enable-standalone-gui) # combining the standalone gui with bincue breaks the build
[ "$SDL" != 3 ] || OPTS+=(--with-sdl3)
[ "$SKIP_BINCUE" = y ] || OPTS+=(--with-bincue)
[ "$SKIP_VHD" = y ] || OPTS+=(--with-libvhd)
[ "$SKIP_NATMEM" = y ] || OPTS+=(--enable-addressing=direct,0x10000000)
# needs the branch lowmem-redirect of https://github.com/Korkman/macemu, which is part of its branch appimage
[ "${LOWMEM_REDIRECT:-n}" != y ] || OPTS+=(--enable-lowmem-redirect)
LIBS=-ldl ./configure "${OPTS[@]}"

# hotfix: remove this obsolete include to support bincue with SDL3
sed -i 's/#include <SDL_audio.h>//g' /usr/local/src/macemu/BasiliskII/src/bincue.cpp

# the compiler uses this instead of the current time
export SOURCE_DATE_EPOCH="$(/build/source-date.sh)"
make -j "$(nproc)"
strip SheepShaver
