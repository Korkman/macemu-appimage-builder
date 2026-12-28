ARG DISTRO=debian/eol:bullseye
ARG MACEMU_SOURCE="git"
ARG LOWMEM_BINARY="n"
FROM $DISTRO AS buildenv

ENV DEBIAN_FRONTEND='noninteractive'

# download dependencies
# retry transient download failures (e.g. 404s from flaky CDN edges)
RUN echo 'Acquire::Retries "10";' > /etc/apt/apt.conf.d/99retries
# bullseye security packages moved to the archive (debian/eol:bullseye, i386); no-op on other distros
RUN if [ -f /etc/apt/sources.list ]; then sed -i 's#http://deb.debian.org/debian-security#http://archive.debian.org/debian-security#' /etc/apt/sources.list; fi
# packages as they were at this time (e.g. 20261225T120000Z), empty for the current ones
ARG SNAPSHOT=""
RUN if [ -n "$SNAPSHOT" ]; then \
	sed -i -E \
		-e "s#http://(archive|security|ports)\.ubuntu\.com/ubuntu(-ports)?/?#https://snapshot.ubuntu.com/ubuntu/$SNAPSHOT/#" \
		-e "s#^deb http://(archive|deb)\.debian\.org/#deb http://snapshot.debian.org/archive/debian-archive/$SNAPSHOT/#" \
		/etc/apt/sources.list && \
	echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/50snapshot && \
	! grep -E '^deb ' /etc/apt/sources.list | grep -v "$SNAPSHOT"; \
fi
# The snapshots of Ubuntu need https, but the image has no certificates yet. apt still checks the signatures.
RUN apt-get -o Acquire::https::Verify-Peer=false update && \
	apt-get -o Acquire::https::Verify-Peer=false -y --no-install-recommends install ca-certificates
RUN apt-get -y --no-install-recommends install \
	# for macemu \
	git \
	automake gcc \
	libgtk2.0-dev \
	# gdk-pixbuf-query-loaders for bundle-gtk2.sh \
	libgdk-pixbuf2.0-bin \
	libvdeplug-dev \
	uuid-dev \
	# for xen \
	bin86 bcc liblzma-dev  \
	iasl libncurses5-dev \
	wget libaio-dev libyajl-dev \
	libfdt-dev \
	# required for prefs editor (not pulled otherwise in debian:buster) \
	gvfs libgail-common libatk-adaptor \
	# include gtk gail and theme engines \
	gtk2-engines \
	# for git \
	ca-certificates \
	# some build-essentials \
	gettext build-essential git make cmake autoconf automake libtool pkg-config \
;

RUN apt-get -y --no-install-recommends install \
	# fixes: https://github.com/Korkman/macemu-appimage-builder/issues/18 \
	libthai0 \
;

RUN apt-get -y --no-install-recommends install \
	# required to build bII on arm64
	libmpfr-dev \
;

RUN apt-get -y --no-install-recommends install \
	# clipboard manipulation tools to clear clipboards on launch \
	xsel \
;

# libsdl2-dev 
#	# for appimage \
#	fuse3 libfuse2 \
# only for specific compile flags
#	x11proto-xf86dga-dev \
#	libxxf86dga-dev \
#	libsdl1.2-dev \

ARG SKIP_VHD="n"
ARG PACKAGING="linuxdeploy"
ARG LXDEPLOY_ARCH=""

# get some architecture "variables" going
SHELL [ "/bin/bash", "-c" ]
# copy only essential files from build directory (improves caching)
COPY build/detect-archdir.sh /build/
RUN /build/detect-archdir.sh && echo "ARCHDIR: $(</ARCHDIR)"

# download xen (libvhd source)
WORKDIR /usr/local/src/xen
# python2 for xen
RUN [ "$SKIP_VHD" = y ] || apt-get -y --no-install-recommends install python2 python2-dev || apt-get -y --no-install-recommends install python python-dev
# instant "python-is-python2" (missing in ubuntu:jammy)
RUN [ "$SKIP_VHD" = y ] || if [ -e /usr/bin/python2 ] && [ ! -e /usr/bin/python ]; then ln -s /usr/bin/python2 /usr/bin/python; fi
# added for attempting to compile libvhd on Xen arm64:
RUN [ "$SKIP_VHD" = y ] || apt-get -y --no-install-recommends install libfdt-dev
# xen 4.12 was the last to ship with blktap2, which contained libvhd (last commit of stable-4.12)
RUN [ "$SKIP_VHD" = y ] || (git init -q . && \
	git remote add origin https://xenbits.xen.org/git-http/xen.git && \
	git fetch --depth 1 origin efea4bdbd183e1f1e3cbb2b33623680419199542 && \
	git checkout -q FETCH_HEAD)
# compile libvhd from Xen
WORKDIR /usr/local/src/xen/tools
RUN [ "$SKIP_VHD" = y ] || ./configure
WORKDIR /usr/local/src/xen/tools/blktap2/vhd/lib
# patch Makefile to allow some impurities
RUN [ "$SKIP_VHD" = y ] || (mv Makefile Makefile.strict && cat Makefile.strict | sed 's/-Werror/-Wno-error/g' > Makefile && rm Makefile.strict)
# build xentools libvhd
RUN [ "$SKIP_VHD" = y ] || make -j $(nproc)
RUN [ "$SKIP_VHD" = y ] || DESTDIR=/usr/lib make install
RUN [ "$SKIP_VHD" = y ] || cp /usr/local/src/xen/tools/blktap2/include/*.h /usr/local/include/

# GitHub sometimes refuses downloads for a moment. wget does not retry on these errors by default
RUN echo "retry_on_http_error = 429,500,502,503,504" >> /etc/wgetrc

# download linuxdeploy (AppImage builder)
WORKDIR /usr/local/bin
# empty: latest version, checksum not checked
ARG LINUXDEPLOY_URL=""
ARG LINUXDEPLOY_SHA256=""
RUN [ "$PACKAGING" != "linuxdeploy" ] || ( \
	wget "${LINUXDEPLOY_URL:-https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-$LXDEPLOY_ARCH.AppImage}" -O linuxdeploy && \
	if [ -n "$LINUXDEPLOY_SHA256" ]; then echo "$LINUXDEPLOY_SHA256  linuxdeploy" | sha256sum -c; fi \
)
# the runtime is the part of an AppImage which mounts and starts it
ARG RUNTIME_URL=""
ARG RUNTIME_SHA256=""
RUN [ "$PACKAGING" != "linuxdeploy" ] || ( \
	wget "${RUNTIME_URL:-https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-${LXDEPLOY_ARCH/i386/i686}}" -O /usr/local/share/appimage-runtime && \
	if [ -n "$RUNTIME_SHA256" ]; then echo "$RUNTIME_SHA256  /usr/local/share/appimage-runtime" | sha256sum -c; fi \
)
# extract linuxdeploy to use it without FUSE within build process
RUN [ "$PACKAGING" != "linuxdeploy" ] || ( \
	chmod a+x ./linuxdeploy && \
	./linuxdeploy --appimage-extract && \
	rm ./linuxdeploy && \
	mv squashfs-root linuxdeploy.appdir && \
	ln -s /usr/local/bin/linuxdeploy.appdir/AppRun /usr/local/bin/linuxdeploy \
)

# compile libdecor: SDL needs it for title bars on Wayland compositors without server-side
# decorations (GNOME). Neither focal nor bullseye packages it. The cairo plugin draws them;
# the GTK3 plugin must stay off, it conflicts with GTK2 in the same process.
RUN apt-get -y --no-install-recommends install \
	meson ninja-build libwayland-dev wayland-protocols libdbus-1-dev libcairo2-dev libpango1.0-dev
WORKDIR /usr/local/src/libdecor
RUN git clone --depth 1 --branch 0.2.5 https://gitlab.freedesktop.org/libdecor/libdecor.git .
RUN meson setup build --prefix=/usr/local --libdir=lib --buildtype=release -Ddemo=false -Dgtk=disabled -Ddbus=enabled \
	&& ninja -C build install && ldconfig

ARG SDL="2"
WORKDIR /usr/local/src/sdl

# compile SDL2
RUN [ "$SDL" != 2 ] || git clone --depth 1 --branch release-2.32.10 https://github.com/libsdl-org/SDL .
RUN [ "$SDL" != 2 ] || apt-get -y --no-install-recommends install libasound2-dev libpulse-dev libaudio-dev libjack-dev \
	libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev \
	libxss-dev libxtst-dev libgl1-mesa-dev libdbus-1-dev \
	libudev-dev libgles2-mesa-dev libegl1-mesa-dev libibus-1.0-dev \
	fcitx-libs-dev libsamplerate0-dev libsndio-dev libwayland-dev \
	libxkbcommon-dev libdrm-dev libgbm-dev
RUN [ "$SDL" != 2 ] || ./configure
RUN [ "$SDL" != 2 ] || make -j $(nproc)
RUN [ "$SDL" != 2 ] || make install

# compile SDL3
RUN [ "$SDL" != 3 ] || git clone --depth 1 --branch release-3.4.22 https://github.com/libsdl-org/SDL .
# dependency list from official guide
RUN [ "$SDL" != 3 ] || apt-get -y --no-install-recommends install build-essential git make \
	pkg-config cmake ninja-build gnome-desktop-testing libasound2-dev libpulse-dev \
	libaudio-dev libfribidi-dev libjack-dev libsndio-dev libx11-dev libxext-dev \
	libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev libxtst-dev \
	libxkbcommon-dev libdrm-dev libgbm-dev libgl1-mesa-dev libgles2-mesa-dev \
	libegl1-mesa-dev libdbus-1-dev libibus-1.0-dev libudev-dev libthai-dev libusb-1.0-0-dev \
	libwayland-dev
# lower / discard these dependencies for Ubuntu Focal
RUN [ "$SDL" != 3 ] || (apt info liburing-dev > /dev/null \
	&& apt-get -y --no-install-recommends install liburing-dev \
	|| echo "WARNING: no liburing-dev")
RUN [ "$SDL" != 3 ] || (apt info libpipewire-0.3-dev > /dev/null \
	&& apt-get -y --no-install-recommends install libpipewire-0.3-dev \
	|| apt-get -y --no-install-recommends install libpipewire-0.2-dev)
# build
RUN [ "$SDL" != 3 ] || (cmake -S . -B build -DSDL_TESTS=OFF && cmake --build build --parallel $(nproc))
RUN [ "$SDL" != 3 ] || (cmake --install build --prefix /usr/local)

# install SDL2
#RUN apt-get -y --no-install-recommends install libsdl2-dev

# download appdir-lint.sh & deps
WORKDIR /usr/local/bin
ARG PKG2APPIMAGE_COMMIT="master"
RUN wget "https://github.com/AppImage/pkg2appimage/raw/$PKG2APPIMAGE_COMMIT/appdir-lint.sh" -O appdir-lint.sh && chmod a+x appdir-lint.sh
RUN wget "https://github.com/AppImage/pkg2appimage/raw/$PKG2APPIMAGE_COMMIT/excludelist" -O excludelist
RUN apt-get -y --no-install-recommends install desktop-file-utils libfile-mimeinfo-perl

RUN mkdir /output
WORKDIR /usr/local/src



# local macemu source
FROM buildenv AS buildenv-src-local
COPY build/macemu /usr/local/src/macemu
WORKDIR /usr/local/src/macemu



# download macemu (BasiliskII and SheepShaver source)
FROM buildenv AS buildenv-src-git
ARG MACEMU_GIT_ARGS="--depth 1 --branch appimage https://github.com/Korkman/macemu"
# not used by the command, but a new value repeats it instead of using the cached result
ARG MACEMU_COMMIT=""
RUN git clone $MACEMU_GIT_ARGS macemu
WORKDIR /usr/local/src/macemu



# basilisk2 thread
FROM buildenv-src-$MACEMU_SOURCE AS buildenv-basilisk2
ARG SKIP_VHD="n"
ARG SKIP_BINCUE="n"
ARG PACKAGING="linuxdeploy"
ARG SDL="2"

# compile BasiliskII
WORKDIR /usr/local/src/macemu/BasiliskII/src/Unix
RUN NO_CONFIGURE=1 ./autogen.sh
RUN \
	LIBS=-ldl ./configure \
	$([ "$SDL" = 3 ] && echo -n "--with-sdl3" || echo -n "") \
	--enable-sdl-video=yes \
	--enable-sdl-audio=yes \
	$([ "$SKIP_BINCUE" = y ] && echo -n "" || echo -n "--with-bincue") \
	$([ "$SKIP_VHD" = y ] && echo -n "" || echo -n "--with-libvhd") \
	--with-x \
	--without-esd \
	--with-vdeplug \
;

# it's either SDL or those, SDL being the more commonly preferred gfx output
#	--enable-xf86-dga \
#	--enable-xf86-vidmode \
#	--enable-fbdev-dga \

# hotfix: remove this obsolete include to support bincue with SDL3
RUN sed -i 's/#include <SDL_audio.h>//g' /usr/local/src/macemu/BasiliskII/src/bincue.cpp

COPY build/source-date.sh /build/
RUN SOURCE_DATE_EPOCH="$(/build/source-date.sh)" make -j $(nproc)
RUN strip BasiliskII
RUN make install DESTDIR=AppDir

# package BasiliskII
WORKDIR /build
COPY build/version-macemu-appimage-builder /build/
COPY build/generate-version-files.sh /build/
RUN /build/generate-version-files.sh

WORKDIR /usr/local/src/macemu/BasiliskII/src/Unix

RUN cp /build/version-* AppDir/usr/local/share/

# base build files referenced in linuxdeploy
COPY build/bundle-gtk2.sh     /build/bundle-gtk2.sh
COPY build/BasiliskII.desktop /build/BasiliskII.desktop
COPY build/BasiliskII.png     /build/BasiliskII.png
COPY build/AppRun.sh          /build/AppRun.sh
# extra files added to AppDir
# replaces the older file from the macemu source, see MACEMU_KEYCODES in AppRun.sh
COPY build/keycodes AppDir/usr/local/share/BasiliskII/keycodes
COPY build/com.github.korkman.macemu.basiliskii.appdata.xml AppDir/usr/share/metainfo/
COPY build/BasiliskIIGUI.png         AppDir/usr/share/icons/
COPY build/BasiliskII.desktop.in     AppDir/BasiliskII.desktop.in
COPY build/BasiliskIIGUI.desktop.in  AppDir/BasiliskIIGUI.desktop.in

RUN APPDIR=./AppDir /build/bundle-gtk2.sh
# libdecor plugin (loaded at runtime, see LIBDECOR_PLUGIN_DIR in AppRun.sh)
RUN mkdir -p AppDir/usr/lib/libdecor AppDir/usr/share/doc/libdecor && \
	cp -r /usr/local/lib/libdecor/plugins-1 AppDir/usr/lib/libdecor/ && \
	cp /usr/local/src/libdecor/LICENSE AppDir/usr/share/doc/libdecor/
COPY build/apprun-hook-help.sh AppDir/apprun-hooks/05-apprun-hook-help.sh
COPY build/apprun-hook-install.sh AppDir/apprun-hooks/10-apprun-hook-install.sh
COPY build/apprun-hook-clear-clip.sh AppDir/apprun-hooks/20-apprun-hook-clear-clip.sh
COPY build/apprun-hook-key-reset.sh AppDir/apprun-hooks/25-apprun-hook-key-reset.sh
COPY build/apprun-hook-pause.sh AppDir/apprun-hooks/30-apprun-hook-pause.sh
RUN [ "$PACKAGING" != "linuxdeploy" ] || linuxdeploy \
	--appdir AppDir \
	--desktop-file=/build/BasiliskII.desktop \
	--icon-file=/build/BasiliskII.png \
	--custom-apprun /build/AppRun.sh \
	--executable ./BasiliskII \
	--executable /usr/bin/xsel \
	--library /usr/local/lib/libdecor-0.so.0 \
	--deploy-deps-only AppDir/usr/lib/libdecor/plugins-1/libdecor-cairo.so \
	--library /usr/lib/$(</ARCHDIR)libpango-1.0.so.0 \
	--library /usr/lib/$(</ARCHDIR)libpangoft2-1.0.so.0 \
	--library /usr/lib/$(</ARCHDIR)libpangocairo-1.0.so.0 \
	--library /usr/lib/$(</ARCHDIR)libthai.so.0 \
	--library /usr/lib/$(</ARCHDIR)libthai.so.0.3.1 \
	--library /usr/lib/$(</ARCHDIR)gtk-2.0/modules/libatk-bridge.so \
	--library /usr/lib/$(</ARCHDIR)gtk-2.0/modules/libferret.so \
	--library /usr/lib/$(</ARCHDIR)gtk-2.0/modules/libgail.so \
	--library /usr/lib/$(</ARCHDIR)gvfs/libgvfscommon.so \
	2>&1 | tee /tmp/linuxdeploy-BasiliskII \
;
# pack, copy and lint. Not named UPDATE_INFORMATION: linuxdeploy reads that too and fails if it is empty
ARG RELEASE_UPDATE_INFO=""
ARG LXDEPLOY_ARCH=""
COPY build/pack-appimage.sh /build/
RUN [ "$PACKAGING" != "linuxdeploy" ] || ( \
	echo "Packaging with linuxdeploy" && \
	RELEASE_UPDATE_INFO="$RELEASE_UPDATE_INFO" LXDEPLOY_ARCH="$LXDEPLOY_ARCH" /build/pack-appimage.sh BasiliskII && \
	cp ./*.AppImage /output/ && \
	./BasiliskII.AppImage --appimage-extract > /dev/null && \
	appdir-lint.sh squashfs-root && \
	rm -rf squashfs-root \
)
RUN [ "$PACKAGING" != "tarball" ] || (echo "Packaging as tarball" && tar -czf /output/BasiliskII.AppDir.tar.gz AppDir)



# second SheepShaver binary, which redirects low memory accesses and runs without privileges (x86_64 only, LOWMEM_BINARY=y)
FROM buildenv-src-$MACEMU_SOURCE AS sheepshaver-lowmem-y
ARG SKIP_VHD="n"
ARG SKIP_BINCUE="n"
ARG SKIP_NATMEM="y"
ARG SDL="2"
COPY build/source-date.sh build/compile-sheepshaver.sh /build/
RUN LOWMEM_REDIRECT=y /build/compile-sheepshaver.sh
RUN mkdir /lowmem && cp SheepShaver/src/Unix/SheepShaver /lowmem/SheepShaver-lowmem
ARG SKIP_TESTS="n"
COPY build/tests/ /build/tests/
RUN [ "$SKIP_TESTS" = y ] || /build/tests/jit-test.sh lowmem

# LOWMEM_BINARY=n: nothing to add
FROM buildenv AS sheepshaver-lowmem-n
RUN mkdir /lowmem

FROM sheepshaver-lowmem-$LOWMEM_BINARY AS sheepshaver-lowmem



# sheepshaver thread
FROM buildenv-src-$MACEMU_SOURCE AS buildenv-sheepshaver
ARG SKIP_VHD="n"
ARG SKIP_BINCUE="n"
ARG SKIP_NATMEM="y"
ARG PACKAGING="linuxdeploy"
ARG SDL="2"

# compile SheepShaver
COPY build/source-date.sh build/compile-sheepshaver.sh /build/
RUN /build/compile-sheepshaver.sh
WORKDIR /usr/local/src/macemu/SheepShaver/src/Unix
RUN make install DESTDIR=AppDir

# package SheepShaver
WORKDIR /build
COPY build/version-macemu-appimage-builder /build/
COPY build/generate-version-files.sh /build/
RUN /build/generate-version-files.sh

WORKDIR /usr/local/src/macemu/SheepShaver/src/Unix

RUN cp /build/version-* AppDir/usr/local/share/

# base build files referenced in linuxdeploy
COPY build/bundle-gtk2.sh      /build/bundle-gtk2.sh
COPY build/SheepShaver.desktop /build/SheepShaver.desktop
COPY build/SheepShaver.png     /build/SheepShaver.png
COPY build/AppRun.sh           /build/AppRun.sh
# extra files added to AppDir
# replaces the older file from the macemu source, see MACEMU_KEYCODES in AppRun.sh
COPY build/keycodes AppDir/usr/local/share/SheepShaver/keycodes
COPY build/com.github.korkman.macemu.sheepshaver.appdata.xml AppDir/usr/share/metainfo/
COPY build/SheepShaverGUI.png        AppDir/usr/share/icons/
COPY build/SheepShaver.desktop.in    AppDir/SheepShaver.desktop.in
COPY build/SheepShaverGUI.desktop.in AppDir/SheepShaverGUI.desktop.in

RUN APPDIR=./AppDir /build/bundle-gtk2.sh
# libdecor plugin (loaded at runtime, see LIBDECOR_PLUGIN_DIR in AppRun.sh)
RUN mkdir -p AppDir/usr/lib/libdecor AppDir/usr/share/doc/libdecor && \
	cp -r /usr/local/lib/libdecor/plugins-1 AppDir/usr/lib/libdecor/ && \
	cp /usr/local/src/libdecor/LICENSE AppDir/usr/share/doc/libdecor/
# python3 + tkinter for the mmap launcher (LOWMEM_SETUP=n replaces the hook)
ARG LOWMEM_SETUP="y"
RUN [ "$LOWMEM_SETUP" = n ] || apt-get -y --no-install-recommends install python3 python3-tk tk
COPY build/bundle-python-tk.sh /build/bundle-python-tk.sh
RUN [ "$LOWMEM_SETUP" = n ] || APPDIR=./AppDir /build/bundle-python-tk.sh
COPY build/launcher.py AppDir/usr/share/macemu/launcher.py
COPY build/apprun-hook-help.sh AppDir/apprun-hooks/05-apprun-hook-help.sh
COPY build/apprun-hook-install.sh AppDir/apprun-hooks/10-apprun-hook-install.sh
COPY build/apprun-hook-mmap.sh AppDir/apprun-hooks/20-apprun-hook-mmap.sh
COPY build/apprun-hook-mmap-compat.sh /build/apprun-hook-mmap-compat.sh
COPY build/apprun-hook-clear-clip.sh AppDir/apprun-hooks/20-apprun-hook-clear-clip.sh
COPY build/apprun-hook-key-reset.sh AppDir/apprun-hooks/25-apprun-hook-key-reset.sh
COPY build/apprun-hook-pause.sh AppDir/apprun-hooks/30-apprun-hook-pause.sh
RUN if [ "$LOWMEM_SETUP" = n ]; then cp /build/apprun-hook-mmap-compat.sh AppDir/apprun-hooks/20-apprun-hook-mmap.sh && rm -r AppDir/usr/share/macemu; fi
# AppRun.sh, the mmap hook and the launcher detect the second binary by its presence in usr/bin.
# linuxdeploy also bundles libraries for executables which are already there.
COPY --from=sheepshaver-lowmem /lowmem/ /lowmem/
RUN mkdir -p AppDir/usr/bin && cp -r /lowmem/. AppDir/usr/bin/
RUN [ "$PACKAGING" != "linuxdeploy" ] || linuxdeploy \
	--appdir AppDir \
	--desktop-file=/build/SheepShaver.desktop \
	--icon-file=/build/SheepShaver.png \
	--custom-apprun /build/AppRun.sh \
	--executable ./SheepShaver \
	--executable /usr/bin/xsel \
	--library /usr/lib/$(</ARCHDIR)libXtst.so.6 \
	--library /usr/local/lib/libdecor-0.so.0 \
	--deploy-deps-only AppDir/usr/lib/libdecor/plugins-1/libdecor-cairo.so \
	--library /usr/lib/$(</ARCHDIR)libpango-1.0.so.0 \
	--library /usr/lib/$(</ARCHDIR)libpangoft2-1.0.so.0 \
	--library /usr/lib/$(</ARCHDIR)libpangocairo-1.0.so.0 \
	--library /usr/lib/$(</ARCHDIR)libthai.so.0 \
	--library /usr/lib/$(</ARCHDIR)libthai.so.0.3.1 \
	--library /usr/lib/$(</ARCHDIR)gtk-2.0/modules/libatk-bridge.so \
	--library /usr/lib/$(</ARCHDIR)gtk-2.0/modules/libferret.so \
	--library /usr/lib/$(</ARCHDIR)gtk-2.0/modules/libgail.so \
	--library /usr/lib/$(</ARCHDIR)gvfs/libgvfscommon.so \
	2>&1 | tee /tmp/linuxdeploy-SheepShaver \
;
# pack, copy and lint. Not named UPDATE_INFORMATION: linuxdeploy reads that too and fails if it is empty
ARG RELEASE_UPDATE_INFO=""
ARG LXDEPLOY_ARCH=""
COPY build/pack-appimage.sh /build/
RUN [ "$PACKAGING" != "linuxdeploy" ] || ( \
	echo "Packaging with linuxdeploy" && \
	RELEASE_UPDATE_INFO="$RELEASE_UPDATE_INFO" LXDEPLOY_ARCH="$LXDEPLOY_ARCH" /build/pack-appimage.sh SheepShaver && \
	cp ./*.AppImage /output/ && \
	./SheepShaver.AppImage --appimage-extract > /dev/null && \
	appdir-lint.sh squashfs-root \
)
RUN [ "$PACKAGING" != "tarball" ] || (echo "Packaging as tarball" && tar -czf /output/SheepShaver.AppDir.tar.gz AppDir)

# test SheepShaver; a failure stops the build, so nothing is published
ARG LOWMEM_BINARY="n"
ARG SKIP_TESTS="n"
COPY build/tests/ /build/tests/
RUN [ "$SKIP_TESTS" = y ] || /build/tests/jit-test.sh regular
RUN [ "$SKIP_TESTS" = y ] || [ "$PACKAGING" != "linuxdeploy" ] || \
	LOWMEM_SETUP="$LOWMEM_SETUP" LOWMEM_BINARY="$LOWMEM_BINARY" /build/tests/app-test.sh squashfs-root
RUN rm -rf squashfs-root



# merge outputs from builds
FROM buildenv-src-$MACEMU_SOURCE AS merge
COPY --from=buildenv-sheepshaver /output /output
COPY --from=buildenv-basilisk2 /output /output
WORKDIR /usr/local/src/macemu



# stripped down outputs
FROM scratch AS basilisk2
COPY --from=buildenv-basilisk2 /output /

FROM scratch AS sheepshaver
COPY --from=buildenv-sheepshaver /output /

FROM scratch AS combined
# reduce to final output
COPY --from=buildenv-sheepshaver /output /
COPY --from=buildenv-basilisk2 /output /



# dummy target to test gh actions
FROM scratch AS nothing
COPY build/BasiliskII.desktop /
