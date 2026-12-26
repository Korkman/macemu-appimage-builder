# Classic Mac emulators as AppImages

Several emulators run classic Mac OS on Linux, each with its own strengths. The tables compare the ones available as AppImages. The names link to the projects which build them.

✓ = yes, – = no or not documented, ◐ = partly

## 68k Macs

| | [BasiliskII](https://github.com/Korkman/macemu-appimage-builder) | [BasiliskII-cat7](https://github.com/Korkman/macemu-cat7-appimage) | [BasiliskII-SSS](https://github.com/Korkman/shapeshiftshaver-appimage) | [Chameleon](https://github.com/Korkman/chameleon-appimage) | [Basilisk68k](https://github.com/Korkman/basilisk68k-appimage) |
|---|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 | 7–8.1 |
| **Runs on** | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ |
| aarch64 | ✓ | – | ✓ | ✓ | – |
| i386 | ✓ | – | – | – | – |
| **Speed** | | | | | |
| JIT on x86 | ✓ | ✓ | ✓ | – | ✓ |
| JIT on aarch64 | – | – | – | – | – |
| Original CPU speed | – | – | – | – | ✓ |
| **Sharing with Linux** | | | | | |
| Shared folder | ✓ | ✓ | ✓ | ✓ | ✓ |
| Clipboard | ✓ | ✓ | ✓ | – | ✓ |
| Internet without setup | ✓ | ✓ | ✓ | ✓ | ✓ |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | |
| Built-in printer | – | ◐ PDF | – | ◐ PDF | ✓ |
| Sound input | – | ✓ | – | – | ✓ |
| Several monitors | – | – | – | – | ✓ up to 3 |
| Gamepad | – | – | – | – | ✓ |
| Scanner | – | – | – | – | ✓ |
| **Handling** | | | | | |
| Manages several Macs | – | – | – | ✓ | – |
| Sandbox | – | – | – | ✓ | – |
| Settings while running | – | – | ✓ | – | – |

## PowerPC Macs

| | [SheepShaver](https://github.com/Korkman/macemu-appimage-builder) | [SheepShaver-cat7](https://github.com/Korkman/macemu-cat7-appimage) | [ShapeShiftShaver](https://github.com/Korkman/shapeshiftshaver-appimage) | [Chameleon](https://github.com/Korkman/chameleon-appimage) | [DingusPPC](https://github.com/Korkman/dingusppc-appimage) |
|---|:-:|:-:|:-:|:-:|:-:|
| **Mac OS** | up to 9.0.4 | up to 9.2.x | 9.0.4 | up to 9.0.4 | 7.1.2–9.2.2 |
| Mac OS X | – | – | – | – | ✓ 10.0–10.3 |
| **Runs on** | | | | | |
| x86_64 | ✓ | ✓ | ✓ | ✓ | ✓ |
| aarch64 | ✓ | – | ✓ | ✓ | ✓ |
| i386 | ✓ | – | – | – | – |
| **Speed and processor** | | | | | |
| JIT on x86 | ✓ | ✓ | ✓ | ✓ | – |
| JIT on aarch64 | – | – | ✓ | ✓ | – |
| AltiVec | ✓ | ✓ | ✓ | ✓ | – |
| 3D (RAVE) | – | ◐ no GPU | ✓ | ✓ | – |
| Recreates real hardware | – | – | – | – | ✓ |
| **Sharing with Linux** | | | | | |
| Shared folder | ✓ | ✓ | ✓ | ✓ | – |
| Clipboard | ✓ | ✓ | ✓ | – | – |
| Internet without setup | ✓ | ✓ | ✓ | ✓ | – |
| Drop disk images on the window | ✓ | ✓ | ✓ | ✓ | ✓ |
| **Devices** | | | | | |
| Built-in printer | – | ◐ PDF | – | ◐ PDF | – |
| Sound input | – | ✓ | – | – | – |
| USB pass-through | – | ✓ | – | – | – |
| **Handling** | | | | | |
| Settings window | ✓ | ✓ | ✓ | ✓ | – |
| Manages several Macs | – | – | – | ✓ | – |
| Sandbox | – | – | – | ✓ | – |
| Settings while running | – | – | ✓ | – | – |
| Helps when Mac OS freezes | – | – | ✓ | – | – |
| Debugger | – | – | – | – | ✓ |

## Notes
- The tables are based on the documentation and source code of the emulators as of December 2026. Most of the features have not been tested in the AppImages.
- **JIT** translates the Mac's program code for your processor, which is much faster than interpreting it. "JIT on x86" applies to every x86 platform the AppImage exists for.
- **Built-in printer:** where it says PDF, pages are saved or opened as a PDF instead of being sent to a printer.
- **Chameleon** runs both kinds of Macs, so it is in both tables.
