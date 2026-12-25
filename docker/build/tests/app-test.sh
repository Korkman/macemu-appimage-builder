#! /bin/bash
# Tests a packaged SheepShaver AppDir (extracted AppImage): the binaries load, and AppRun with its hooks and
# the launcher starts the right binary. Works on a copy with stand-ins for the emulator and the dialog.
# usage: app-test.sh APPDIR
# Reads LOWMEM_SETUP and LOWMEM_BINARY (see compile) to know what the AppDir must contain.
set -eu

HERE=$(dirname "$(readlink -f "$0")")
APPDIR=$(readlink -f "$1")
LOWMEM_SETUP="${LOWMEM_SETUP:-y}"
LOWMEM_BINARY="${LOWMEM_BINARY:-n}"

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
PASSED=0
FAILED=0
result() { # NAME EXPECTED ACTUAL
	if [ "$2" = "$3" ]; then
		PASSED=$((PASSED + 1))
	else
		FAILED=$((FAILED + 1))
		printf 'FAILED %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3"
	fi
}
export TEST_KEYCODES="$T/keycodes"
unset DISPLAY WAYLAND_DISPLAY MACEMU_KEYCODES MACEMU_MMAP_CHECK MACEMU_MMAP_MODE MACEMU_MMAP_PROMPT MACEMU_PAUSE_AFTER_RUN
export HOME="$T/home"
mkdir "$HOME"

### the binaries load and start; without a display they stop in GTK after printing the version.
# SDL needs its dummy drivers: if SDL fails first, SheepShaver crashes trying to show the error with GTK.
BINARIES="SheepShaver"
[ "$LOWMEM_BINARY" = n ] || BINARIES="$BINARIES SheepShaver-lowmem"
for binary in $BINARIES; do
	status=0
	(cd "$T" && timeout 30 env LD_LIBRARY_PATH="$APPDIR/usr/lib" XDG_CONFIG_HOME="$T/start" \
		SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
		"$APPDIR/usr/bin/$binary" --nogui true < /dev/null > "$T/output" 2>&1) || status=$?
	banner=$(grep -ao -m1 'SheepShaver V[0-9]' "$T/output" || true)
	result "$binary starts" "SheepShaver V2" "$banner"
	[ -n "$banner" ] || { echo "  exit status $status, output:"; head -n 30 "$T/output" | sed 's/^/  /'; }
done
for binary in $BINARIES; do
	result "$binary knows MACEMU_KEYCODES" MACEMU_KEYCODES "$(grep -ao -m1 MACEMU_KEYCODES "$APPDIR/usr/bin/$binary" "$APPDIR/usr/local/bin/$binary" 2> /dev/null | sed 's/.*://' | head -n1)"
done
[ "$LOWMEM_BINARY" = y ] || result "no patched binary" "" "$(ls "$APPDIR/usr/bin" | grep lowmem || true)"

### launcher.py, with the bundled Python
if [ "$LOWMEM_SETUP" = y ]; then
	status=0
	PYTHONHOME="$APPDIR/usr" PYTHONNOUSERSITE=1 LD_LIBRARY_PATH="$APPDIR/usr/lib" \
		"$APPDIR/usr/bin/python3" -B -s "$HERE/launcher-test.py" "$APPDIR" || status=$?
	result "launcher-test.py" 0 "$status"
fi

### launch paths
APP="$T/app"
cp -a "$APPDIR" "$APP"
cat > "$T/stand-in" <<'STANDIN'
#! /bin/sh
echo "RUN ${0##*/} $*"
grep "^sdl " "$MACEMU_KEYCODES" > "$TEST_KEYCODES"
exit 7
STANDIN
printf '#! /bin/sh\n' > "$T/nothing"
chmod +x "$T/stand-in" "$T/nothing"
for binary in usr/bin/SheepShaver usr/bin/SheepShaver-lowmem usr/local/bin/SheepShaver; do
	[ ! -e "$APP/$binary" ] || cp --remove-destination "$T/stand-in" "$APP/$binary"
done
cp --remove-destination "$T/nothing" "$APP/usr/bin/xsel"

# the tests must not depend on the settings of the build host
echo 65536 > "$T/blocked"
echo 0 > "$T/allowed"
printf 'CapEff:\t0000000000000000\n' > "$T/status"
FAKE=(-e "s#/proc/sys/vm/mmap_min_addr#$T/min_addr#g" -e "s#/proc/self/status#$T/status#g")
sed -i "${FAKE[@]}" "$APP/apprun-hooks/20-apprun-hook-mmap.sh"
if [ "$LOWMEM_SETUP" = y ]; then
	sed "${FAKE[@]}" "$APP/usr/share/macemu/launcher.py" > "$APP/usr/share/macemu/launcher_under_test.py"
	# replaces the dialog and the root step
	cat > "$APP/usr/share/macemu/launcher.py" <<'LAUNCHER'
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import launcher_under_test as launcher

def ask_choice(keys, saved_mode, skip, intro):
    print("DIALOG " + ",".join(keys), flush=True)
    pick = os.environ.get("TEST_PICK") or (saved_mode if saved_mode in keys else keys[0])
    return None if pick == "cancel" else ("ok", pick, "TEST_REMEMBER" in os.environ)

def run_elevated(choice, ctx):
    print("ROOT " + choice, flush=True)
    return launcher.run_user(ctx.exe_cmd, ctx.workdir)

if "TEST_NO_DISPLAY" not in os.environ:
    launcher.dialog_error = lambda: None
launcher.ask_choice = ask_choice
launcher.run_elevated = run_elevated
launcher.admin_tool = lambda name: "/bin/true" if name == "capsh" else None
sys.exit(launcher.main(sys.argv[1:]))
LAUNCHER
fi

# launch NAME EXPECTED blocked|allowed [ VAR=VALUE ... ] [ ARGS ... ]
# EXPECTED lists the relevant output and the exit status, separated by "; "
launch() {
	local name="$1" expected="$2" vars=() out status=0
	cp "$T/$3" "$T/min_addr"
	shift 3
	while [[ "${1:-}" == TEST_* ]]; do vars+=("$1"); shift; done
	out=$(env APPIMAGE="$T/SheepShaver.AppImage" XDG_CONFIG_HOME="$T/config" "${vars[@]}" \
		timeout 60 "$APP/AppRun" "$@" < /dev/null 2> "$T/stderr") || status=$?
	out=$(grep -E '^(RUN|DIALOG|ROOT|Press)' <<< "$out" | tr '\n' ';' | sed 's/;/; /g')
	result "$name" "$expected" "$out$status"
	[ "$expected" = "$out$status" ] || sed 's/^/  stderr: /' "$T/stderr"
}
forget() { rm -rf "$T/config"; }

REGULAR="RUN SheepShaver --sdlrender software"
PATCHED="RUN SheepShaver-lowmem --sdlrender software"
if [ "$LOWMEM_BINARY" = y ]; then
	DIALOG="DIALOG patched,only-app,all-until-exit,all-until-reboot"
	forget; launch "first start" "$DIALOG; $PATCHED --nogui true; 7" blocked --nogui true
	launch "asks again" "$DIALOG; $PATCHED; 7" blocked TEST_REMEMBER=1
	launch "remembered choice" "$PATCHED; 7" blocked
	launch "ask overrides the remembered choice" "$DIALOG; $PATCHED; 7" blocked --mmap-mode=ask
	forget; launch "remember a root option" "$DIALOG; ROOT all-until-exit; $REGULAR; 7" blocked TEST_PICK=all-until-exit TEST_REMEMBER=1
	launch "remembered root option" "ROOT all-until-exit; $REGULAR; 7" blocked
	forget; mkdir -p "$T/config/SheepShaver"; printf 'skip\nskip\n' > "$T/config/SheepShaver/appimage-mmap-mode"
	launch "saved skip runs the patched binary" "$PATCHED; 7" blocked
	forget; launch "patched mode" "$PATCHED; 7" allowed --mmap-mode=patched
	launch "no check, blocked" "$PATCHED; 7" blocked --no-mmap-check
	launch "no dialog possible" "$PATCHED; 7" blocked TEST_NO_DISPLAY=1
elif [ "$LOWMEM_SETUP" = y ]; then
	DIALOG="DIALOG only-app,all-until-exit,all-until-reboot,skip"
	forget; launch "first start" "$DIALOG; ROOT only-app; $REGULAR --nogui true; 7" blocked --nogui true
	forget; launch "skip" "$DIALOG; $REGULAR; 7" blocked TEST_PICK=skip TEST_REMEMBER=1
	launch "remembered skip" "$REGULAR; 7" blocked
	forget; launch "no patched mode" "$DIALOG; ROOT only-app; $REGULAR; 7" blocked --mmap-mode=patched
	launch "no check, blocked" "$REGULAR; 7" blocked --no-mmap-check
else
	forget; launch "options are ignored" "$REGULAR --nogui true; 7" blocked --mmap-mode=ask --no-mmap-check --nogui true
fi
if [ "$LOWMEM_SETUP" = y ]; then
	forget; launch "cancel" "$DIALOG; 1" blocked TEST_PICK=cancel
	launch "no check, allowed" "$REGULAR; 7" allowed --no-mmap-check
fi
forget; launch "low memory allowed" "$REGULAR; 7" allowed
result "bundled keycodes file" "sdl wayland;sdl x11;" "$(grep -E '^sdl (x11|wayland)$' "$TEST_KEYCODES" | sort | tr '\n' ';')"
launch "pause" "$REGULAR; Press enter to continue ...; 7" allowed --pause-after-run

echo "App test: $((PASSED + FAILED)) checks, $FAILED failed"
[ "$FAILED" = 0 ]
