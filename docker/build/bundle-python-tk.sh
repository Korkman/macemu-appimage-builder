#! /bin/bash
# bundles Python 3 with tkinter for launcher.py. Expects python3, python3-tk and tk installed.
# Layout: $APPDIR/usr/bin/python3, stdlib in $APPDIR/usr/lib/python3.X, Tcl/Tk in $APPDIR/usr/share/tcltk.

set -eu

PYVER=$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')
PYBIN=$(readlink -f "$(command -v python3)")
PYLIB=$(python3 -c 'import sysconfig; print(sysconfig.get_paths()["stdlib"])')

mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/lib" "$APPDIR/usr/share/macemu"
cp -L "$PYBIN" "$APPDIR/usr/bin/python3"

# stdlib, without the test suite and caches
cp -a "$PYLIB" "$APPDIR/usr/lib/python$PYVER"
rm -rf "$APPDIR/usr/lib/python$PYVER/test"
find "$APPDIR/usr/lib/python$PYVER" -name __pycache__ -type d -prune -exec rm -rf {} +

# libpython (python3 is linked against it) and Tcl/Tk (required by _tkinter)
# are not in the stdlib copy, so copy them explicitly
TKMOD=$(find "$APPDIR/usr/lib/python$PYVER" -name '_tkinter*.so' | head -n 1)
[ -n "$TKMOD" ] || { echo "_tkinter module missing; install python3-tk" >&2; exit 1; }
for lib in $(ldd "$PYBIN" "$TKMOD" | awk '/=> \// {print $3}' | grep -E '/lib(python3|tk8|tcl8)[^/]*\.so'); do
	cp -L "$lib" "$APPDIR/usr/lib/"
done

# Tcl/Tk scripts, located by tkinter through TCL_LIBRARY and TK_LIBRARY
mkdir -p "$APPDIR/usr/share/tcltk"
cp -a /usr/share/tcltk/tcl8* /usr/share/tcltk/tk8* "$APPDIR/usr/share/tcltk/"

echo "Bundled Python $PYVER with tkinter from $PYLIB"
