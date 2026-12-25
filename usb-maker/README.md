# KeraOS USB Maker

Finds KeraOS on GitHub, downloads it and writes it to a USB stick. For Windows 10 and 11, and Linux (64-bit).

1. Plug in a USB stick of 4 GB or more. **Everything on it will be erased.**
2. Open the app, pick a version and pick the stick.
3. Press **Make the stick** and wait for “Your stick is ready”.

**Windows:** open `KeraOS-USB-Maker.exe`. The app isn’t signed yet, so Windows may show a blue warning: choose *More info*, then *Run anyway*. Only do this with a copy from this page.

**Linux:** in a terminal:

    tar xf KeraOS-USB-Maker-linux.tar.gz
    ./KeraOS-USB-Maker

It asks for your password only when it starts writing.

## What it does

- Shows stable versions first and pre-releases (alpha, beta) separately. New versions appear by themselves.
- Lists USB drives and memory cards only, never the disk your system runs from.
- Carries on with a download that stopped halfway.
- Checks the download, writes it, then reads the whole stick back. It says “ready” only if every byte matches.
- Can also write an ISO you already have.

For a version to appear, its release needs a file named like `KeraOS-1.1-Phoenix-build2512.iso`. It counts as stable when *Set as a pre-release* is off and the tag or title doesn’t say alpha, beta or rc.

## Build it

    cargo build --release
    cargo test

For Windows from Linux: `cargo build --release --target x86_64-pc-windows-gnu` (needs mingw-w64).

## Licence

The code is GPL-3.0 (see `LICENSE`). The font is Google Sans Flex, under the SIL Open Font License (see `assets/LICENSE-google-sans-flex`). The KeraOS name and logo belong to matti734 and aren’t covered by the GPL: if you publish a changed version, use your own name and logo.
