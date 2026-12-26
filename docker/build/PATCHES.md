# Changes to the emulators

The AppImages are built from the branch `appimage` of [Korkman/macemu](https://github.com/Korkman/macemu). It contains the current [kanjitalk755/macemu](https://github.com/kanjitalk755/macemu) source with these branches merged:

| Branch | Affects |
|---|---|
| [phantom-keys](https://github.com/Korkman/macemu/commits/phantom-keys) | BasiliskII and SheepShaver, all platforms |
| [bundled-keycodes](https://github.com/Korkman/macemu/commits/bundled-keycodes) | BasiliskII and SheepShaver, all platforms |

A workflow in that repository merges them with upstream daily. If a branch no longer merges, the workflow fails and `appimage` stays at its last version, so builds continue with older source. The [README](https://github.com/Korkman/macemu/blob/sync/README.md) there explains how to change, add or remove a branch. Each AppImage contains the exact commit it was built from in `usr/local/share/version-macemu`.

Upstream merged two more changes, which were made for these AppImages, on 2026-12-26. They are described here too, because the x86_64 AppImage depends on them: [jit-preserve-r15](#jit-preserve-r15) and [lowmem-redirect](#lowmem-redirect).

The emulators are licensed separately from this repository, and so are these changes.

## phantom-keys

**Problem:** when the emulator window is created or focused, a random key sometimes appears to be pressed and repeats until another key is pressed. See [issue #20](https://github.com/Korkman/macemu-appimage-builder/issues/20). Native Wayland does not have this problem.

**Change:** releases all keys in the emulated keyboard when the window is created or gains focus. On X11 and XWayland, it also adds the workarounds selected with `--fix-phantom-keys` (`MACEMU_FIX_PHANTOM_KEYS`):
- `set-repeat` (default) turns off key repeat on the X server while the emulator runs and restores it on exit.
- `send-key` releases the keys which the X server reports as held, using XTest.
- `none` disables the workaround.

They also print the SDL video driver in use to the terminal.

**Origin:** written for these AppImages.
**Can be dropped when:** SDL or the emulators no longer receive phantom keys on X11 and XWayland.

## bundled-keycodes

**Problem:** without a file name in the settings, the emulators look for the `keycodes` file in the directory they were installed to (`/usr/local/share`). An AppImage is not installed there, so its bundled file was never found.

**Change:** if the settings name no file, the emulators use the one in the environment variable `MACEMU_KEYCODES`. `AppRun` sets it to the bundled file.

**Origin:** written for these AppImages.
**Can be dropped when:** upstream finds the file relative to the program.

## jit-preserve-r15

**Problem:** the precompiled AltiVec opcodes overwrite the CPU register `r15`, which the JIT does not restore. Whether this crashes depends on how the compiler uses `r15` in `powerpc_cpu::execute()`. If it holds the pointer to the emulated CPU, the AltiVec instructions `lvewx` and `stvewx` crash without this change. This was the case in an earlier `SheepShaver-lowmem`, and in the regular binary with options like `-march=native`. Small code changes can bring it back, so both binaries get the change.

**Change:** saves `r15` when entering JIT code, in the Linux and macOS opcode files. It does not affect speed noticeably.

**Origin:** written for these AppImages.
**Upstream status:** merged in [macemu pull request #350](https://github.com/kanjitalk755/macemu/pull/350).

## lowmem-redirect

**Problem:** SheepShaver keeps the first 12 KB of Mac memory ("page zero") at the same address on the host. Linux blocks that region (`vm.mmap_min_addr`, SELinux), so the regular SheepShaver does not start without root rights or changed system settings.

**Change:** adds the configure option `--enable-lowmem-redirect`, which our build uses for `SheepShaver-lowmem`:
- Moves page zero into a normal buffer inside SheepShaver.
- Uses a variant of the precompiled macOS opcodes, which redirect page zero accesses to the buffer.
- Emulates accesses from the few opcodes without that redirection when they fault.
- Keeps the Mac's Kernel Data at its real address, which Linux does not block.
- Defaults to Wayland with X11 as fallback. Upstream forces X11 because of the low memory mapping. `SDL_VIDEODRIVER` overrides the default.

Without the option, the compiled code does not change, so the regular `SheepShaver` is built from the same source.

**Cost:** redirecting makes JIT memory accesses slower. See the [MacBench 5 results](#macbench-5-results). In a synthetic test with a lot of memory accesses, code takes about 25% longer. Code without memory accesses is not affected. The address check deliberately contains no jump: large programs have more checks than the CPU can predict jumps for, and with a jump the same test took up to four times as long. Because of this cost, the x86_64 AppImage contains both binaries, and a dialog on startup lets users choose.

**Origin:** based on [macemu pull request #343](https://github.com/kanjitalk755/macemu/pull/343) by [guimaraeslucas](https://github.com/guimaraeslucas). See [Sources and our changes](#sources-and-our-changes).
**Upstream status:** merged in [macemu pull request #349](https://github.com/kanjitalk755/macemu/pull/349), as an option which is off by default. The original #343 was declined on 2026-12-21 because of the speed cost, and because Linux has a workaround (changing the system settings).

i386 has no such binary and always needs access to low memory.

**Building without it:** `SKIP_LOWMEM_BINARY=y ./compile x86_64` leaves out the second binary. The dialog then only offers ways to allow low memory access, as on i386.

### Sources and our changes

The original is [macemu pull request #343](https://github.com/kanjitalk755/macemu/pull/343) by guimaraeslucas. We first took it from the copy in [Zac-OS-9](https://github.com/chromasystemprofessional/Zac-OS-9/blob/main/emulation/patches/sheepshaver-linux-x86_64-jit.patch).

**From #343:** the idea to use the macOS opcodes on Linux, the buffer for page zero, the matching JIT register assignment, and the changes which skip the low memory mapping at startup.

**Changed by us:**
- The redirection is a configure option. #343 always enables it on Linux x86_64.
- The address check in the opcodes is shorter and has no jump. This affects 39 opcodes, which are in files of their own.
- The fault handler covers more instruction forms and only accepts faults from JIT code.
- Kernel Data stays at its real address, and Wayland is the default.

**Left out**, because the redirection does not need it: atomic operations and a pause in locks, instruction cache flushes, a range check for jumps, and a check of structure offsets at startup.

### MacBench 5 results

Measured on a laptop with an Intel Core i7-1260P in eco mode, which gives more consistent results than performance mode but lower scores. One run per binary. Higher scores are better. Percentages are relative to the regular SheepShaver. Each binary used its default video driver. The Mac screen was set to 24-bit color. Other settings are not comparable: with 8-bit color, Publishing Graphics scored less than half.

| Test | PowerMac G3/300 | Regular, X11 | Patched, Wayland |
|---|---|---|---|
| Processor | 1000 | 1706 | 1475 (−14%) |
| Floating Point | 1000 | 3116 | 2863 (−8%) |
| Graphics | 1000 | 7452 | 6427 (−14%) |
| Publishing Graphics | 1000 | 7811 | 6437 (−18%) |

Treat the percentages as approximate: the same binary has scored up to 25% differently between sessions, depending among other things on CPU temperature. To compare the binaries, warm up the CPU and alternate between them in one session.
