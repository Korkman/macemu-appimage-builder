"""Tests for launcher.py. Run by app-test.sh with the Python bundled in the AppDir.
usage: launcher-test.py APPDIR"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from types import SimpleNamespace

sys.dont_write_bytecode = True
APPDIR = os.path.abspath(sys.argv.pop(1))
sys.path.insert(0, os.path.join(APPDIR, "usr", "share", "macemu"))
import launcher  # noqa: E402


class BundledTk(unittest.TestCase):
    def test_tk_loads(self):
        # without a display, Tk must get as far as looking for one; missing libraries or scripts fail earlier
        os.environ.pop("DISPLAY", None)
        launcher.setup_tcl(APPDIR)
        self.assertIn("no display name", launcher.dialog_error() or "")
        # the build system has these installed as well, so check that the bundled ones were used
        self.assertTrue(os.environ.get("TK_LIBRARY", "").startswith(APPDIR), "Tk scripts are not bundled")
        with open("/proc/self/maps") as maps:
            loaded = {line.split()[-1] for line in maps if re.search(r"/lib(tk|tcl)[^/]*\.so", line)}
        self.assertEqual(len(loaded), 2, loaded)
        self.assertEqual([lib for lib in loaded if not lib.startswith(APPDIR)], [])


class RootScript(unittest.TestCase):
    """Runs the generated root scripts on temporary files instead of the real settings."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp)
        self.sysctl = os.path.join(self.tmp, "mmap_min_addr")
        self.selinux = os.path.join(self.tmp, "selinux")
        self.started = os.path.join(self.tmp, "started")
        setsebool = os.path.join(self.tmp, "setsebool")
        self.write(setsebool, f'#!/bin/sh\necho "$2" > {self.selinux}\n')
        os.chmod(setsebool, 0o755)
        self.write(self.sysctl, "65536\n")
        self.write(self.selinux, "off\n")
        original = launcher.MMAP_SYSCTL
        launcher.MMAP_SYSCTL = self.sysctl
        self.addCleanup(setattr, launcher, "MMAP_SYSCTL", original)
        self.ctx = SimpleNamespace(need_sysctl=True, need_selinux=True, sysctl_value="65536",
                                   setsebool=setsebool, launcher_pid=os.getpid())

    @staticmethod
    def write(path, text):
        with open(path, "w") as f:
            f.write(text)

    def settings(self):
        with open(self.sysctl) as a, open(self.selinux) as b:
            return a.read().strip(), b.read().strip()

    def start(self, choice, argv=None):
        proc = subprocess.Popen(["sh", "-c", launcher.root_script(choice, self.ctx, self.started, argv)],
                                env=launcher.host_env())
        self.addCleanup(proc.wait)
        self.addCleanup(proc.kill)
        return proc

    def wait_started(self):
        for _ in range(100):
            if os.path.exists(self.started):
                return
            time.sleep(0.05)
        self.fail("the root script did not start")

    def test_until_exit_restores(self):
        proc = self.start("all-until-exit")
        self.wait_started()
        self.assertEqual(self.settings(), ("0", "on"))
        os.remove(self.started)
        self.assertEqual(proc.wait(timeout=10), 0)
        self.assertEqual(self.settings(), ("65536", "off"))

    def test_until_exit_restores_when_terminated(self):
        proc = self.start("all-until-exit")
        self.wait_started()
        self.assertEqual(self.settings(), ("0", "on"))
        proc.terminate()
        proc.wait(timeout=10)
        self.assertEqual(self.settings(), ("65536", "off"))

    def test_until_reboot_keeps(self):
        proc = self.start("all-until-reboot")
        self.wait_started()
        os.remove(self.started)
        proc.wait(timeout=10)
        self.assertEqual(self.settings(), ("0", "on"))

    def test_only_app_leaves_sysctl_and_passes_status(self):
        seen = os.path.join(self.tmp, "seen")
        proc = self.start("only-app", ["sh", "-c", f"cat {self.sysctl} {self.selinux} > {seen}; exit 7"])
        self.assertEqual(proc.wait(timeout=10), 7)
        with open(seen) as f:
            self.assertEqual(f.read().split(), ["65536", "on"])
        self.assertEqual(self.settings(), ("65536", "off"))


if __name__ == "__main__":
    unittest.main()
