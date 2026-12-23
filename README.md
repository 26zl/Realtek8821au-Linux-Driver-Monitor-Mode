# Realtek 8821AU Monitor Mode Toolkit and Driver Install

> RTL8821AU/RTL8811AU USB WiFi adapter driver with one-command monitor mode for aircrack-ng, Wireshark, Kismet, and packet capture on Kali Linux, Ubuntu, Arch, Fedora, and Raspberry Pi OS.

**Fork of:** <https://github.com/morrownr/8821au-20210708>

> **Use only on networks you own or are explicitly allowed to test.** Monitor mode captures other people's wireless traffic; capturing, interfering with or attacking networks or devices without authorization is illegal in many countries. See also the ethical use note further down.

This repository is a fork of `morrownr/8821au-20210708`, which provides the driver for Realtek RTL8811AU/RTL8821AU USB adapters. The upstream project focuses exclusively on the driver itself and does not include any tools or scripts for setting the adapter into monitor mode.

This fork extends the upstream driver by adding an optional, user-friendly monitor mode setup that works across systemd-based distributions: Debian/Ubuntu, Linux Mint, Raspberry Pi OS, Arch Linux, Fedora, and others. The goal is to offer a streamlined and well-documented experience for wireless capture tools like Aircrack-ng, Wireshark, and Kismet, ensuring consistent workflows across desktop, laptop, and Raspberry Pi deployments.

What you get in this fork:

- DKMS/non-DKMS driver installer for the 8821au module (from upstream)
- An optional monitor-mode helper service, including scripts and a systemd unit, that simplifies enabling and maintaining monitor mode on the adapter
- **Hot-plug support** via udev — the adapter automatically enters monitor mode when plugged in, even after boot
- **Multi-distro network manager support** — keeps the adapter away from NetworkManager and ConnMan; with iwd nothing is configured persistently (iwd manages the adapter itself and may replace the interface, in which case start it with `--nointerfaces=<iface>`)
- **Channel hopping script** for passive scanning across 2.4 GHz and 5 GHz bands
- Helper scripts to adjust driver options and to revert the monitor mode configuration

## Driver, hardware & kernel compatibility

This fork documents **only** the monitor-mode additions. Everything about the driver itself — which adapters are supported, which kernels and compilers are tested, supported distributions, and driver build options — is maintained upstream and changes over time. It is intentionally **not duplicated here** so it can never go stale; refer to upstream and the reference files inherited in this repo:

- **Supported kernels, compilers & distros** → see the *Compatible Kernels* / *Tested Compilers* sections of the [upstream README](https://github.com/morrownr/8821au-20210708#readme)
- **Is my adapter supported? (USB device IDs)** → [`supported-device-IDs`](supported-device-IDs)
- **Driver build options** → [`8821au.conf`](8821au.conf), or run `sudo ./tools/edit-options.sh`
- **Driver FAQ & troubleshooting** → [`docs/FAQ.md`](docs/FAQ.md)
- **Concurrent (AP + station) mode** → [`docs/Concurrent_Mode.md`](docs/Concurrent_Mode.md)
- **Anything else about the driver** → [`morrownr/8821au-20210708`](https://github.com/morrownr/8821au-20210708)

## In-kernel driver (rtw88) or this driver

Linux 6.13 and newer ship an in-kernel driver for the same adapters, the module `rtw88_8821au` (before kernel 6.16 its USB driver, as `/sys/bus/usb/drivers/` shows it, is named `rtw_8821au`). `tools/monitor-mode.sh` and `tools/status.sh` work with either driver, so the out-of-tree driver is only needed if the in-kernel one does not work for your adapter or workflow; check with `iw dev` and `lsmod | grep -E '8821au'` before installing.

- `install-driver.sh` copies [`8821au.conf`](8821au.conf) to `/etc/modprobe.d/`, which blacklists `rtw88_8821au` so that only this driver loads.
- To go back to the in-kernel driver, run `sudo ./remove-driver.sh` (it deletes that file) and reboot. Check that no other file in `/etc/modprobe.d/` blacklists `rtw88_8821au`.

## Quick Start

1. Clone this repository and plug in the RTL8821AU/RTL8811AU USB adapter you plan to use.
2. From the repository root, run `sudo ./install-driver.sh`. The installer builds and installs the driver (DKMS when available) and prompts you to enable monitor mode. With Secure Boot on, the module must be signed with a key you enrolled (MOK) or it will not load; see [`docs/FAQ.md`](docs/FAQ.md).
   - Answer `y` and the script installs/enables `wlan-monitor-8821au.service`, so the adapter wakes up in monitor mode automatically after every reboot.
   - Answer `n` (or press Enter) to keep managed mode. You can enable monitor mode later with the helper script.
3. Reboot (recommended) and verify with `sudo systemctl status wlan-monitor-8821au.service` or `iw dev` that the interface is in monitor mode.

### Before vs After

**Without this fork** — 5 manual commands every time you reboot or re-plug the adapter:

```bash
sudo ip link set wlan1 down
sudo iw dev wlan1 set type monitor
sudo ip link set wlan1 up
sudo iw dev wlan1 set channel 6
sudo nmcli dev set wlan1 managed no
```

**With this fork** — one command, persistent across reboots and hot-plugs:

```bash
sudo ./install-driver.sh Monitor NoPrompt
```

### Non-interactive or advanced usage

- `sudo ./install-driver.sh Monitor NoPrompt` installs the driver and enables monitor mode without asking.
- Optional flags such as `TARGET_IFACE=wlxABC123` or `CHANNEL=6` are available when you need to pin a specific interface or default channel, but they are not required for the common single-adapter setup.

### Check and undo

- `./tools/status.sh` shows the driver, interface, mode and the installed service, NetworkManager/connman entries and udev rule.
- `sudo ./remove-driver.sh` removes the driver, the service, the helper, the udev rule and the NetworkManager/connman entries, and returns the interface to managed mode. `sudo ./remove-driver.sh MonitorOnly` removes only the monitor-mode helper and keeps the driver.
- `sudo ./install-driver.sh` keeps a changed `/etc/modprobe.d/8821au.conf` as `8821au.conf.bak-<timestamp>` (modprobe ignores it) before installing the default one.
- `sudo ./tools/save-log.sh` writes the driver's kernel log lines to `rtw.log` (needs `rtw_drv_log_level` above 1 in [`8821au.conf`](8821au.conf)); MAC addresses are masked, but check for SSIDs before posting it in an issue.

## Channel Hopping

The included channel hopping script cycles through Wi-Fi channels on a monitor-mode interface, useful for passive scanning with airodump-ng, Wireshark, or Kismet.

```bash
# Hop all 2.4 + 5 GHz channels (default)
sudo ./tools/channel-hop.sh wlan1

# Hop 2.4 GHz only
sudo ./tools/channel-hop.sh wlan1 2.4

# Hop 5 GHz only, 1 second per channel
sudo ./tools/channel-hop.sh wlan1 5 1

# Fast hopping (0.25s dwell)
sudo ./tools/channel-hop.sh wlan1 both 0.25
```

Press `Ctrl+C` to stop. Channels blocked by your regulatory domain are silently skipped.

**Important — fork & attribution:**
This repository is derived from the upstream work by morrownr. All upstream copyright and license terms still apply. Contributions intended for the original driver should be submitted as pull requests to `morrownr/8821au-20210708`. The monitor mode setup and helper tools included here are **exclusively maintained by this fork** and are not part of the upstream project.

**Important — monitor mode setup is exclusive to this fork:**
The upstream `morrownr/8821au-20210708` repository provides only the driver. This fork adds a dedicated monitor mode helper that automates common tasks such as unmanaging the device in NetworkManager, setting the interface type to monitor and setting the channel. This helper is an independent add-on maintained solely by this fork and is not bundled with or supported by the upstream project.

**Important — ethical use only:**
Monitor mode enables passive capture of wireless traffic. It is essential to use this capability responsibly and within the bounds of the law. Do not use these tools to capture, interfere with, or attack networks or devices without explicit authorization. This toolkit is intended strictly for educational purposes, legitimate research, diagnostics, and recovery of systems you are authorized to analyze.

## Current Development Status

**Work in Progress:** This fork is actively being developed to support Android systems by cross-compiling the driver for Android platforms. The aim is to extend the compatibility of the Realtek 8821AU/8811AU driver beyond traditional Linux desktop and server environments to include Android devices.

### What's Currently Being Worked On

- **Android Cross-Compilation Support**: Adapting the driver build system to compile for Android kernels and architectures

### Known Limitations

- **DFS channels**: Some 5 GHz DFS channels may be unavailable depending on your regulatory domain. The channel hopping script silently skips blocked channels; the monitor-mode helper does not force a blocked `CHANNEL`, it prints a warning and stays on the adapter's current channel.
- **Hot-plug timing**: The udev rule triggers a `systemctl restart` of the monitor-mode service. In rare cases the interface may take a few seconds to stabilize after plugging in. If monitor mode doesn't activate, run `sudo systemctl restart wlan-monitor-8821au.service` manually.
- **Manual fallback**: If automatic detection fails, you can always specify the interface explicitly:

  ```bash
  sudo TARGET_IFACE=wlan1 ./tools/monitor-mode.sh
  ```

### Stuck?

If you run into problems:

- For **monitor-mode, hot-plug, or channel-hopping** problems (the parts this fork adds), open an issue in this repository with details about your system and error messages.
- For **driver-level** issues — adapter not detected, build failures, kernel/compiler support — see [Driver, hardware & kernel compatibility](#driver-hardware--kernel-compatibility) above and the upstream project.
