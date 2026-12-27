# macemu-appimage-builder

[![Release](https://github.com/Korkman/macemu-appimage-builder/actions/workflows/release.yml/badge.svg)](https://github.com/Korkman/macemu-appimage-builder/actions/workflows/release.yml)

Builds the popular classic Macintosh emulators BasiliskII (68k Macs) and SheepShaver (PowerPC Macs)
from source ([kanjitalk755's repo](https://github.com/kanjitalk755/macemu) with [a few changes](docker/build/PATCHES.md)) for 32-/64-bit x86 and 64-bit ARM Linux and creates AppImages which run instantly on many Linux desktops.

## Mac emulator comparison table
More Mac emulators are available, many of them as AppImages, with varying feature sets (OS 9.2, OS X, sound input, ...). The [Mac emulator finder](https://korkman.github.io/mac-emulator-finder/) compares them for Linux, Windows, macOS and other systems.

## Usage
Download the [latest builds](https://github.com/Korkman/macemu-appimage-builder/releases). The continuous release is updated within about a day when the emulators or this repository change. Its page lists the versions it was built from.

### Marking the downloaded files executable
Using the SheepShaver AppImage file as an example, either use your preferred file manager or a terminal to mark it executable:
```
chmod +x ./SheepShaver-x86_64.AppImage
```

### Installing with the integrated installer (optional, recommended)
The best way to install is with the integrated installer. Open a terminal and run:
```
./SheepShaver-x86_64.AppImage --install
```

The AppImage will be copied to `$HOME/.local/bin/`[^1] and a menu item will be created. Besides the default startup which will read the "nogui" setting from your config file, two more actions will be available in the context menu: one skipping and one forcing the settings GUI to show.

### Creating a menu item without installing (optional)
Open a terminal, run
```
./SheepShaver-x86_64.AppImage --add-menu-item
```
The menu item will be placed in the "System" group and will point to the current location of the AppImage. You may have to log out and log in for the menu entries to appear. Whenever moving the AppImage just run the command again to update the menu item.

### Separate menu item for forced GUI startup (optional)
If you prefer having a dedicated menu item for the settings GUI, run
```
./SheepShaver-x86_64.AppImage --add-settings-menu-item
```


### Uninstalling, removing menu items
```
./SheepShaver-x86_64.AppImage --remove-menu-items
./SheepShaver-x86_64.AppImage --uninstall
```

### Managed installation with AppImageLauncher (not recommended)
AppImageLauncher is a tool to manage AppImages in a unified and integrated way. After installation, launching any AppImage will prompt whether to move the AppImage to a central location and integrate it in the desktop menu. Custom menu item actions are unsupported in older versions. If you need the "forced settings" option, upgrade to a more recent AppImageLauncher version or add an extra menu item after AppImageLauncher relocated the AppImage (default location assumed):
```
$HOME/Applications/SheepShaver_*.AppImage --add-settings-menu-item
```

### Configuration

Guides for setting up SheepShaver and Basilisk II are available on the excellent [E-Maculation Wiki](https://www.emaculation.com/doku.php/sheepshaver_basiliskii_linux) and their [forum](https://www.emaculation.com/forum/) provides additional help. Adding
```
nogui true
```
to your .sheepshaver_prefs / .basilisk_ii_prefs is highly recommended so the settings GUI is skipped by default (the prefs file is overwritten on each startup otherwise, discarding comments).

### Multiple installations
Multiple installations are possible, see [AppImage portable mode](https://docs.appimage.org/user-guide/portable-mode.html). The menu item installers will create and update only one instance, though, to keep things simple for users who move their single installation around and want to update the menu items. Copying and editing the menu item files is easy. Explore:
```
$HOME/.local/share/applications/com.github.korkman.macemu.SheepShaver.desktop
```

### Updating
Replace the AppImage with the new one, your settings are kept. If you used the integrated installer, run the new AppImage with `--install` again.

[Gear Lever](https://flathub.org/apps/it.mijorus.gearlever), AppImageLauncher and [AppImageUpdate](https://github.com/AppImageCommunity/AppImageUpdate) can also update the AppImages in place and only download the parts which changed. They always update to the continuous release, also from a snapshot. This works for AppImages downloaded after this feature was added, not for older ones.

### Checking a download (optional)
`SHA256SUMS` in each release contains the checksums. The AppImages and `sources.txt`, which lists the exact source versions, also have a signed attestation, which shows that they were built by this repository on GitHub. Check them with the [GitHub CLI](https://cli.github.com/):
```
gh attestation verify SheepShaver-x86_64.AppImage -R Korkman/macemu-appimage-builder
```

### CLI help and version information
```
./SheepShaver-x86_64.AppImage --help
./SheepShaver-x86_64.AppImage --version
```
The AppImage specific help is output before SheepShaver's. The --version flag will display build environment details and a combined "edition version" hash.

## FAQ

### Where to put startup.wav?
Download your favorite startup chime in WAVE format and name it startup.wav to have it play on startup. Place it into the same directory where the AppImages are located.

### Where will preferences be saved?
`$HOME/.config/SheepShaver` and `$HOME/.config/BasiliskII` respectively. The old locations `$HOME/.sheepshaver_prefs` and `$HOME/.basilisk_ii_prefs` still work when present and have precedence over the new ones. For portable homes, you can create a directory named `(APPIMAGE_BINARY).home` (for example `SheepShaver-x86_64.AppImage.home`) within the AppImage directory. See [AppImage portable mode](https://docs.appimage.org/user-guide/portable-mode.html).

### What is a "keycodes" file?
It translates the keys of your keyboard by their position, which international keyboards need. The AppImages contain [this file](keycodes). To use it, turn on "Use Raw Keycodes" in the settings and leave the file name empty, or set `keycodes true` in the prefs file.

To use a file of your own, enter its location in the settings (`keycodefile` in the prefs file). If you already use a downloaded file, it stays in use until you remove that entry.

### Will AppImages run on any Linux?
AppImages are portable Linux applications containing most of the libraries required to run[^2].
Their only dependency is having FUSE available (which basically every sane Linux desktop environment has).
If you don't have FUSE available, you can extract the contained files with the startup argument --appimage-extract.
The contained executable script "AppRun" will run the application.

### Anything else I should know about the AppImage builds?
* SheepShaver for i386 and x86_64 needs access to low memory addresses, which most Linux systems block (`vm.mmap_min_addr`, SELinux). The AppImage detects this and shows a dialog with your options on startup. Check "Do not show this again" to keep your choice, or start with `--mmap-mode=ask` to change it later.
  * x86_64: the AppImage contains two versions of SheepShaver. The preselected option runs a patched version which works without low memory access and without administrator rights, but is slightly slower (up to about 20% performance loss, see [benchmark](docker/build/PATCHES.md#macbench-5-results) for details). The other options allow low memory access, which requires administrator rights, and run the regular, faster version. If low memory access is already allowed, the regular version starts without asking. If you set `vm.mmap_min_addr` to 0 only for SheepShaver x86_64 in the past, you can restore your system's default and use the patched version.
  * i386: only the options which require administrator rights are available.
  * aarch64 does not need low memory access.
* The option "sdlrender" is currently set to "software" to maximize compatibility. You can launch with opengl rendering from the menu item context menu. Do not expect much of a difference in performance.
* To fight "phantom stuck keys" ([issue #20](https://github.com/Korkman/macemu-appimage-builder/issues/20)), patches are applied which either disable X server key repetition while running (default, repetition inside emulator works) or send key events to the X server to workaround the bug (cleaner, but not default as it triggers security dialogs on Wayland). See `--fix-phantom-keys` in `--help` for modes. This only applies when running on X11 or XWayland; native Wayland does not have the problem.
* On Wayland desktops, the patched version of SheepShaver x86_64 runs as a native Wayland application. To use XWayland instead, start it with the environment variable `SDL_VIDEODRIVER=x11`. The regular version and the i386 and aarch64 builds always default to XWayland.

## Building your own

See [BUILD.md](BUILD.md)

## AI usage disclosure
_Applies specifically to this repository, which contains scripts to build AppImages, and to [our changes to the emulators](docker/build/PATCHES.md). Does not apply to upstream SheepShaver or BasiliskII code._

This project started way before AI coding was a thing, so large parts are non-AI content. Recent additions, though, were partially AI coded with human guidance and review.

## Footnotes

[^1]: The path `$HOME/.local/bin` can in fact vary. See output of `systemd-path user-binaries`.

[^2]: Some libraries are in fact excluded and this can sometimes cause issues. Please file an issue if you encounter "missing symbol" or similar errors that point to ".so" files
