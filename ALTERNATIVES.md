# Classic Mac emulators for Linux

Several emulators run classic Mac OS on Linux, each with its own strengths. The tables compare those we build AppImages of and some others. The names link to our AppImage builders, or to the emulator itself where we have none.

✓ = yes, – = no or not documented, ◐ = partly

## 68k Macs

| | [BasiliskII](https://github.com/Korkman/macemu-appimage-builder) | [BasiliskII-cat7](https://github.com/Korkman/macemu-cat7-appimage) | [BasiliskII-SSS](https://github.com/Korkman/shapeshiftshaver-appimage) | [Chameleon](https://github.com/Korkman/chameleon-appimage) | [Basilisk68k](https://github.com/Korkman/basilisk68k-appimage) | [macemu-jit](https://github.com/rcarmo/macemu-jit) | [Snow](https://github.com/twvd/snow) | [Mini vMac](https://www.gryphel.com/c/minivmac/) |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 | 1–7.x | 1–7.5.5 |
| Available as | AppImage | AppImage | AppImage | AppImage | AppImage | .deb, source | program (zip) | program (tgz), source |
| **Runs on** | | | | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ | source only | ✓ | ✓ |
| aarch64 | ✓ | – | ✓ | ✓ | – | ✓ | ✓ | source only |
| i386 | ✓ | – | – | – | – | – | – | ✓ |
| **Speed** | | | | | | | | |
| JIT on x86 | ✓ | ✓ | ✓ | – | ✓ | ✓ | – | – |
| JIT on aarch64 | – | – | – | – | – | ✓ | – | – |
| Original CPU speed | – | – | – | – | ✓ | – | ✓ | ✓ |
| Recreates real hardware | – | – | – | – | – | – | ✓ | ◐ |
| **Sharing with Linux** | | | | | | | | |
| Shared folder | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ◐ transfer tool | ◐ transfer tool |
| Clipboard | – | – | ✓ | – | ✓ | – | ◐ text | ◐ transfer tool |
| Internet without setup | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ◐ needs drivers | – |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | | | | |
| Built-in printer | – | ◐ PDF | – | ◐ PDF | ✓ | – | ◐ PNG | – |
| Sound input | – | ✓ | – | – | ✓ | – | – | – |
| Several monitors | – | – | – | – | ✓ up to 3 | – | – | – |
| Gamepad | – | – | – | – | ✓ | – | – | – |
| Scanner | – | – | – | – | ✓ | – | – | – |
| **Handling** | | | | | | | | |
| Manages several Macs | – | – | – | ✓ | – | – | ◐ workspace files | – |
| Sandbox | – | – | – | ✓ | – | – | – | – |
| Settings while running | – | – | ✓ | – | – | – | ✓ | ◐ speed, size |
| Save states | – | – | – | – | – | – | ✓ | – |
| Remote control (VNC) | – | – | – | – | – | ✓ | – | – |
| Debugger | – | – | – | – | – | – | ✓ | – |

## PowerPC Macs

| | [SheepShaver](https://github.com/Korkman/macemu-appimage-builder) | [SheepShaver-cat7](https://github.com/Korkman/macemu-cat7-appimage) | [ShapeShiftShaver](https://github.com/Korkman/shapeshiftshaver-appimage) | [Chameleon](https://github.com/Korkman/chameleon-appimage) | [DingusPPC](https://github.com/Korkman/dingusppc-appimage) | [macemu-jit](https://github.com/rcarmo/macemu-jit) |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | up to 9.0.4 | up to 9.2.x | 9.0.4 | up to 9.0.4 | 7.1.2–9.2.2 | up to 9.0.4 |
| Mac OS X | – | – | – | – | ✓ 10.0–10.3 | – |
| Available as | AppImage | AppImage | AppImage | AppImage | AppImage | source |
| **Runs on** | | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| aarch64 | ✓ | – | ✓ | ✓ | ✓ | ✓ |
| i386 | ✓ | – | – | – | – | – |
| **Speed and processor** | | | | | | |
| JIT on x86 | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| JIT on aarch64 | – | – | ✓ | ✓ | – | ✓ |
| AltiVec | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| 3D (RAVE) | – | ◐ no GPU | ✓ | ✓ | – | – |
| Recreates real hardware | – | – | – | – | ✓ | – |
| **Sharing with Linux** | | | | | | |
| Shared folder | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| Clipboard | – | – | ✓ | – | – | – |
| Internet without setup | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | | |
| Built-in printer | – | ◐ PDF | – | ◐ PDF | – | – |
| Sound input | – | ✓ | – | – | – | – |
| USB pass-through | – | ✓ | – | – | – | – |
| **Handling** | | | | | | |
| Settings window | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| Manages several Macs | – | – | – | ✓ | – | – |
| Sandbox | – | – | – | ✓ | – | – |
| Settings while running | – | – | ✓ | – | – | – |
| Helps when Mac OS freezes | – | – | ✓ | – | – | – |
| Remote control (VNC) | – | – | – | – | – | ✓ |
| Debugger | – | – | – | – | ✓ | – |

## Notes
- The tables are based on the documentation and source code of the emulators as of December 2026. Most of the features have not been tested by us.
- **JIT** translates the Mac's program code for your processor, which is much faster than interpreting it. "JIT on x86" applies to every x86 platform the emulator is available for.
- **Built-in printer:** where it says PDF or PNG, pages are saved or opened as such a file instead of being sent to a printer.
- **Chameleon** runs both kinds of Macs, so it is in both tables.
- **macemu-jit** is an experimental version of BasiliskII and SheepShaver, made mainly for the Raspberry Pi. The releases only have packages of BasiliskII, which draw directly to the screen, without a desktop. They were older than the source code when we looked, so the current JIT and SheepShaver have to be built from source.
- **Snow** recreates early Macs from the 128K to the LC III, including the SE/30 and the IIx, but no 68040 models. Which Mac OS versions run depends on the model. It shares files with a transfer tool which runs in Mac OS, and its internet access needs network drivers installed there. The table describes version 1.6.0.
- **Mini vMac** is small and simple. It emulates a Macintosh Plus, and there are separate variations for others from the 128K to the Classic, and for the Macintosh II, which is incomplete. Most options, such as the model and the screen size, are fixed when it is built. Small tools which run in Mac OS transfer files and the clipboard. The stable version 36.04 is from 2018. The [community version](https://github.com/minivmac/minivmac) continues it and can be built for aarch64.
