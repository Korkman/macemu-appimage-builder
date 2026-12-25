#! /bin/sh
{
	set -eu
	
	SELF=$(readlink -f "$0")
	HERE=${SELF%/*}
	APPDIR=${SELF%/*}
	
	# add a blank line to separate AppImage help from product help
	if [ "${1:-nada}" = "--help" ]
	then
		echo
	fi
	
	# print bundled SDL version(s) for diagnostics; runs before LD_LIBRARY_PATH is exported
	# so that host grep does not load bundled libs (libsystemd, libselinux)
	for SDLLIB in "${HERE}"/usr/lib/libSDL*.so*
	do
		[ -e "$SDLLIB" ] || continue
		echo "Bundled ${SDLLIB##*/}: $(grep -a -o -m1 -E 'SDL-[0-9][0-9.]*(-release-[0-9.]*)?' "$SDLLIB" || echo unknown)"
	done
	
	# run host tools BEFORE exporting LD_LIBRARY_PATH: bundled libs (e.g. libsystemd,
	# libselinux) may be incompatible with the host's coreutils
	EXEC=$(grep -e '^Exec=.*' "${HERE}"/*.desktop | head -n 1 | cut -d "=" -f 2 | cut -d " " -f 1)
	APPIMAGE_DIR=$(dirname "$APPIMAGE")
	
	export PATH="${HERE}/usr/local/bin/:${HERE}/usr/local/sbin/:${HERE}/usr/bin/:${HERE}/usr/sbin/:${HERE}/usr/games/:${HERE}/bin/:${HERE}/sbin/${PATH:+:$PATH}"
	export LD_LIBRARY_PATH="${HERE}/usr/lib/:${HERE}/lib/${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
	export PYTHONPATH="${HERE}/usr/share/pyshared/${PYTHONPATH:+:$PYTHONPATH}"
	export XDG_DATA_DIRS="${HERE}/usr/share/${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
	export PERLLIB="${HERE}/usr/share/perl5/:${HERE}/usr/lib/perl5/${PERLLIB:+:$PERLLIB}"
	export GSETTINGS_SCHEMA_DIR="${HERE}/usr/share/glib-2.0/schemas/${GSETTINGS_SCHEMA_DIR:+:$GSETTINGS_SCHEMA_DIR}"
	export QT_PLUGIN_PATH="${HERE}/usr/lib/qt4/plugins/:${HERE}/usr/lib/qt5/plugins/${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
	
	# prepend architecture library paths
	for LIBDIR in /usr/lib/ /usr/local/lib/ /lib/ /
	do
		for ARCHDIR in x86_64-linux-gnu i386-linux-gnu arm-linux-gnueabi arm-linux-gnueabihf aarch64-linux-gnu lib64 lib32
		do
			if [ -e "${HERE}${LIBDIR}${ARCHDIR}" ]
			then
				export LD_LIBRARY_PATH="${HERE}${LIBDIR}${ARCHDIR}/${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
			fi
			if [ -e "${HERE}${LIBDIR}${ARCHDIR}/qt4" ]
			then
				export QT_PLUGIN_PATH="${HERE}${LIBDIR}${ARCHDIR}/qt4/plugins/${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
			fi
			if [ -e "${HERE}${LIBDIR}${ARCHDIR}/qt5" ]
			then
				export QT_PLUGIN_PATH="${HERE}${LIBDIR}${ARCHDIR}/qt5/plugins/${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
			fi
		done
	done
	
	# new series of environment overrides to bundle GTK
	APP_GTK_THEME="${APP_GTK_THEME:-yes}"
	if [ "${APP_GTK_THEME}" != "no" ]
	then
		if [ "${APP_GTK_THEME}" = "yes" ]; then APP_GTK_THEME="Clearlooks"; fi
		export GTK_DATA_PREFIX="${HERE}"
		export GTK_EXE_PREFIX="${HERE}"
		export GTK2_RC_FILES="${HERE}/usr/share/themes/${APP_GTK_THEME}/gtk-2.0/gtkrc"
	fi
	
	# thank you https://github.com/aferrero2707/appimage-helper-scripts
	export GDK_PIXBUF_MODULEDIR="${HERE}/usr/lib/gdk-pixbuf-2.0/loaders"
	export GDK_PIXBUF_MODULE_FILE="${HERE}/usr/lib/gdk-pixbuf-2.0/loaders.cache"
	export LD_LIBRARY_PATH="$LD_LIBRARY_PATH:$GDK_PIXBUF_MODULEDIR"
	export GTK_PATH="$APPDIR/usr/lib/gtk-2.0"
	export GTK_IM_MODULE_FILE="$APPDIR/usr/lib/gtk-2.0:$GTK_PATH"
	#export PANGO_LIBDIR="$APPDIR/usr/lib"
	#echo "PANGO_LIBDIR=${PANGO_LIBDIR}"
	export GIO_MODULE_DIR="${HERE}/usr/lib/gio/modules"
	# window decorations on Wayland compositors which do not draw them (GNOME)
	export LIBDECOR_PLUGIN_DIR="${HERE}/usr/lib/libdecor/plugins-1"
	
	# used if the keycodes setting is on and names no file of its own
	export MACEMU_KEYCODES="${MACEMU_KEYCODES:-${HERE}/usr/local/share/${EXEC}/keycodes}"
	
	# startup.wav expected in same dir as app - change working dir accordingly
	cd "$APPIMAGE_DIR"
	
	# NOTE: added --sdlrender software as a more conservative default (fixes crashes on Fedora 36)
	_rc=0
	if [ "${MACEMU_MMAP_PROMPT:-0}" = "1" ]
	then
		# the mmap hook found low memory blocked. The launcher asks what to do (one dialog), applies
		# the choice with one root prompt if needed, and runs SheepShaver with inherited stdio.
		# The environment goes through a file because sudo-rs has no -E and env_reset strips LD_LIBRARY_PATH,
		# audio/display sockets, etc. host tool: must not load the bundled libs from LD_LIBRARY_PATH
		_envfile=$(LD_LIBRARY_PATH= mktemp)
		export -p > "$_envfile"
		PYTHONHOME="$HERE/usr" PYTHONPATH= PYTHONNOUSERSITE=1 "$HERE/usr/bin/python3" -s "$HERE/usr/share/macemu/launcher.py" \
			--appdir "$HERE" --env-file "$_envfile" --workdir "$APPIMAGE_DIR" --mmap-mode="${MACEMU_MMAP_MODE:-auto}" -- \
			"$HERE/usr/bin/${EXEC}" --sdlrender software "$@" || _rc=$?
	else
		"${EXEC}" --sdlrender software "$@" || _rc=$?
	fi
	if [ "${MACEMU_PAUSE_AFTER_RUN:-0}" = "1" ]
	then
		echo "Press enter to continue ..."; read -r enter || true
	fi
	# need to stay in control to clear (kill) xsel at the end; this must run on every path
	"$HERE/usr/bin/xsel" --clear || true
	exit $_rc
	
}