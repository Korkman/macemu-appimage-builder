# Classic Mac emulators for Linux

Many emulators run classic Mac OS on Linux, each with its own strengths. The tables compare those which emulate a Mac on a Linux desktop and are still developed or widely used, including some which you have to build from source.

The names link to our AppImage builders, or to the emulator itself where we have none.

✓ = yes, – = no or not documented, ◐ = partly

- [68k Macs: BasiliskII and its relatives](#68k-macs-basiliskii-and-its-relatives)
- [68k Macs: emulators of the hardware](#68k-macs-emulators-of-the-hardware)
- [PowerPC Macs: SheepShaver and similar](#powerpc-macs-sheepshaver-and-similar)
- [PowerPC Macs: emulators of the hardware](#powerpc-macs-emulators-of-the-hardware)
- [More emulators](#more-emulators)

BasiliskII, SheepShaver and similar emulators replace parts of the Mac with their own code, which makes them fast and easy to use. Emulators of the hardware recreate real models, so they run more versions of Mac OS and act more like the original, but often need more setup.

## 68k Macs: BasiliskII and its relatives

| | [BasiliskII](https://github.com/Korkman/macemu-appimage-builder) | [BasiliskII-cat7](https://github.com/Korkman/macemu-cat7-appimage) | [BasiliskII-SSS](https://github.com/Korkman/shapeshiftshaver-appimage) | [Chameleon](https://github.com/Korkman/chameleon-appimage) | [Basilisk68k](https://github.com/Korkman/basilisk68k-appimage) | [rcarmo](https://github.com/rcarmo/macemu-jit) |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 |
| Available as | AppImage | AppImage | AppImage | AppImage | AppImage | .deb, source |
| **Runs on** | | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ | source only |
| aarch64 | ✓ | – | ✓ | ✓ | – | ✓ |
| i386 | ✓ | – | – | – | – | – |
| **Speed** | | | | | | |
| JIT on x86 | ✓ | ✓ | ✓ | – | ✓ | ✓ |
| JIT on aarch64 | – | – | – | – | – | ✓ |
| Original CPU speed | – | – | – | – | ✓ | – |
| **Sharing with Linux** | | | | | | |
| Shared folder | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Clipboard | – | – | ✓ | – | ✓ | – |
| Internet without setup | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | | |
| Built-in printer | – | ◐ PDF | – | ◐ PDF | ✓ | – |
| Sound input | – | ✓ | – | – | ✓ | – |
| Several monitors | – | – | – | – | ✓ up to 3 | – |
| Gamepad | – | – | – | – | ✓ | – |
| Scanner | – | – | – | – | ✓ | – |
| **Handling** | | | | | | |
| Manages several Macs | – | – | – | ✓ | – | – |
| Sandbox | – | – | – | ✓ | – | – |
| Settings while running | – | – | ✓ | – | – | – |
| Remote control (VNC) | – | – | – | – | – | ✓ |

## 68k Macs: emulators of the hardware

| | [Snow](https://github.com/twvd/snow) | [Mini vMac](https://www.gryphel.com/c/minivmac/) | [POM68K](https://github.com/habib256/pom68k) | [Livadix](https://github.com/md0-code/Livadix) | [ClassicMac](https://github.com/amcchord/ClassicMac) | sdlmac [1](https://github.com/rlucencic/sdlmac), [2](https://github.com/rlucencic/sdlmac2), [3](https://github.com/rlucencic/sdlmac3) |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | 1–7.x | 1–7.5.5 | up to 8.1 | 1–8.1 | 1.1–8.1 | up to 7.6.1 |
| Models | 128K to LC III | 128K to Classic, II | 128K to Quadra 950, PowerBooks | 128K to Quadra 950, PowerBooks | 512K to Classic, Quadra 800 | Plus to Classic, II, LC to LC III |
| Available as | program | program, source | AppImage | program | AppImage | source |
| **Runs on** | | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| aarch64 | ✓ | source only | ✓ | ✓ | – | ✓ |
| i386 | – | ✓ | – | – | – | – |
| **Speed** | | | | | | |
| JIT on x86 | – | – | ◐ 68040 only | ✓ | ✓ | – |
| JIT on aarch64 | – | – | ◐ 68040 only | ✓ | – | – |
| Original CPU speed | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| **Sharing with Linux** | | | | | | |
| Shared folder | ◐ transfer tool | ◐ transfer tool | ✓ AppleShare | ✓ AppleShare | ◐ Quadra 800 | – |
| Clipboard | ◐ text | ◐ transfer tool | ◐ text | – | ◐ paste text | – |
| Internet without setup | ◐ needs drivers | – | ✓ | ✓ | ◐ Quadra 800 | – |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | | |
| Built-in printer | ◐ PNG | – | ✓ | – | ◐ Quadra 800 | – |
| Sound input | – | – | – | ✓ | – | – |
| Several monitors | – | – | ◐ PowerBooks | – | – | – |
| Gamepad | – | – | – | – | – | ◐ as keys |
| **Handling** | | | | | | |
| Manages several Macs | ◐ workspace files | – | ◐ session files | ✓ | ✓ | – |
| Settings while running | ✓ | ◐ speed, size | ✓ | ✓ | ◐ disks | ✓ |
| Save states | ✓ | – | ✓ | – | – | – |
| Debugger | ✓ | – | ✓ | – | – | – |

## PowerPC Macs: SheepShaver and similar

| | [SheepShaver](https://github.com/Korkman/macemu-appimage-builder) | [SheepShaver-cat7](https://github.com/Korkman/macemu-cat7-appimage) | [ShapeShiftShaver](https://github.com/Korkman/shapeshiftshaver-appimage) | [Chameleon](https://github.com/Korkman/chameleon-appimage) | [rcarmo](https://github.com/rcarmo/macemu-jit) | [SheepRazor](https://github.com/ibraud/SheepRazor) | [Blue](https://github.com/mcbridet/Blue) |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | up to 9.0.4 | up to 9.2.x | 9.0.4 | up to 9.0.4 | up to 9.0.4 | 9.0.4–9.2.2 | 8.5–9.2.2 |
| Available as | AppImage | AppImage | AppImage | AppImage | source | program, source | AppImage |
| **Runs on** | | | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| aarch64 | ✓ | – | ✓ | ✓ | ✓ | ✓ | ✓ |
| i386 | ✓ | – | – | – | – | – | – |
| **Speed and processor** | | | | | | | |
| JIT on x86 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| JIT on aarch64 | – | – | ✓ | ✓ | ✓ | ✓ | ✓ |
| AltiVec | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | – |
| 3D (RAVE) | – | ◐ no GPU | ✓ | ✓ | – | ✓ | ✓ |
| **Sharing with Linux** | | | | | | | |
| Shared folder | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Clipboard | – | – | ✓ | – | – | – | ✓ |
| Internet without setup | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | | | |
| Built-in printer | – | ◐ PDF | – | ◐ PDF | – | – | ◐ PDF |
| Sound input | – | ✓ | – | – | – | – | ✓ |
| USB pass-through | – | ✓ | – | – | – | – | ✓ |
| Gamepad | – | – | – | – | – | ◐ experimental | ✓ |
| **Handling** | | | | | | | |
| Settings window | ✓ | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| Manages several Macs | – | – | – | ✓ | – | – | ✓ |
| Sandbox | – | – | – | ✓ | – | – | – |
| Settings while running | – | – | ✓ | – | – | – | ✓ |
| Helps when Mac OS freezes | – | – | ✓ | – | – | – | – |
| Remote control (VNC) | – | – | – | – | ✓ | – | – |

## PowerPC Macs: emulators of the hardware

| | [DingusPPC](https://github.com/Korkman/dingusppc-appimage) | [Livadix](https://github.com/md0-code/Livadix) | [ClassicMac](https://github.com/amcchord/ClassicMac) | [OpenPowerMac](https://github.com/codingncaffeine/OpenPowerMac) |
|---|:-:|:-:|:-:|:-:|
| **Mac OS** | 7.1.2–9.2.2 | up to 9.2.2 | 8.5–9.2.2 | 9 |
| Mac OS X | ✓ 10.0–10.3 | ✓ 10.2 | ✓ 10.2–10.4 | – |
| Models | Power Mac 6100, 7500, G3 and others | Power Mac 5200 to G3, PowerBooks, Pippin | Power Mac G4, G5, Pippin | Power Mac G4 |
| Available as | AppImage | program | AppImage | .deb, program |
| **Runs on** | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ |
| aarch64 | ✓ | ✓ | – | – |
| **Speed and processor** | | | | |
| JIT on x86 | – | ✓ | ✓ | ✓ |
| JIT on aarch64 | – | ✓ | – | – |
| AltiVec | – | – | ✓ | ✓ |
| 3D | – | – | ✓ | ◐ no GPU |
| **Sharing with Linux** | | | | |
| Shared folder | – | ✓ AppleShare | ✓ most models | ◐ read-only |
| Clipboard | – | – | ◐ paste text | – |
| Internet without setup | – | ✓ | ✓ | – |
| Drop disk images on the window | ✓ | ✓ | ✓ | ◐ files |
| **Devices** | | | | |
| Built-in printer | – | – | ✓ | – |
| Sound input | – | ✓ | – | – |
| **Handling** | | | | |
| Settings window | – | ✓ | ✓ | ✓ |
| Manages several Macs | – | ✓ | ✓ | – |
| Debugger | ✓ | – | – | – |

## More emulators
These are harder to set up, cover special cases or are no longer developed:
- [MAME](https://www.mamedev.org/) emulates many 68k and PowerPC Macs among thousands of other machines. How well they work differs by model.
- [QEMU](https://www.qemu.org/) emulates a Quadra 800 and Power Macs, up to Mac OS X. ClassicMac is based on it. cat7 has versions with [more 68k Macs](https://github.com/cat7/m68k-rom) and [other Power Macs](https://github.com/cat7/qemu), which have to be built from source on Linux.
- [MacPhoenix](https://github.com/sirmick/mac-phoenix) shows the Mac (SE, IIci, Quadra 650 or G3) in a web browser. Source only.
- [Granny Smith](https://github.com/pappadf/granny-smith) runs in a web browser and emulates 56 models, including the Lisa.
- [RustyPPC](https://github.com/rickgcn/rustyppc) emulates a Power Mac G3. It has no window on Linux yet. Source only.
- [uMac](https://github.com/evansm7/umac) is a minimal Macintosh 128K and 512K. Source only.
- [PCE](http://www.hampa.ch/pce/) emulates early Macs and other old computers.
- [µvMac](https://github.com/InvisibleUp/uvmac), based on Mini vMac, and [Shoebill](https://github.com/pruten/Shoebill), a Macintosh II for A/UX, are no longer developed. Source only on Linux.

The [2026 Emulator Rollup](https://www.emaculation.com/forum/viewtopic.php?t=12844) in the E-Maculation forum lists even more, also for other systems.

## Notes
- The tables are based on the documentation and partly on the source code of the emulators as of December 2026. Most of the features have not been tested by us. Many of these projects change quickly.
- **JIT** translates the Mac's program code for your processor, which is much faster than interpreting it. "JIT on x86" applies to every x86 platform the emulator is available for.
- **Built-in printer:** where it says PDF or PNG, pages are saved or opened as such a file instead of being sent to a printer.
- **Chameleon, rcarmo, Livadix and ClassicMac** run both kinds of Macs, so they are in two tables.
- **rcarmo** stands for rcarmo's project macemu-jit, with experimental versions of BasiliskII and SheepShaver, made mainly for the Raspberry Pi. The releases only have packages of BasiliskII, which draw directly to the screen, without a desktop. They were older than the source code when we looked, so the current JIT and SheepShaver have to be built from source.
- **Snow** shares files with a transfer tool which runs in Mac OS, and its internet access needs network drivers installed there. Which Mac OS versions run depends on the model. The table describes version 1.6.0.
- **Mini vMac** emulates a Macintosh Plus, and there are separate variations for other models. The Macintosh II is incomplete. Most options, such as the model and the screen size, are fixed when it is built. Small tools which run in Mac OS transfer files and the clipboard. The stable version 36.04 is from 2018. The [community version](https://github.com/minivmac/minivmac) continues it and can be built for aarch64.
- **POM68K** and **Livadix** share folders through a built-in AppleShare server, which you open in the Chooser. According to its author, the ARM version of Livadix has not been tried on real hardware yet.
- **ClassicMac** can download ready-made systems. It needs glibc 2.39 or newer (Ubuntu 24.04, Debian 13). Sharing, internet and printing are not available for all of its models.
- **sdlmac** is a family of three programs: the first for the Plus, SE and Classic, the second for the LC and II, and the third for the LC II and LC III.
- **SheepRazor** is at an early stage, and its releases are marked as pre-releases. Its program for x86_64 needs glibc 2.43 or newer, otherwise it has to be built from source.
- **Blue** does not use SheepShaver's code, but works in a similar way. It replaces the lowest layer of Mac OS with its own.
- **OpenPowerMac** is an alpha version. It needs the ROM of the graphics card in addition to that of the Mac.
