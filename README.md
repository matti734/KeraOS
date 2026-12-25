<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/logo-dark.png">
    <img src="images/logo.png" alt="KeraOS" width="420">
  </picture>
</p>

<p align="center">A desktop OS with frosted glass, its own shell and apps, and support for Windows and Linux programs.</p>

<p align="center"><a href="https://github.com/matti734/KeraOS/releases"><b>Download KeraOS 1.1 "Phoenix"</b></a> · <a href="https://github.com/matti734/KeraOS/releases">Try KeraOS 2 "Horizon" Beta 1</a></p>

## Which one?

Each version is on the [Releases](https://github.com/matti734/KeraOS/releases) page once its ISO is up.

| | KeraOS 1.1 "Phoenix" | KeraOS 2 "Horizon" |
|---|---|---|
| **State** | Stable. Build 2749 is its last planned security update | Beta 1, for trying out |
| **Built on** | Debian 13 | Debian 14 testing, which isn't finished |
| **Updates** | Yes, signed, in Settings | Yes, signed, and you can undo them. New versions are offered, never forced |
| **Protection** | Virus checks and a firewall | Virus checks and a firewall |
| **Unlock with** | Password | Password, pattern, or your face with an infrared camera |
| **Extras** | | Real-time frosted or Liquid Glass, 3D wallpapers with the real sun and moon, Proton for games, app pages in the Store, KeraWrite, screenshots, clipboard history |
| **Code** | Closed source | Open source, GPL-3.0, in this repository |

![The KeraOS start menu](images/start-menu.png)

## What you get

- **Its own desktop:** start menu, control centre, lock screen, widgets, and live and dynamic wallpapers
- **Its own apps:** Files, Settings, Store, Notepad, Calculator, Task Manager and Device Manager
- **Protection:** ClamAV checks new downloads and Windows programs before they open, and a firewall blocks what comes in from outside
- **Windows programs:** many .exe files run through Wine. KeraOS 2 adds Proton for games
- **Linux apps:** install them from Flathub in the Store
- **Lots to change:** accent colours, clock styles, and four taskbar and dock styles

![The KeraOS desktop](images/desktop.png)

## Try it

1. Download the ISO from [Releases](https://github.com/matti734/KeraOS/releases).
2. Write it to a USB stick (4 GB or larger) with balenaEtcher, Rufus in DD mode, or KeraWrite if you already have KeraOS 2. This erases the stick.
3. Restart your PC and choose the stick from the boot menu.

You can use KeraOS from the stick without changing your computer. You need a 64-bit PC. Installing needs at least 2 GB of memory and 14 GB of space, or 16 GB for KeraOS 2.

Back up your files and read the release notes before you install it. "Erase disk" deletes everything on the drive, Windows included.

## Code and licence

**KeraOS 2** is free software under the [GPL-3.0](LICENSE). Its code is in this repository: [BUILDING.md](BUILDING.md) explains the folders and how to build it. The KeraOS name and K logo are not part of that licence, so a changed version needs its own name and logo.

**KeraOS 1.1** is free to use and closed source: see [LICENCE-1.1.txt](LICENCE-1.1.txt).

Both are built on Debian and other open source software, which keeps its own licences. [SOURCES-1.1.txt](SOURCES-1.1.txt) and [SOURCES-2.txt](SOURCES-2.txt) link to the source of every package.

Something wrong, or want the source of an open source part? [Open an issue](https://github.com/matti734/KeraOS/issues).

KeraOS is not made or endorsed by the Debian project.
