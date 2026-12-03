# <a href="https://www.noureddine.org/research/joular/"><img src="https://raw.githubusercontent.com/joular/.github/main/profile/joular.png" alt="Joular Project" width="64" /></a> PowerJoular :zap:

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue)](https://www.gnu.org/licenses/gpl-3.0)
[![Ada](https://img.shields.io/badge/Made%20with-Ada-blue)](https://www.adaic.org)
[![Release](https://img.shields.io/github/v/release/joular/powerjoular)](https://github.com/joular/powerjoular/releases/latest)

![PowerJoular Logo](powerjoular.png)

PowerJoular is a command line tool that monitors, in real time, the power consumption of hardware components, processes and software, on Windows, Linux, macOS and FreeBSD.

Detailed documentation (including user and reference guides) is available at: [https://joular.github.io/powerjoular/](https://joular.github.io/powerjoular/).

## :arrow_down: Download

| Windows | Linux | macOS | FreeBSD | Any of them |
|:---:|:---:|:---:|:---:|:---:|
| <a href="https://apps.microsoft.com/detail/9NN1F124M8GJ?mode=direct"><img src="https://get.microsoft.com/images/en-us%20dark.svg" alt="Get it from Microsoft" width="140"/></a> | [![AUR](https://img.shields.io/aur/version/powerjoular?logo=archlinux&label=AUR)](https://aur.archlinux.org/packages/powerjoular) | | | [![Alire](https://img.shields.io/endpoint?url=https://alire.ada.dev/badges/powerjoular.json)](https://alire.ada.dev/crates/powerjoular) |
| `winget install Joular.PowerJoular` | `yay -S powerjoular` | | | `alr install powerjoular` |
| [Installer](https://github.com/joular/powerjoular/releases/latest) · [.exe](https://github.com/joular/powerjoular/releases/latest/download/powerjoular.exe) · [.zip](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-windows-amd64.zip) | [DEB and RPM](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-linux-packages.zip) · [x86_64](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-linux-amd64-glibc-2.35.zip) · [ARM64](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-linux-aarch64-glibc-2.35.zip) | [Apple Silicon](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-macos-arm64.zip) · [Intel](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-macos-x86_64.zip) | [x86_64](https://github.com/joular/powerjoular/releases/latest/download/powerjoular-freebsd-amd64.zip) | |

Which file to take, and the other ways to install it: see [Installation](#package-installation).

## :rocket: Features

- Monitor the power consumption of the CPU and the GPU of PCs and servers
- Monitor the power consumption of Raspberry Pi and Asus Tinker Board devices
- Monitor the power consumption of the CPU and the GPU of Nvidia Jetson modules
- Monitor the power consumption of Macs, Apple Silicon and Intel
- Monitor the power consumption of one process, or of one application and every process of it
- Monitor the power consumption from inside a virtual machine
- Export the power data to the terminal, to CSV files, and to a shared memory ring buffer
- Ships with a systemd service (daemon) to monitor the machine continuously
- Low overhead: written in Ada, compiled to native code, one binary with nothing to install alongside it

## Screenshots

#### Visual TUI (with `-i` argument):

![PowerJoular TUI windows](screenshots/windows-TUI-app.png)
![PowerJoular TUI macOS](screenshots/macos-TUI-app.png)
![PowerJoular TUI windows](screenshots/windows-TUI-noapp.png)

#### Default terminal view:

![PowerJoular CMD windows](screenshots/windows-cmd-app.png)
![PowerJoular CMD windows](screenshots/windows-cmd-noapp.png)
![PowerJoular CMD macOS](screenshots/macos-cmd-app.png)
![PowerJoular CMD macOS](screenshots/macos-cmd-noapp.png)

## :satellite: Supported platforms

PowerJoular runs on **Linux, macOS, Windows and FreeBSD**, on PCs, servers, Macs, and single-board computers.

| Component | Hardware | OS | Method | 
|---|---|---|---|
| CPU | Intel (since Sandy Bridge), AMD (Ryzen, EPYC) | Linux | RAPL through the powercap sysfs |
| CPU | Intel, AMD | Windows | RAPL through the [Energy Meter Interface](https://learn.microsoft.com/en-us/windows-hardware/drivers/powermeter/energy-meter-interface) (nothing to install), or the RAPL MSR through [PawnIO](https://pawnio.eu) or [Hubblo's RAPL driver](https://github.com/hubblo-org/windows-rapl-driver) |
| CPU | Nvidia Jetson (JetPack 5 and later) | Linux | INA3221 power monitors: the rail feeding the CPU, shared with the GPU on Orin NX, Orin Nano and Xavier NX |
| CPU | Raspberry Pi, Asus Tinker Board | Linux | Research-based regression power models |
| CPU | Apple Silicon (M series), Intel Macs | macOS | powermetrics, installed with macOS |
| CPU | Intel, AMD | FreeBSD | RAPL through the MSR registers, read with the [cpuctl(4)](https://man.freebsd.org/cgi/man.cgi?query=cpuctl&sektion=4) driver |
| GPU | Nvidia cards | Linux, Windows, FreeBSD | NVML, installed with the Nvidia driver |
| GPU | AMD cards | Linux | amdgpu hwmon sysfs |
| GPU | AMD cards | Windows | ADLX, installed with the AMD driver |
| GPU | Apple Silicon (M series) | macOS | powermetrics, installed with macOS |
| GPU | Nvidia Jetson with its own GPU rail (AGX Xavier, AGX Orin, Thor) | Linux | INA3221 power monitors |
| Whole machine | Any of the above, from inside a virtual machine | Linux, macOS, Windows, FreeBSD | A file the host writes the power to |

On macOS, both chips are read from powermetrics, which reports the power drawn over each cycle. Apple Silicon Macs give their CPU and the GPU built into the same chip. Intel Macs give the CPU only.

The supported single-board computers are the Raspberry Pi models 5B, 400, 4B, 3B+, 3B, 2B, 1B+, 1B and Zero W, and the Asus Tinker Board. Every revision of each model is supported, though the power model was trained on one particular revision, on which the accuracy is at its best.

PowerJoular does the energy and CPU usage measuring through two Ada libraries we developed:

- [Joular Core](https://github.com/joular/joularcore): for CPU and GPU energy and power consumption.
- [CPU Load](https://github.com/joular/cpuload): for CPU usage for the whole system, a specific PID, and a specific application (all its PIDs).

### Required privileges

- **Linux, PC or server**: reading RAPL files needs elevated privileges on the recent kernels (5.10 and newer), so run `sudo powerjoular`, or give read rights to the files. See [this issue](https://github.com/joular/powerjoular/issues/1).
- **Windows**: if using [Energy Meter Interface](https://learn.microsoft.com/en-us/windows-hardware/drivers/powermeter/energy-meter-interface) (EMI), no special privileges or driver are needed. Otherwise, a RAPL driver is needed, such as [PawnIO](https://pawnio.eu) or [Hubblo's RAPL driver](https://github.com/hubblo-org/windows-rapl-driver). The easiest way to get a signed version installed is the [PawnIO installer](https://pawnio.eu), or the [Scaphandre installer](https://github.com/hubblo-org/scaphandre/releases) for Hubblo's driver.
- **macOS**: `powermetrics` only runs as the superuser, so run `sudo powerjoular`. Without it, PowerJoular finds no power source and stops. Reading the CPU time of a process belonging to another user also needs root, so `-p` and `-a` on someone else's process need `sudo` too.
- **FreeBSD**: the RAPL registers are read through the `cpuctl(4)` driver, a module not in the GENERIC kernel: load it with `kldload cpuctl` (or `cpuctl_load="YES"` in `/boot/loader.conf`), then run `sudo powerjoular`, or run it as a member of the `kmem` group.
- **Nvidia Jetson**: JetPack 6 and later need no special privileges. JetPack 5 lets only root read the power monitors, so run `sudo powerjoular` there.
- **Raspberry Pi, and Nvidia and AMD graphic cards**: no special privileges needed.

PowerJoular uses Joular Core, which, on Windows, tries the Energy Meter Interface first, then PawnIO, then Hubblo's driver, keeping the first that answers. Nothing has to be configured for that.
Setting the `JOULARCORE_WINDOWS_RAPL` environment variable picks one instead of trying them in turn. Valid options: `emi`, `pawnio` or `hubblo`.
The Microsoft Store edition only has the Energy Meter Interface (see [Windows](#windows)).

## :bulb: Usage

Run `powerjoular`. With no option, it prints the power of the machine on the terminal, once a second, until Ctrl+C.

```bash
sudo powerjoular
```

On a terminal, PowerJoular shows its name and version when it starts. Set `NO_COLOR` to turn the colours off.

The following options are available:

| Option | What it does |
|---|---|
| `-h` | Show the help message |
| `-v` | Show the version number |
| `-t` | Print the power data on the terminal |
| `-i` | Show the visual TUI with power data on the whole terminal along with bars and a chart |
| `-d` | Print what the machine offers on start up |
| `-p pid` | Monitor the process with this number |
| `-a appName` | Monitor this application, and every process of it |
| `-f filename` | Add the power data to this file |
| `-o filename` | Keep only the latest power data in this file (the file is overwritten every second) |
| `-r` | Write the power data to a shared memory ring buffer |
| `-m filename` | Read the power of this machine from the file the host writes, when running inside a virtual machine |
| `-s format` | Format of that file, either `powerjoular` or `watts` |

Options can be mixed, except `-f` with `-o` and `-p` with `-a`, i.e., `powerjoular -tp 144` monitors the process 144 and prints it on the terminal.

Monitoring a process or an application writes **two** CSV files: the given filename for the entire system, and a second one for the monitored process or application, i.e., `-p 144 -f power.csv` writes `power.csv` and `power-144.csv`.

`-p` checks that the process can be read when PowerJoular starts, and refuses to start otherwise. Once that process has ended, its values read `n/a` (`-1` in the files) until PowerJoular is stopped, even if the system gives its number to a new process.

`-a` starts even when no process of the application is running, as it may be started later, and says so once. The name to give is the one of the program file itself: where `python3` is a link to `python3.12`, ask for `python3.12`.

`-i` shows the visual TUI: the power in large digits, a bar for the CPU and the GPU when there is a GPU (with `-p` or `-a`, the process's share of the CPU), a bar for the load, and a chart with one bar a second. A side panel lists what was found (CPU, GPU) and what is being written (`-f`, `-o`, `-r`). It works with every option, and stops with Ctrl+C. Messages that come while it is shown are printed when it closes. A window smaller than 50 by 16 gets the `-t` line instead, and a pipe or a file gets exactly what `-t` prints.

### Exporting to CSV

`-f` adds a row every second and starts the file with a header:

```
Timestamp,CPU Usage,Total Power,CPU Power,GPU Power
1756681930,0.2460,18.4500,15.2000,3.2500
```

The file of a monitored process or application has the CPU usage and the power of that process or application:

```
Timestamp,CPU Usage,CPU Power
1756681930,0.0310,1.8400
```

`-o` writes the latest measurement only: the file is rewritten every second and carries no header, which is a good option for another program polling it for the current value.

The time of the measurement is a Unix timestamp, the same one written to the ring buffer.

The power of a process or an application is its share of the CPU power, taken from its share of the CPU load.
On an AMD APU, the GPU reading already holds part of the power of the CPU cores, so the total power counts that part twice.

The Joular tools write their CSV files the same way: a `Timestamp` column in Unix seconds, columns separated by commas, four decimals, and the file of an application named after it, with the characters a file name cannot hold replaced by `_`.

PowerJoular never writes a CSV file through a symbolic link: `-o` writes a new file each time and renames it over the previous one, and `-f` starts a new file or appends to one that is not a link. A hard link is still followed when `-f` appends: Linux refuses to make one to another user's file, but macOS and FreeBSD don't. So when running PowerJoular as root, write the CSV files to a folder only root can write to (such as `/run/powerjoular` for the service), not to a shared folder such as `/tmp`.

Both value columns hold `-1.0000` for a second where the monitored process could not be read at all: it has stopped, or the system does not let us get the information needed.
That is not the same as `0.0000`, which means a process that was read and used no CPU time.

`-a` is the exception: an application with no running process at all is reported as `0.0000` and not as `-1.0000`, because we can't tell apart a name that matches nothing from a name whose processes did not use any CPU time. `-1.0000` still appears for `-a` when a process is found but the system does not let us read it.

### Exporting to a shared memory ring buffer

`-r` writes every measurement to a shared memory ring buffer, that any program on the same machine can read with low latency.

| OS | Where the area lives |
|---|---|
| Linux | `/dev/shm/powerjoular` |
| Windows | `%PROGRAMDATA%\powerjoular`, i.e. `C:\ProgramData\powerjoular` |
| macOS | `/tmp/powerjoular` |
| FreeBSD | `/tmp/powerjoular` |

The area is 288 bytes, in the byte order of the machine: a counter of 8 bytes, then 5 entries of 56 bytes each.

| Field | Type | Meaning |
|---|---|---|
| `timestamp` | unsigned, 8 bytes | Unix time in seconds |
| `cpu_power` | IEEE double | CPU power in watts |
| `gpu_power` | IEEE double | GPU power in watts |
| `total_power` | IEEE double | CPU plus GPU power in watts |
| `cpu_usage` | IEEE double | Load of the machine, from 0.0 to 1.0 |
| `pid_app_power` | IEEE double | CPU power of the monitored process or application in watts, zero when none is monitored, and `-1` when the one monitored could not be read |
| `pid_app_usage` | IEEE double | Load of the monitored process or application, from 0.0 to 1.0, zero when none is monitored, and `-1` when the one monitored could not be read |

A measurement goes in the entry the counter points at (`counter mod 5`), and the counter is raised afterwards. A reader follows the counter to know when a new measurement has landed, and the timestamps to know how old each entry is.

Only one PowerJoular should write to the ring buffer at the same time. A second run using `-r` replaces the file, so readers that open it after that, only see that run, while the first one goes on writing to a file no one can open any more. On Windows, the second run cannot replace the file while the first one, or a reader, has it open, and continues without the ring buffer.
The ring buffer is created every time PowerJoular starts: a file left at that path, by an earlier run or by anyone else, is deleted first, so PowerJoular never writes into a file it did not create. It is readable by everyone and writable only by the user running PowerJoular. The file is left in place when PowerJoular stops, so the last entries can still be read, and a reader that mapped it has to map it again when PowerJoular restarts. When the file cannot be created, PowerJoular carries on without the ring buffer.

### Monitoring inside a virtual machine

The hardware cannot be measured from inside a virtual machine, so the power value has to come from the host, with these steps:

- On the host, monitor power consumption of the virtual machine itself, and write its power to a file shared with the guest. You can use any program to monitor the VM's power consumption, but also PowerJoular.
- In the guest, run PowerJoular with `-m` pointing at the file the host writes and `-s` indicating the file format.

The two formats `-s` takes:

- `powerjoular`: the three column CSV that `-o` writes for a monitored process, timestamp, CPU load and power, where the power is the third column.
- `watts`: a file holding the power in watts and nothing else.

`-s` says what is inside the file, so it goes together with the program the host runs.

A negative power in the file, such as the `-1.0000` PowerJoular writes for a process it cannot read, is ignored: the last power read is kept, as it is when the file cannot be read at all.

**With PowerJoular on the host.** Monitor the specific process of the virtual machine, and not the whole system:

```bash
powerjoular -p 1234 -o /shared/vm-power.csv
```

This writes two files, and the one to share is the one with the process number: it alone holds the power of the virtual machine, while the other one holds the power of the whole host.

```bash
powerjoular -m /shared/vm-power-1234.csv -s powerjoular -t
```

**With another program on the host.** Have it write the power in watts and nothing else, then read that file with the `watts` format:

```bash
powerjoular -m /shared/vm-power.txt -s watts -t
```

## :package: Installation

PowerJoular is one binary that can be copied to any machine of the same architecture and run as it is. The files named below are on the [release page](https://github.com/joular/powerjoular/releases/latest).

| System | How to install |
|---|---|
| Windows 10 and 11 | `winget install --id Joular.PowerJoular --source winget`, or the installer `powerjoular-<version>-setup-windows-amd64.exe`, or `powerjoular.exe` as it is |
| Windows 11 | [The Microsoft Store](https://apps.microsoft.com/detail/9NN1F124M8GJ), or `winget install --id 9NN1F124M8GJ --source msstore`: the edition without drivers, see [Windows](#windows) |
| Arch Linux | From the [AUR](https://aur.archlinux.org/packages/powerjoular): `yay -S powerjoular` |
| Debian, Ubuntu, Raspberry Pi OS (64-bit) | The DEB package in `powerjoular-linux-packages.zip`: `sudo apt install ./powerjoular-glibc-2.35_<version>_amd64.deb` (`_arm64.deb` on a Raspberry Pi) |
| Fedora, RHEL 9, AlmaLinux 9, Rocky 9 | The RPM package in `powerjoular-linux-packages.zip`: `sudo dnf install ./powerjoular-glibc-2.35-<version>-1.x86_64.rpm` (`glibc-2.34` on RHEL 9 and its rebuilds) |
| Other Linux distributions, Nvidia Jetson | The binary in `powerjoular-linux-amd64-glibc-2.35.zip` or `powerjoular-linux-aarch64-glibc-2.35.zip`: see [Which Linux build to use](#which-linux-build-to-use) |
| macOS | The binary in `powerjoular-macos-arm64.zip` (Apple Silicon) or `powerjoular-macos-x86_64.zip` (Intel) |
| FreeBSD 14 and 15 | The binary in `powerjoular-freebsd-amd64.zip` |
| Any of them, with [Alire](https://alire.ada.dev) | `alr install powerjoular` builds it and puts it in `~/.alire/bin` |

The DEB and RPM packages, and the AUR package, also install the [systemd service](#hourglass-systemd-service-linux-only).

To build and install from a clone instead, two scripts are in the `installer` folder, for Linux:

- `installer/bash-installer/build-install.sh`: builds the program and installs the binary in `/usr/bin` along with the systemd service.
- `installer/bash-installer/uninstall.sh`: removes both again.

### Windows

PowerJoular comes in two editions on Windows, the same program apart from the drivers:

| Edition | Where to get it | Windows | Processor read through |
|---|---|---|---|
| Full | The installer (`powerjoular-<version>-setup-windows-amd64.exe`), `powerjoular.exe` or `powerjoular-windows-amd64.zip` on the release page, or `winget install --id Joular.PowerJoular --source winget` | 10 and 11 | The Energy Meter Interface, PawnIO or Hubblo's driver |
| Microsoft Store | [The Microsoft Store](https://apps.microsoft.com/detail/9NN1F124M8GJ), or `winget install --id 9NN1F124M8GJ --source msstore` | 11 | The Energy Meter Interface only, as the Store takes no driver nor admin rights |

Both editions make `powerjoular` a command of every terminal; with both installed, the first one found in `PATH` runs.
Started from the Start menu, or with a double click on `powerjoular.exe`, PowerJoular opens in a window of its own and shows the whole screen view (`-i`). If it finds no power source there, it waits for Enter before the window closes.

### Which Linux build to use

PowerJoular binary runs on the glibc version it was built on or a newer one (but not an older one), so more than one build is published and every file says which glibc version was used:

| File | Architectures | Runs on |
|---|---|---|
| `powerjoular-glibc-2.35`, `powerjoular-glibc-2.35_*.deb`, `powerjoular-glibc-2.35-*.rpm` | x86_64 and aarch64 | Ubuntu 22.04 and newer, Debian 12 and newer, Raspberry Pi OS bookworm and newer, Fedora 36 and newer |
| `powerjoular-glibc-2.34`, `powerjoular-glibc-2.34_*.deb`, `powerjoular-glibc-2.34-*.rpm` | x86_64 only | The same, and also RHEL 9, AlmaLinux 9, Rocky 9 and CentOS Stream 9 |

Take the `2.34` build if you are unsure, or if the other version gives you a `version 'GLIBC_2.35' not found`. Both are the exact same program with the only difference being the C library (glibc) they were linked against.

Nvidia Jetson with JetPack 5 runs Ubuntu 20.04, whose glibc (2.31) is older than both: build the [binary with no dependencies at all](#a-binary-with-no-dependencies-at-all) on any aarch64 Linux machine, and copy it to the Jetson. The Nvidia readings it may not get (NVML) give no power on a Jetson anyway.

## :floppy_disk: Compilation

PowerJoular is written in Ada and needs GNAT 11 or newer, together with the [Joular Core](https://github.com/joular/joularcore) and [CPU Load](https://github.com/joular/cpuload) libraries.

### With Alire

[Alire](https://alire.ada.dev/) fetches the two libraries on its own, so this is the shortest way:

```bash
alr build
```

The binary lands in `bin/powerjoular`.

### With GNAT and GPRBuild

Check out the two libraries next to this repository, then point GPRBuild at them:

```bash
gprbuild -P powerjoular.gpr -aP../joularcore -aP../cpuload -p
```

To build for another OS than the one you are on, set `PJ_OS` to `linux`, `macos`, `windows` or `freebsd`:

```bash
gprbuild -P powerjoular.gpr -aP../joularcore -aP../cpuload -XPJ_OS=windows -p
```

Linux, macOS, Windows and FreeBSD are each detected on their own, from the target GPRBuild identifies. A target name it does not know stops the build: set `PJ_OS` then.

The Microsoft Store edition is built with `-XJOULARCORE_WINDOWS_DRIVERS=False` (Joular Core 0.1.1 or newer), which leaves out the PawnIO and Hubblo code. The build workflow packs it as an MSIX from `installer/msix`.

The Windows installer is made from `installer/inno/powerjoular.iss` with [Inno Setup](https://jrsoftware.org/isinfo.php) 6.5.2 or newer, after the build, from the repository's root: `iscc /DAppVersion=2.0.0 installer\inno\powerjoular.iss` writes `bin\powerjoular-2.0.0-setup-windows-amd64.exe`.

On FreeBSD, use GNAT 15 or newer, which Alire also takes from `PATH`: `pkg install gprbuild gnat15` brings GPRBuild and GNAT 15, whose folder `/usr/local/gnat15/bin` has to be added to `PATH`. GNAT 12, which `pkg install gprbuild` uses, crashes while compiling Joular Core.

### A binary with no dependencies at all

By default the Ada runtime and libgcc are carried inside the binary, which is enough to copy it to another machine of the same architecture and run it there. To leave nothing at all outside it, including the C library:

```bash
gprbuild -P powerjoular.gpr -aP../joularcore -aP../cpuload -XPOWERJOULAR_LINKING=full -p
```

On Linux and FreeBSD, a fully static binary can't be counted on to load a library while it runs, which the Nvidia graphic card readings do (NVML). On Linux it works only with the version of the C library (glibc) the binary was built with, so on another system the Nvidia readings may be lost. The processor readings are not affected, and PowerJoular carries on without the GPU rather than failing.

On macOS, Apple ships no static C library, so this option does nothing: the binary is built the same way it is by default, which already carries the Ada runtime and libgcc inside it.

## :hourglass: Systemd service (Linux only)

A systemd service is provided in the `systemd` folder, and is installed by the Linux packages. It runs PowerJoular with `-o`, writing the latest power data to `/run/powerjoular/powerjoular-service.csv`. The folder is made by systemd when the service starts and removed when it stops, and anyone can read the file in it.

```bash
sudo systemctl start powerjoular.service
sudo systemctl enable powerjoular.service
```

## :sparkles: What changed in version 2

Version 2 does the measuring using the [Joular Core](https://github.com/joular/joularcore) and [CPU Load](https://github.com/joular/cpuload) libraries instead of its own code, which also include macOS, Windows and FreeBSD support.

- **New**: `-r` writes the power data to a shared memory ring buffer.
- **New**: `-i` shows the visual TUI with power data on the whole terminal along with bars and a chart.
- **Removed**: `-k`, which measured a process from its threads. It was experimental, and the process readings no longer need it.
- **Removed**: `-l`, which picked the linear power models of the single-board computers. The polynomial models are now the only ones used: they are much more accurate, and their overhead is minimal.
- **Removed**: `-c`, which wrote the timestamps with milliseconds. Timestamps are whole seconds.

Other main differences:

- The CSV files hold four digits after the dot instead of the fourteen. The columns and the header have been renamed, with Timestamp and CPU Usage.
- The CSV file of a monitored process or application is named `power-144.csv` for `power.csv`, instead of `power.csv-144.csv`.
- The energy a RAPL processor reports is divided by how long the cycle actually took, rather than assumed to be exactly one second. On a machine running late, the watts reported are now the watts drawn.
- A file that cannot be written to, or a ring buffer that cannot be opened, is reported once and the monitoring continues.

## :bookmark_tabs: Cite this work

To cite our work in a research paper, please cite our paper in the 18th International Conference on Intelligent Environments (IE2022).

- **PowerJoular and JoularJX: Multi-Platform Software Power Monitoring Tools**. Adel Noureddine. In the 18th International Conference on Intelligent Environments (IE2022). Biarritz, France, 2022.

```
@inproceedings{noureddine-ie-2022,
  title = {PowerJoular and JoularJX: Multi-Platform Software Power Monitoring Tools},
  author = {Noureddine, Adel},
  booktitle = {18th International Conference on Intelligent Environments (IE2022)},
  address = {Biarritz, France},
  year = {2022},
  month = {Jun},
  keywords = {Power Monitoring; Measurement; Power Consumption; Energy Analysis}
}
```

## :newspaper: License

PowerJoular is licensed under the GNU GPL 3 license only (GPL-3.0-only).

Copyright (c) 2020-2026, Adel Noureddine.
All rights reserved. This program and the accompanying materials are made available under the terms of the GNU General Public License v3.0 only (GPL-3.0-only) which accompanies this distribution, and is available at: https://www.gnu.org/licenses/gpl-3.0.en.html

Author : Prof. Adel Noureddine
