# Building your own

If you want to tinker with the code or just dislike downloading binaries from strangers on github, here's how the compile script works and how to use it.

### Prerequisites for building
* Any Linux system
* Docker, or podman (see [below](#building-with-podman))
* qemu-user with binfmt support for cross architecture builds
  <br>(for Debian: `apt-get install qemu-user-static`)
* AppImageLauncher NOT installed ([interferes](https://github.com/TheAssassin/AppImageLauncher/issues/407) with running AppImages inside Docker)

If you don't meet the prerequisites, the [Dockerfile](https://github.com/Korkman/macemu-appimage-builder/blob/main/docker/Dockerfile) might still be of help.

### Compile
```
git clone https://github.com/Korkman/macemu-appimage-builder.git
cd macemu-appimage-builder
sudo ./compile
```
The process will delete all files in the directory "output" and produce a new build.
`compile` takes up to three optional arguments: platform, "debug" and target stage.
Platform choices can be found within `compile`, target stage choices within the Dockerfile.
Examples:
```
# build combined package for x86_64
sudo ./compile x86_64
# build BasiliskII package only, for x86_64
sudo ./compile x86_64 basilisk2
# leave out the second, patched SheepShaver x86_64 binary (see PATCHES.md below)
sudo SKIP_LOWMEM_BINARY=y ./compile x86_64
# build without running the tests (see Tests below)
sudo SKIP_TESTS=y ./compile x86_64
# enter debug shell for the SheepShaver build environment in i386
sudo ./compile i386 debug buildenv-sheepshaver
```
The "debug" mode enters a shell at the desired stage instead of producing an output directory.
The compile directory is available in `/compiledir`.

### Building with podman
With `ENGINE=podman`, the build uses podman instead of Docker and needs no `sudo`. The other options work the same:
```
ENGINE=podman ./compile x86_64
```
The images are then stored in your home directory. To purge them, use the commands below with `podman` instead of `sudo docker`.

### Purge docker images
Once you are satisfied with your build you can purge the created Docker images to reclaim
disk space with

```
sudo docker rmi $(sudo docker images -q macemu-build)
sudo docker system prune
```
(the latter is a generic command to delete all unused
and untagged images)

### The build process explained
Builds are done through use of a Dockerfile. The script `compile` passes configuration variables to `docker build`. This makes the base distribution easily swappable (as long as it's Debian based) and keeps build dependencies in easy to purge containers. Also each step inside the Dockerfile is cached, so iterations are quick when something breaks or changes are made.

### Emulator source
The emulators are built from the branch `appimage` of [Korkman/macemu](https://github.com/Korkman/macemu), a fork which follows [kanjitalk755/macemu](https://github.com/kanjitalk755/macemu) and adds a few changes. [PATCHES.md](docker/build/PATCHES.md) describes them.

To build something else:
```
# another branch or tag, for example an earlier version of the source
sudo MACEMU_REF=appimage-20261225-8fe06ea0 ./compile x86_64
# upstream without our changes
sudo MACEMU_REPO=https://github.com/kanjitalk755/macemu MACEMU_REF=master SKIP_LOWMEM_BINARY=y ./compile x86_64
# your own copy of the source, in docker/build/macemu
sudo MACEMU_SOURCE=local ./compile x86_64
```

### Releases
The workflow [release.yml](.github/workflows/release.yml) checks daily whether the emulator source or the files which affect the build have changed. If so, it builds all platforms and publishes them together as the release `continuous`. If one build fails, nothing is published and the next run tries again.

The file `sources.txt` in the release records what it was built from, and the check compares with it. Updated packages of the base distributions do not start a build. To include them, start the workflow by hand with "force". "Manual compile platform" builds a single platform without publishing it, the result is attached to the workflow run.

### Tests
SheepShaver builds end with a few automated tests from [docker/build/tests](docker/build/tests). If one fails, the build stops without producing output, and the build log contains lines starting with `FAILED`.

- `jit-test.sh` runs about 260 to 380 PowerPC instruction cases through the JIT and the interpreter and compares the results. It runs for each SheepShaver binary. Platforms without JIT (aarch64) skip it.
- `app-test.sh` unpacks the finished AppImage and checks that the binaries load, that the bundled Python and Tk work, that the launcher restores system settings, and that each choice and option starts the right binary. The dialog, the administrator prompt and the emulator are replaced with stand-ins.

They do not boot Mac OS or open a window, so try a new build before relying on it. BasiliskII has no tests. `SKIP_TESTS=y` builds without the tests.

### Build stages
Through the use of [multi-stage](https://docs.docker.com/develop/develop-images/multistage-build/) and [BuildKit](https://docs.docker.com/develop/develop-images/build_enhancements/), the process is partially parallelized.

The stage "buildenv" prepares all build dependencies, stages "buildenv-basilisk2" and "buildenv-sheepshaver" compile and package to "/output" inside the image. For x86_64, the stage "sheepshaver-lowmem-y" compiles a second SheepShaver binary with low memory redirection, which "buildenv-sheepshaver" adds to the AppImage. The stages "basilisk2", "sheepshaver" and "combined" reduce the image to the contents of "/output". The script `compile` passes options so the build process will extract the final image to the host directory ./output.

