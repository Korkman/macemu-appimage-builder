# Emulator patches

The Docker build applies these patches to the current [kanjitalk755/macemu](https://github.com/kanjitalk755/macemu) source before compiling. They change the emulators themselves, not the AppImage packaging, and are derived from macemu, so its license applies to them.

[apply-patches.sh](apply-patches.sh) applies them in this order. Patches 1 to 4 (`common`) go into every build. Patches 5 and 6 (`lowmem`) only go into `SheepShaver-lowmem`, the second SheepShaver binary in the x86_64 AppImage:

| # | Patch | Affects | Needs |
|---|---|---|---|
| 1 | [release-held-keys.patch](release-held-keys.patch) | BasiliskII and SheepShaver, all platforms | |
| 2 | [xtest-key-reset.patch](xtest-key-reset.patch) | both, SDL3 builds on X11 / XWayland | 1 |
| 3 | [xtest-key-reset-sdl2.patch](xtest-key-reset-sdl2.patch) | both, SDL2 builds on X11 / XWayland | 1 |
| 4 | [sheepshaver-x86_64-jit-r15.patch](sheepshaver-x86_64-jit-r15.patch) | SheepShaver x86_64, both binaries | |
| 5 | [sheepshaver-linux-x86_64-jit.patch](sheepshaver-linux-x86_64-jit.patch) | `SheepShaver-lowmem` | |
| 6 | [sheepshaver-linux-x86_64-lowmem.patch](sheepshaver-linux-x86_64-lowmem.patch) | `SheepShaver-lowmem` | 4, 5 |

## Phantom keys (1, 2, 3)

**Problem:** when the emulator window is created or focused, a random key sometimes appears to be pressed and repeats until another key is pressed. See [issue #20](https://github.com/Korkman/macemu-appimage-builder/issues/20). Native Wayland does not have this problem.

**release-held-keys.patch** releases all keys in the emulated keyboard when the window is created or gains focus.

**xtest-key-reset.patch** and **xtest-key-reset-sdl2.patch** add the workarounds selected with `--fix-phantom-keys` (`MACEMU_FIX_PHANTOM_KEYS`). They are the same change for SDL3 and SDL2:
- `set-repeat` (default) turns off key repeat on the X server while the emulator runs and restores it on exit.
- `send-key` releases the keys which the X server reports as held, using XTest.
- `none` disables the workaround.

They also print the SDL video driver in use to the terminal.

**Origin:** written for this repository.
**Can be dropped when:** SDL or the emulators no longer receive phantom keys on X11 and XWayland.

## SheepShaver x86_64 register fix (4)

**Problem:** the precompiled AltiVec opcodes overwrite the CPU register `r15`, which the JIT does not restore. Whether this crashes depends on how the compiler uses `r15` in `powerpc_cpu::execute()`. In `SheepShaver-lowmem` it holds the pointer to the emulated CPU, so the AltiVec instructions `lvewx` and `stvewx` crash without the patch. The regular binary only crashes with other compiler options, for example `-march=native`.

**sheepshaver-x86_64-jit-r15.patch** saves `r15` when entering JIT code, in the Linux and macOS opcode files. It does not affect speed noticeably.

**Origin:** written for this repository.
**Upstream status:** not reported yet.
**Can be dropped when:** upstream saves `r15`.

## SheepShaver x86_64 without low memory privileges (5, 6)

**Problem:** SheepShaver keeps the first 12 KB of Mac memory ("page zero") at the same address on the host. Linux blocks that region (`vm.mmap_min_addr`, SELinux), so the regular SheepShaver does not start without root rights or changed system settings.

**sheepshaver-linux-x86_64-jit.patch** moves page zero into a normal buffer inside SheepShaver. It also corrects register and structure mismatches between the JIT and its precompiled opcodes, and adds instruction cache and thread synchronization.

**sheepshaver-linux-x86_64-lowmem.patch** completes it:
- Uses the precompiled opcodes which redirect page zero accesses to the buffer. Upstream has them for macOS.
- Emulates accesses from the few opcodes without that redirection when they fault.
- Keeps the Mac's Kernel Data at its real address, which Linux does not block.
- Defaults to Wayland with X11 as fallback. Upstream forces X11 because of the low memory mapping. `SDL_VIDEODRIVER` overrides the default.

**Cost:** redirecting makes JIT memory accesses slower. See the [MacBench 5 results](#macbench-5-results). In a synthetic test with a lot of memory accesses, code takes about 25% longer. Code without memory accesses is not affected. The address check deliberately contains no jump: large programs have more checks than the CPU can predict jumps for, and with a jump the same test took up to four times as long. Because of this cost, the x86_64 AppImage contains both binaries, and a dialog on startup lets users choose.

**Origin:** patch 5 is the work of [guimaraeslucas](https://github.com/guimaraeslucas), patch 6 was written for this repository and builds on it. See [Sources and our changes](#sources-and-our-changes).
**Upstream status:** #343 was declined on 2026-12-21 because of the speed cost, and because Linux has a workaround (changing the system settings). Expect to maintain both patches here.
**Can be dropped when:** upstream runs on x86_64 Linux without mapping page zero.

i386 has no patched binary and always needs access to low memory.

**Building without them:** `sudo SKIP_LOWMEM_PATCHES=y ./compile x86_64` leaves out the second binary. The dialog then only offers ways to allow low memory access, as on i386.

### Sources and our changes

The original is [macemu pull request #343](https://github.com/kanjitalk755/macemu/pull/343) by guimaraeslucas, which adds 278 lines and removes 26. We took it from the copy in [Zac-OS-9](https://github.com/chromasystemprofessional/Zac-OS-9/blob/main/emulation/patches/sheepshaver-linux-x86_64-jit.patch). That copy lacks four changed lines of the pull request, which switch Linux to the redirecting opcodes.

| Patch | Lines added / removed | Source |
|---|---|---|
| 5, `jit` | 276 / 24 | Pull request #343, all of it except those four lines. Every added and removed line is unchanged. We only updated line numbers and one context line to match current upstream. |
| 6, `lowmem` | 284 / 259 | Ours, except for the four missing lines of #343 (2 / 2). |

Patch 6 changes the result of #343 in these places:

- **Fault handler** (`sigsegv.cpp`, 113 / 56): #343 emulates faulting accesses for a few instruction forms. Ours replaces that code, covers more of them and only accepts faults from JIT code.
- **Address check** (`basic-` and `ppc-dyngen-ops-x86_64_macos.hpp`, 155 / 196): replaces the check in upstream's macOS opcodes with a shorter one without a jump, and adapts the 39 opcodes which contain it. #343 uses these opcodes unchanged.
- **Startup** (`main_unix.cpp`, 12 / 5) **and address translation** (`vm.hpp`, 2 / 0): keep Kernel Data at its real address and default to Wayland.

In total, patch 6 replaces 61 of the 276 lines added by patch 5. The other 215 are used as guimaraeslucas wrote them.

### MacBench 5 results

Measured on a laptop with an Intel Core i7-1260P in eco mode, which gives more consistent results than performance mode but lower scores. One run per binary. Higher scores are better. Percentages are relative to the regular SheepShaver. Each binary used its default video driver.

| Test | PowerMac G3/300 | Regular, X11 | Patched, Wayland |
|---|---|---|---|
| Processor | 1000 | 1706 | 1492 (−13%) |
| Floating Point | 1000 | 3116 | 2802 (−10%) |
| Graphics | 1000 | 7452 | 6342 (−15%) |
| Publishing Graphics | 1000 | 7811 | 6454 (−17%) |

Treat the percentages as approximate: the same binary has scored up to 25% differently between sessions, depending among other things on CPU temperature. To compare the binaries, warm up the CPU and alternate between them in one session.

## Updating the patches

The build always uses the latest upstream source. Most upstream changes do not affect the patches:

- **Changes elsewhere, or code which moved within a file:** the patches apply as they are.
- **Changes to the lines next to a patched place:** the patch usually still applies, with a warning in the build log. Check that the result is correct and regenerate the patch when convenient.
- **Changes to the patched lines themselves:** the build stops and names the patch. It must be regenerated.

To regenerate, commit each patch separately on top of upstream, so that each one can be exported on its own:

1. Clone upstream: `git clone --depth 1 https://github.com/kanjitalk755/macemu`
2. For each patch in the order above: apply it with `patch -p1`, fix rejected hunks by hand, and commit.
3. Export each commit with `git diff <commit>~1 <commit>` to its patch file.
4. In an unmodified clone, run `apply-patches.sh <path to docker/build> common` and then `apply-patches.sh <path to docker/build> lowmem` to check that all of them apply without a warning.

Keep our own SheepShaver x86_64 changes in the lowmem patch, so the JIT patch stays comparable to its origin.

When adding, removing or reordering a patch, update `apply-patches.sh` and this file.
