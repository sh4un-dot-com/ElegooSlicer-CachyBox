# ElegooSlicer-CachyBox
### Elegoo Slicer on Linux and FreeBSD

On Arch/CachyOS, Fedora, and Debian, the installer runs the **Elegoo Slicer** AppImage in an Ubuntu 24.04 LTS container using **Distrobox** and **Podman**. The container provides the AppImage's runtime libraries and integrates with your desktop and GPU.

On [FreeBSD](#freebsd), Linuxulator runs the same Elegoo Slicer AppImage in an Ubuntu 24.04 chroot with software rendering.

---

## Features

* **Latest release resolution:** Resolves the latest Linux AppImage from the official Elegoo GitHub releases by default, with overrides available via `--url` or `ELEGOO_URL`.
* **Hardware-aware detection:** Automatically identifies Nvidia, AMD, or Intel GPUs and sets up the correct driver stack.
* **Manual hardware override:** Lets you force Nvidia, AMD, Intel, or Generic rendering during setup.
* **Opt-in Nvidia host setup:** On Arch/CachyOS, the installers can optionally install `nvidia-container-toolkit` and generate `/etc/cdi/nvidia.yaml` for you.
* **Image source selection:** Choose between a stock Ubuntu 24.04 image or a locally built image from the included GPU-specific `containerfile.*` definitions.
* **Automatic resource management:** The exported launcher stops the Distrobox container when the Elegoo Slicer window closes.
* **Desktop integration:** Installs a cleaned-up launcher with corrected icon paths and exported menu entries.
* **Network retry handling:** Retries the install with explicit DNS settings if release downloads fail due to resolver issues.

---

## Prerequisites

The official Linux AppImage targets x86-64. Install the host tools for your distribution.

| Host | Command |
| :--- | :--- |
| Arch/CachyOS | `sudo pacman -S --needed distrobox podman curl pciutils` |
| Fedora | `sudo dnf install distrobox podman /usr/bin/curl pciutils` |
| Debian | `sudo apt update` followed by `sudo apt install distrobox podman uidmap dbus-user-session curl pciutils` |

The Linux installer has been tested with rootless Podman on Fedora 44 and Debian 13.

Install the `fish` package if you prefer the Fish installer. Run the Elegoo Slicer installer as your regular desktop user so Podman and Distrobox use your account.

On Debian, sign out and back in if you just installed `dbus-user-session`. This starts the user D-Bus session for rootless Podman.

For Nvidia acceleration, install the host GPU driver and `nvidia-container-toolkit`, then make sure a CDI spec is available under `/etc/cdi/` or `/var/run/cdi/`. Fedora and Debian can use the instructions for their package manager. [NVIDIA toolkit installation](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) · [NVIDIA CDI setup](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/cdi-support.html)

On Arch/CachyOS, you can let either installer do that host setup for you by passing `--configure-nvidia-host`.

---

## Installation

These steps cover Linux. For a FreeBSD desktop, follow the [FreeBSD setup](#freebsd).

1. **Clone your copy of the repository and enter the directory:**

   ```bash
   git clone https://github.com/AkitaEngineering/ElegooSlicer-CachyBox.git
   cd ElegooSlicer-CachyBox
   ```

2. **Run the default Bash installer:**

   ```bash
   chmod +x install.sh
   ./install.sh
   ```

   On Arch/CachyOS, add `--configure-nvidia-host` if you want the installer to install `nvidia-container-toolkit` and generate `/etc/cdi/nvidia.yaml` before taking the Nvidia path:

   ```bash
   ./install.sh --configure-nvidia-host
   ```

   If you want the Fish variant instead:

   ```bash
   chmod +x install.fish
   ./install.fish
   ```

   Fish supports the same opt-in host setup flag:

   ```bash
   ./install.fish --configure-nvidia-host
   ```

3. **Answer the prompts.**

   The installer will:
   * detect your GPU and let you override the driver stack,
   * optionally build a custom container image,
   * resolve the latest Elegoo Slicer Linux AppImage unless you override it,
   * extract the AppImage inside the container, and
   * export the application into your desktop menu.

Once complete, Elegoo Slicer will appear in your application launcher. Closing the window automatically stops the container.

---

## FreeBSD

Experimental support uses Linuxulator and unprivileged `chroot -n` on FreeBSD amd64. It has been tested on FreeBSD 15.1. The app uses X11 or Xwayland and Mesa software rendering. Allow several GiB for the Ubuntu packages and AppImage.

### Set up the host

Clone the repository, enter it, and run the following commands as root. Setup enables the Linux ABI and the `security.bsd.unprivileged_chroot` sysctl, bootstraps Ubuntu 24.04 under `/compat/elegoo-slicer`, and installs the runtime libraries.

```sh
pkg install debootstrap jq
sh freebsd/setup.sh
```

Setup shares the host's `/tmp` for the X11 socket and mounts `/home` and `/usr/home` when present. If your home directory is elsewhere, mount it inside the chroot at the same absolute path before running the installer.

To keep the runtime available after reboot, add `security.bsd.unprivileged_chroot=1` to `/etc/sysctl.conf` if your system defaults to `0`. Add these entries to `/etc/fstab` once. Use the home mount that matches your filesystem. If `/home` and `/usr/home` are aliases, setup creates the corresponding alias inside the chroot and you only need the `/home` entry.

```fstab
devfs      /compat/elegoo-slicer/dev      devfs      rw,late                       0 0
tmpfs      /compat/elegoo-slicer/dev/shm  tmpfs      rw,late,size=1g,mode=1777      0 0
fdescfs    /compat/elegoo-slicer/dev/fd   fdescfs    rw,late,linrdlnk               0 0
linprocfs  /compat/elegoo-slicer/proc     linprocfs  rw,late                       0 0
linsysfs   /compat/elegoo-slicer/sys      linsysfs   rw,late                       0 0
/tmp       /compat/elegoo-slicer/tmp      nullfs    rw,late                       0 0
/home      /compat/elegoo-slicer/home     nullfs    rw,late                       0 0
```

The [FreeBSD Handbook's Linux binary compatibility chapter](https://docs.freebsd.org/en/books/handbook/linuxemu/#linuxemu-debootstrap) describes these mounts.

### Install, upgrade, and remove the app

As your desktop user, check the chroot and install the AppImage.

```sh
sh freebsd/install.sh --check
sh freebsd/install.sh
```

Open **Elegoo Slicer** from the application menu or run `~/.local/bin/elegoo-slicer-freebsd`. Open model files from within your shared home directory.

The launcher disables the splash screen for new profiles to avoid a startup stall under Linuxulator. If you bring an existing profile and launch stalls at the splash screen, close Elegoo Slicer and set `show_splash_screen` to `false` in the `app` section of `~/.config/ElegooSlicer/ElegooSlicer.conf`.

The Home tab rendered blank in FreeBSD testing. Open **Prepare** to use the slicer workspace.

To slice an existing 3MF project that already contains printer and filament settings, run this from the project directory within your shared home.

```sh
~/.local/bin/elegoo-slicer-freebsd --slice 0 --export-3mf sliced.3mf project.3mf
```

You can also use `./install.sh` with Bash installed or `./install.fish` with Fish installed. Both accept `--check`, `--dry-run`, `--url URL`, `--log-file PATH`, `--non-interactive`, and `--uninstall` on FreeBSD. Use `--url` or `ELEGOO_URL` to select a specific amd64 Linux AppImage.

Close the app before rerunning the installer to upgrade it. Run `sh freebsd/install.sh --uninstall`, `./uninstall.sh`, or `./uninstall.fish` to remove the app and its desktop entry. The Ubuntu chroot stays available for reinstalling. Uninstallation keeps your profiles by default.

---

## File Structure

| File | Purpose |
| :--- | :--- |
| `install.sh` | Bash installer for Linux and FreeBSD. |
| `install.fish` | Optional Fish-shell installer variant. |
| `uninstall.sh` / `uninstall.fish` | Remove containers, images, launchers, and optional config. |
| `freebsd/` | Ubuntu chroot setup, per-user installation, and desktop launcher for FreeBSD. |
| `containerfile.[gpu]` | Local image build recipes for AMD, Nvidia, and Intel paths. |
| `docker-compose.yml` | Compose-based launch path for Elegoo Slicer. |

---

## Functionality Summary

1. **GPU override:** Detects your hardware but still lets you choose the final driver stack.
2. **Image source options:** Use Ubuntu 24.04 directly or build a tuned local image.
3. **Auto-stop launcher:** Exported desktop entries shut down the container when the app exits.
4. **Desktop cleanup:** Exported launchers are rewritten to avoid `/run/host` icon path issues.

---

## Advanced Usage: Podman Compose

On Linux, you can bypass the interactive installers and run the container manually.

1. Export the desired image and Containerfile variables:
   * Fish: `set -x ELEGOO_IMAGE elegoo-custom-amd; set -x ELEGOO_CONTAINERFILE containerfile.amd`
   * Bash: `export ELEGOO_IMAGE=elegoo-custom-amd; export ELEGOO_CONTAINERFILE=containerfile.amd`

2. Optional: override the release URL if you want a specific AppImage:
   * Fish: `set -x ELEGOO_URL https://github.com/ELEGOO-3D/ElegooSlicer/releases/download/.../ElegooSlicer_Linux_....AppImage`
   * Bash: `export ELEGOO_URL=https://github.com/ELEGOO-3D/ElegooSlicer/releases/download/.../ElegooSlicer_Linux_....AppImage`

3. Launch:

   ```bash
   podman compose up
   ```

On first launch, the compose setup builds the selected image if needed, resolves the latest Linux AppImage, and caches the extracted runtime under `~/.local/share/elegoo-slicer/`. Later runs only refresh that cache when the resolved release URL changes.

---

## Linux Troubleshooting

* **DNS errors:** The installer retries with `--dns 1.1.1.1` and `--dns 8.8.8.8` if container-side downloads fail.
* **Nvidia install hangs at container creation:** Install `nvidia-container-toolkit`, generate a CDI spec such as `sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml`, then rerun the installer. On Arch/CachyOS you can also rerun with `--configure-nvidia-host` or choose the automatic setup prompt. If CDI support is unavailable, the scripts fall back to Generic rendering.
* **Broken icons:** Run `update-desktop-database ~/.local/share/applications` after install.

---

## FAQ

### Why use Distrobox?

Elegoo Slicer ships as a Linux AppImage, but containerizing it avoids host-library mismatches that are common on rolling-release distros while keeping the application integrated into the desktop.

### Does the Linux container use GPU acceleration?

The Linux container can pass GPU devices through directly via `/dev/dri` or the Nvidia stack for accelerated 3D previews.

### Where are my settings stored?

Configurations typically persist in `~/.config/ElegooSlicer/` on the host. They remain intact if you recreate the container unless you explicitly remove them during uninstall.

---

## Uninstallation

On Linux, run `./uninstall.sh` to remove the container, custom images, desktop entries, local runtime cache, and optionally your Elegoo Slicer configuration. See the [FreeBSD uninstall instructions](#install-upgrade-and-remove-the-app) for that platform.

If you want the Fish variant, run `./uninstall.fish`.

---

## Credits

Originally created by Sascha Schüller.

Forked, adapted for Elegoo Slicer, validated, and released by Akita Engineering.
