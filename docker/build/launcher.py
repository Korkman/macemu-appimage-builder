#!/usr/bin/env python3
# Asks how SheepShaver may use low memory addresses, or whether to run without them, applies the choice with one administrator prompt,
# then starts SheepShaver with its stdout and stderr passed through. Bundled in the AppImage, run by AppRun.sh.
# --mmap-mode applies one choice without the dialog ("ask" always shows it); --su-elevator (or MACEMU_SU_ELEVATOR) selects sudo or pkexec.
# Unset means automatic.
# x86_64 also bundles SheepShaver-lowmem next to SheepShaver: slower, but it needs no low memory ("patched").

import argparse
import glob
import os
import pwd
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace

MMAP_SYSCTL = "/proc/sys/vm/mmap_min_addr"
SELINUX_BOOL = "mmap_low_allowed"
CAP_SYS_RAWIO_BIT = 17
ADMIN_PATH = "/usr/sbin:/sbin"
PKEXEC_NOT_AUTHORIZED = 127
PKEXEC_DISMISSED = 126
PASSWORD_ATTEMPTS = 3
SHUTDOWN_TIMEOUT = 10

# runs SheepShaver under capsh as the invoking user with CAP_SYS_RAWIO as ambient capability.
# The environment is restored from the file written by AppRun.sh, because sudo and pkexec strip it.
INNER = (
    '. "$1"; rm -f "$1"; cd "$2" || exit 1; shift 2; unset GTK_MODULES; exec "$@"'
)

CHOICE_INTRO = (
    "SheepShaver requires low memory address access, which is currently blocked. Your options:"
)
CHOICE_INTRO_PATCHED = (
    "SheepShaver runs fastest with low memory address access, which is currently blocked. Your options:"
)

# text wrap width in pixels for the launcher's dialogs
DIALOG_WRAP = 640
DIALOG_THEME = "clam"
# longer text in message_box scrolls past this many lines
MAX_TEXT_LINES = 20

# "patched" runs the binary which needs no low memory access. "only-app" runs SheepShaver under capsh.
# "all-until-exit" and "all-until-reboot" change system settings. "skip" is only offered without a patched binary.
MODES = ["patched", "only-app", "all-until-exit", "all-until-reboot", "skip"]

CHOICE_LABELS = {
    "patched": "Run a patched binary, slightly slower (no system changes)",
    "only-app": "Give SheepShaver access once",
    "all-until-exit": "Give all programs access until SheepShaver exits",
    "all-until-reboot": "Give all programs access until reboot",
    "skip": "Do nothing (will probably exit with error)",
}


def learn_more_text(ctx):
    """Security warning and the commands each choice runs. Mirrors root_script."""
    selinux_on = f"    sudo {ctx.setsebool} {SELINUX_BOOL} on"
    selinux_off = f"    sudo {ctx.setsebool} {SELINUX_BOOL} off"
    sysctl_on = f"    sudo sh -c 'echo 0 > {MMAP_SYSCTL}'"
    sysctl_off = f"    sudo sh -c 'echo {ctx.sysctl_value} > {MMAP_SYSCTL}'"
    lines = []
    if ctx.patched_cmd:
        lines += [
            "Option 'Run a patched binary, slightly slower':",
            "Starts a second SheepShaver which is modified to work without low memory address access."
            " It needs no administrator rights and changes nothing on your system."
            " The extra work slows down programs which access memory a lot.",
            "All other options start the regular, faster SheepShaver.",
            "",
        ]
    lines += [
        "Why root is needed for the other options:" if ctx.patched_cmd else "Why root is needed:",
        "These settings allow programs to place data at low memory addresses, which is normally blocked to increase security."
        " A bug in the kernel could then allow a malicious program to gain elevated privileges.",
        "",
    ]
    if ctx.need_sysctl:
        lines += [
            "Option 'Give SheepShaver access once':",
            "Trust only SheepShaver, but give it more power than strictly necessary.",
            "Runs it through 'capsh' with the 'cap_sys_rawio' capability.",
            ""
        ]
        if ctx.need_selinux:
            lines += [
                "A SELinux policy also blocks access. So it is enabled system-wide on start:",
                selinux_on,
                "and changed back on exit:",
                selinux_off,
                "",
            ]
    lines += [
        "Option 'Give all programs access until SheepShaver exits':",
        "Trust all your programs with low memory address access for a limited time.",
        "Runs these commands on start:"
    ]
    lines += [line for line, needed in ((sysctl_on, ctx.need_sysctl), (selinux_on, ctx.need_selinux)) if needed]
    lines.append("and these on exit of SheepShaver:")
    lines += [line for line, needed in ((sysctl_off, ctx.need_sysctl), (selinux_off, ctx.need_selinux)) if needed]
    lines += [
        "", "Option 'Give all programs access until reboot':",
        "Same as above, but nothing is undone on exit."
        " Settings return to normal at the next reboot."
    ]
    return "\n".join(lines)


def setup_tcl(appdir):
    for variable, pattern in (("TCL_LIBRARY", "tcl8*"), ("TK_LIBRARY", "tk8*")):
        found = sorted(glob.glob(os.path.join(appdir, "usr", "share", "tcltk", pattern)))
        if found:
            os.environ[variable] = found[-1]


def message_box(text):
    """Wide OK-only message window, so long text is not squeezed into the native Tk box."""
    import tkinter
    from tkinter import ttk

    root = new_dialog()
    root.title("SheepShaver")
    root.resizable(False, False)
    frame = ttk.Frame(root, padding=16)
    frame.grid(sticky="nsew")

    style = ttk.Style(root)
    background = style.lookup("TFrame", "background") or root.cget("background")
    foreground = style.lookup("TLabel", "foreground") or "black"
    text_box = tkinter.Text(frame, wrap="word", width=80, height=1, borderwidth=0, highlightthickness=0,
                            background=background, foreground=foreground, font="TkDefaultFont", cursor="xterm")
    text_box.insert("1.0", text)
    root.update_idletasks()
    lines = int(text_box.count("1.0", "end", "displaylines")[0])
    text_box.configure(height=min(lines, MAX_TEXT_LINES), state="disabled")
    text_box.grid(row=0, column=0, sticky="w")
    if lines > MAX_TEXT_LINES:
        scrollbar = ttk.Scrollbar(frame, orient="vertical", command=text_box.yview)
        text_box.configure(yscrollcommand=scrollbar.set)
        scrollbar.grid(row=0, column=1, sticky="ns")

    def copy_selection(_event=None):
        try:
            selected = text_box.get("sel.first", "sel.last")
        except tkinter.TclError:
            return "break"
        root.clipboard_clear()
        root.clipboard_append(selected)
        return "break"

    # a disabled Text has no copy binding on X11, so Ctrl-C is added here
    text_box.bind("<Control-c>", copy_selection)
    text_box.bind("<Control-Insert>", copy_selection)
    text_box.focus_set()
    button_group(frame, 1, [("OK", root.destroy)])
    root.bind("<Return>", lambda _event: root.destroy())
    root.bind("<Escape>", lambda _event: root.destroy())
    root.protocol("WM_DELETE_WINDOW", root.destroy)

    show_centered(root)
    root.mainloop()


def fail(message):
    message_box(message)
    return 1


def ask_password(user):
    """Password dialog with ttk widgets. Returns the password, or None if cancelled."""
    from tkinter import ttk

    root = new_dialog()
    root.title("SheepShaver")
    root.resizable(False, False)
    frame = ttk.Frame(root, padding=16)
    frame.grid(sticky="nsew")

    ttk.Label(frame, text=f"Enter the sudo password for {user} to continue.",
              wraplength=DIALOG_WRAP, justify="left").grid(row=0, column=0, columnspan=2, sticky="w")
    entry = ttk.Entry(frame, show="*", width=36)
    entry.grid(row=1, column=0, columnspan=2, sticky="ew", pady=(12, 12))

    result = {"value": None}

    def accept(_event=None):
        result["value"] = entry.get()
        root.destroy()

    def cancel(_event=None):
        root.destroy()

    button_group(frame, 2, [("Cancel", cancel), ("OK", accept)])
    root.bind("<Return>", accept)
    root.bind("<Escape>", cancel)
    root.protocol("WM_DELETE_WINDOW", cancel)

    entry.focus_set()
    show_centered(root)
    root.mainloop()
    return result["value"]


def new_dialog():
    """Creates a dialog window with the launcher's ttk theme applied."""
    import tkinter
    from tkinter import ttk

    root = tkinter.Tk()
    ttk.Style(root).theme_use(DIALOG_THEME)
    return root


def dialog_error():
    """Returns why dialogs cannot be shown (no X display, missing library), or None if they can."""
    try:
        import tkinter
    except ImportError as exc:
        return str(exc)
    try:
        new_dialog().destroy()
    except tkinter.TclError as exc:
        return str(exc)
    return None


def show_centered(root):
    # Tk's own centering, as used by tk_messageBox. The window stays hidden until it is placed, so it does not flash at the wrong spot.
    root.withdraw()
    root.update_idletasks()
    root.tk.call("tk::PlaceWindow", str(root))
    root.deiconify()


def button_group(frame, row, buttons):
    """Right-aligned row of buttons, given as (label, command) pairs in display order."""
    from tkinter import ttk

    group = ttk.Frame(frame)
    group.grid(row=row, column=0, columnspan=2, sticky="e", pady=(12, 0))
    for label, command in buttons:
        ttk.Button(group, text=label, command=command).pack(side="left", padx=(8, 0))


def ask_choice(keys, saved_mode, skip, intro):
    """Shows the options dialog, preselecting the last choice. Returns (chosen key, do-not-show flag), or None if cancelled."""
    import tkinter
    from tkinter import ttk

    root = new_dialog()
    root.title("SheepShaver")
    root.resizable(False, False)
    frame = ttk.Frame(root, padding=16)
    frame.grid(sticky="nsew")

    ttk.Label(frame, text=intro, wraplength=DIALOG_WRAP, justify="left").grid(
        row=0, column=0, columnspan=2, sticky="w", pady=(0, 8))
    selected = tkinter.StringVar(root, value=saved_mode if saved_mode in keys else keys[0])
    for row, key in enumerate(keys, start=1):
        ttk.Radiobutton(frame, text=CHOICE_LABELS[key], value=key, variable=selected).grid(
            row=row, column=0, columnspan=2, sticky="w", pady=2)

    remember = tkinter.BooleanVar(root, value=skip)
    checkbox_row = len(keys) + 1
    ttk.Checkbutton(frame, text="Do not show this again", variable=remember).grid(
        row=checkbox_row, column=0, columnspan=2, sticky="w", pady=(8, 0))

    result = {"value": None}

    def accept(_event=None):
        result["value"] = ("ok", selected.get(), remember.get())
        root.destroy()

    def learn_more(_event=None):
        result["value"] = ("learn-more", selected.get(), remember.get())
        root.destroy()

    def cancel(_event=None):
        root.destroy()

    button_group(frame, checkbox_row + 1, [("Learn more", learn_more), ("Cancel", cancel), ("OK", accept)])
    root.bind("<Return>", accept)
    root.bind("<Escape>", cancel)
    root.protocol("WM_DELETE_WINDOW", cancel)

    show_centered(root)
    root.mainloop()
    return result["value"]


def saved_choice_path():
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config")
    return os.path.join(base, "SheepShaver", "appimage-mmap-mode")


def read_saved():
    """Returns (last mode, do-not-show flag). The mode is None if nothing was saved."""
    try:
        with open(saved_choice_path()) as saved:
            lines = [line.strip() for line in saved.read().splitlines()]
    except OSError:
        return None, False
    mode = lines[0] if lines and lines[0] else None
    return mode, len(lines) > 1 and lines[1] == "skip"


def write_saved(mode, skip):
    """Saves the last choice made and whether the dialog is skipped next time."""
    path = saved_choice_path()
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as saved:
            saved.write(mode + "\n" + ("skip\n" if skip else ""))
    except OSError as exc:
        print(f"Could not save the mmap choice to {path}: {exc}", file=sys.stderr)


def ask_user_choice(ctx, keys, saved_mode, skip):
    """Runs the dialog until OK is pressed. Returns (mode, do-not-show flag), or None if cancelled."""
    intro = CHOICE_INTRO_PATCHED if ctx.patched_cmd else CHOICE_INTRO
    while True:
        picked = ask_choice(keys, saved_mode, skip, intro)
        if picked is None:
            return None
        action, key, remember = picked
        if action == "ok":
            return key, remember
        # Learn more closes the dialog, so the current selection is kept for the reopened dialog
        message_box(learn_more_text(ctx))
        saved_mode, skip = key, remember


def root_script(choice, ctx, started, capsh_argv):
    """Shell script run as root. Creates the started sentinel once the settings are applied.
    Restores the settings on exit, also when signalled, except for until-reboot."""
    sysctl_changed = ctx.need_sysctl and choice != "only-app"
    setup = []
    restore = []
    if ctx.need_selinux:
        setup.append(f"{ctx.setsebool} {SELINUX_BOOL} on")
        restore.append(f"{ctx.setsebool} {SELINUX_BOOL} off")
    if sysctl_changed:
        setup.append(f"echo 0 > {MMAP_SYSCTL}")
        restore.append(f"echo {ctx.sysctl_value} > {MMAP_SYSCTL}")
    if choice == "all-until-reboot":
        restore = []

    lines = []
    if restore:
        lines.append("restore() {")
        lines.append("    ok=0")
        lines += [f"    {cmd} || ok=1" for cmd in restore]
        lines += ['    [ "$ok" = 0 ] || echo "warning: could not restore the low memory settings" >&2', "}"]
        lines.append("trap restore EXIT")
    # signals end the script, so the EXIT trap above runs and restores the settings
    lines += ["trap 'exit 130' INT", "trap 'exit 143' TERM", "trap 'exit 129' HUP"]
    lines += ["set -e"] + setup + [": > " + shlex.quote(started)]
    if choice == "only-app":
        lines += ["rc=0", shlex.join(capsh_argv) + " || rc=$?", 'exit "$rc"']
    else:
        # the launcher removes the sentinel when SheepShaver exits; stop waiting if the launcher is gone
        lines.append(f"while [ -e {shlex.quote(started)} ] && kill -0 {ctx.launcher_pid} 2>/dev/null; "
                     "do sleep 1; done")
    return "\n".join(lines)


def wait_for_start(proc, started):
    """Waits for the root script to create the started sentinel. Returns False if the elevator exits first."""
    while not os.path.exists(started):
        if proc.poll() is not None:
            return os.path.exists(started)
        time.sleep(0.1)
    return True


class AuthFailed(Exception):
    """The administrator permission or password was refused or cancelled. The choice dialog opens again."""


def polkit_agent_running():
    """True if a polkit authentication agent (not the polkitd daemon) is running for any user."""
    for comm_path in glob.glob("/proc/[0-9]*/comm"):
        try:
            with open(comm_path) as f:
                name = f.read().strip()
        except OSError:
            continue
        if name == "polkitd":
            continue
        if "polkit" in name or "policykit" in name:
            return True
    return False


def start_as_root(root_argv, started, user):
    """Starts the root script and returns (proc, error). proc is None if cancelled or if nothing started."""
    if os.geteuid() == 0:
        # already root, so no elevator or password is needed
        proc = subprocess.Popen(root_argv, env=host_env())
        if wait_for_start(proc, started):
            return proc, ""
        return None, "The root step did not finish, so SheepShaver was not started."
    elevator = os.environ.get("MACEMU_SU_ELEVATOR", "auto")
    if elevator != "sudo" and shutil.which("pkexec"):
        agent_running = polkit_agent_running()
        proc = subprocess.Popen(["pkexec"] + root_argv, env=host_env())
        if wait_for_start(proc, started):
            return proc, ""
        if proc.returncode == PKEXEC_DISMISSED:
            raise AuthFailed("")
        if proc.returncode != PKEXEC_NOT_AUTHORIZED:
            return None, "The administrator step did not finish, so SheepShaver was not started."
        # with an agent running, 127 means the dialog was aborted; without one, pkexec cannot prompt and sudo is tried
        if agent_running:
            raise AuthFailed("")
        if elevator == "pkexec":
            raise AuthFailed("The administrator permission was not granted.")
    elif elevator == "pkexec":
        return None, "pkexec is not installed."

    if shutil.which("sudo") is None:
        return None, "No administrator tool (pkexec or sudo) is installed."

    last_error = ""
    for _attempt in range(PASSWORD_ATTEMPTS):
        password = ask_password(user)
        if password is None:
            raise AuthFailed("")
        # validate the password first, so sudo's error text is captured without also capturing SheepShaver's output
        check = subprocess.run(
            ["sudo", "-S", "-v", "-p", ""],
            input=password + "\n",
            text=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            env=host_env(),
        )
        if check.returncode == 0:
            proc = subprocess.Popen(["sudo", "-n"] + root_argv, env=host_env())
            if wait_for_start(proc, started):
                return proc, ""
            return None, "The administrator step did not finish, so SheepShaver was not started."
        last_error = check.stderr.strip()
    raise AuthFailed(last_error or "The password was not accepted.")


class Interrupted(Exception):
    """Raised in the launcher when it receives SIGINT, SIGTERM or SIGHUP."""

    def __init__(self, signum):
        super().__init__(signum)
        self.signum = signum


def on_signal(signum, _frame):
    raise Interrupted(signum)


def install_signal_handlers():
    for signum in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        signal.signal(signum, on_signal)


def run_user(exe_cmd, workdir):
    """Runs SheepShaver as the invoking user after a root step that does not start it.
    A signal to the launcher is passed on to SheepShaver."""
    env = dict(os.environ)
    for name in ("PYTHONHOME", "PYTHONPATH", "PYTHONNOUSERSITE", "GTK_MODULES"):
        env.pop(name, None)
    proc = subprocess.Popen(exe_cmd, cwd=workdir, env=env)
    try:
        return proc.wait()
    except Interrupted as exc:
        proc.send_signal(exc.signum)
        try:
            proc.wait(timeout=SHUTDOWN_TIMEOUT)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        raise


def admin_tool(name):
    return shutil.which(name) or shutil.which(name, path=ADMIN_PATH)


def rawio_granted():
    with open("/proc/self/status") as status:
        for line in status:
            if line.startswith("CapEff:"):
                return ((int(line.split()[1], 16) >> CAP_SYS_RAWIO_BIT) & 1) == 1
    return False


def host_env():
    """Environment for host tools. Without the bundled library path, host tools load host libraries."""
    env = dict(os.environ)
    for name in ("LD_LIBRARY_PATH", "PYTHONHOME", "PYTHONPATH", "PYTHONNOUSERSITE"):
        env.pop(name, None)
    return env


def selinux_blocked(getsebool):
    proc = subprocess.run([getsebool, SELINUX_BOOL], capture_output=True, text=True, env=host_env())
    return proc.returncode == 0 and proc.stdout.split()[-1:] == ["off"]


def wait_for_root(proc):
    """Waits for the root step that runs SheepShaver under capsh. It runs as root, so a signal to the
    launcher cannot be passed on. A terminal Ctrl-C reaches it directly. The launcher returns only
    after the root step has restored the settings."""
    while True:
        try:
            return proc.wait()
        except Interrupted:
            continue


def patched_command(exe_cmd):
    """Command line for the binary patched to run without low memory, or None if this build has none."""
    exe = exe_cmd[0] + "-lowmem"
    return [exe] + exe_cmd[1:] if os.path.exists(exe) else None


def run_elevated(choice, ctx):
    """Applies the chosen access with one administrator prompt and runs SheepShaver. Returns its exit status."""
    tmpdir = tempfile.mkdtemp(prefix="sheepshaver-")
    started = os.path.join(tmpdir, "started")
    proc = None
    try:
        capsh_argv = None
        if choice == "only-app":
            capsh_argv = [
                ctx.capsh, "--keep=1", f"--user={ctx.user}", "--inh=cap_sys_rawio", "--addamb=cap_sys_rawio",
                "--", "-c", INNER, "sh", ctx.env_file, ctx.workdir,
            ] + ctx.exe_cmd
        script = root_script(choice, ctx, started, capsh_argv)
        proc, error = start_as_root(["sh", "-c", script], started, ctx.user)
        if proc is None:
            return fail(error) if error else 1
        if choice == "only-app":
            # the root script runs SheepShaver under capsh and restores the settings when it exits
            return wait_for_root(proc)
        return run_user(ctx.exe_cmd, ctx.workdir)
    finally:
        # removing the sentinel lets the root script restore the settings; wait until it has done so
        try:
            os.remove(started)
        except FileNotFoundError:
            pass
        if proc is not None:
            proc.wait()
        shutil.rmtree(tmpdir, ignore_errors=True)


def main(argv):
    if "--" not in argv:
        print("usage: launcher.py --appdir DIR --env-file FILE --workdir DIR -- EXE [ARGS...]", file=sys.stderr)
        return 2
    split = argv.index("--")
    parser = argparse.ArgumentParser()
    parser.add_argument("--appdir", required=True)
    parser.add_argument("--env-file", required=True)
    parser.add_argument("--workdir", required=True)
    parser.add_argument("--mmap-mode", default="auto", choices=["auto", "ask"] + MODES)
    opts = parser.parse_args(argv[:split])
    exe_cmd = argv[split + 1:]

    setup_tcl(opts.appdir)
    getsebool = admin_tool("getsebool")
    setsebool = admin_tool("setsebool")
    with open(MMAP_SYSCTL) as sysctl:
        sysctl_value = sysctl.read().strip()
    ctx = SimpleNamespace(
        user=pwd.getpwuid(os.getuid()).pw_name,
        workdir=opts.workdir,
        env_file=opts.env_file,
        exe_cmd=exe_cmd,
        patched_cmd=patched_command(exe_cmd),
        launcher_pid=os.getpid(),
        sysctl_value=sysctl_value,
        setsebool=setsebool,
        capsh=admin_tool("capsh"),
    )
    ctx.need_sysctl = ctx.sysctl_value != "0" and not rawio_granted()
    ctx.need_selinux = bool(getsebool and setsebool) and selinux_blocked(getsebool)
    install_signal_handlers()
    try:
        unavailable = "skip" if ctx.patched_cmd else "patched"
        modes = [key for key in MODES if key != unavailable]
        choice = opts.mmap_mode if opts.mmap_mode in MODES else None
        saved_mode, saved_skip = read_saved()
        if ctx.patched_cmd:
            # "skip" means no system changes, which is what the patched binary is for
            choice = "patched" if choice == "skip" else choice
            saved_mode = "patched" if saved_mode == "skip" else saved_mode
        elif choice == "patched":
            choice = None
        if choice != "patched" and not ctx.need_sysctl and not ctx.need_selinux:
            return run_user(exe_cmd, opts.workdir)
        keys = [key for key in modes if key != "only-app" or (ctx.need_sysctl and ctx.capsh)]
        if choice is None and opts.mmap_mode == "auto" and saved_skip and saved_mode in keys:
            choice = saved_mode
        while True:
            if choice is None and ctx.patched_cmd:
                error = dialog_error()
                if error:
                    print(f"Cannot show the low memory dialog, running the patched binary: {error}", file=sys.stderr)
                    choice = "patched"
            if choice is None:
                picked = ask_user_choice(ctx, keys, saved_mode, saved_skip)
                if picked is None:
                    return 1
                choice, skip = picked
                write_saved(choice, skip)
                saved_mode, saved_skip = choice, skip
            if choice == "only-app" and not ctx.need_sysctl:
                return fail("Access once is only needed when vm.mmap_min_addr is not 0. Choose another option.")
            if choice == "only-app" and ctx.capsh is None:
                return fail("capsh is not installed. Install libcap2-bin to start SheepShaver.")
            if choice == "patched":
                return run_user(ctx.patched_cmd, opts.workdir)
            if choice == "skip":
                return run_user(exe_cmd, opts.workdir)
            try:
                return run_elevated(choice, ctx)
            except AuthFailed as exc:
                # a refused or cancelled password or permission reopens the dialog; the error is shown if there is one
                if str(exc):
                    message_box(str(exc))
                choice = None
    except Interrupted as exc:
        return 128 + exc.signum
    finally:
        try:
            os.remove(opts.env_file)
        except FileNotFoundError:
            pass


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
