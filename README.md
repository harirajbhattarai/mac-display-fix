# Mac display fix

Use this Swift script to try a resolution and refresh rate on an external Mac display. It lists the modes macOS offers for the current connection. It leaves the built-in screen alone.

## Text and windows look too big on a 5120 × 1440 ultrawide

The first number pair in the mode list tells you how much desktop space you get. A **2560 × 720 desktop** rendered at 5120 × 1440 uses 2× scaling. For the full desktop, both pairs should read **5120 × 1440**.

Connect the monitor. In Terminal, download the latest script into a fresh temporary folder and check the display without changing settings.

```sh
folder=$(mktemp -d) && curl -fsSL https://raw.githubusercontent.com/harirajbhattarai/mac-display-fix/main/display-mode.swift -o "$folder/display-mode.swift" && swift "$folder/display-mode.swift" --check
```

In the same Terminal window, run the filtered menu.

```sh
swift "$folder/display-mode.swift" --ultrawide
```

1. Choose your external monitor by number. The menu only shows **5120 × 1440 at 100% scaling**. Choose the number beside **144 Hz** if available, or another supported refresh rate.
2. If it looks right, type **y** and press **Return** within **15 seconds**. If the picture goes blank, leave Terminal running and wait for the script to try to restore the previous mode.
3. If the full desktop is missing, the script exits without changing settings. Try a direct connection and repeat the check. If the check suggests an intermediate desktop size, run the same command without `--ultrawide` to see the full menu.

If Terminal reports that restoration failed, use **System Settings → Displays** to reselect the previous resolution. If you see a prompt for Command Line Tools, install them and repeat the download command.

## Download the ZIP and use the full menu

1. Connect the monitor. For a separate desktop, choose **Extended display** in **System Settings → Displays**.
2. Download [the ZIP](https://github.com/harirajbhattarai/mac-display-fix/archive/refs/heads/main.zip) from this public repository. No sign-in is needed. You can AirDrop the ZIP to the other Mac. Double-click it to extract the files.
3. Open **Terminal**, type `swift` followed by a space, then drag `display-mode.swift` from Finder into Terminal. Press **Return**.

If you extracted the GitHub ZIP in Downloads, you can also paste this command.

```sh
swift "$HOME/Downloads/mac-display-fix-main/display-mode.swift"
```

If macOS asks for Command Line Tools, install them and run the command again. To start the installer manually, use `xcode-select --install`.

## Choose a mode

Enter the number beside the external monitor, then the number beside the desired mode. Numbers can change between Macs. Press **Return** on an empty selection to quit.

For a **5120 × 1440 ultrawide** that supports **144 Hz**, look for this row for 100% scaling.

```text
5120 × 1440 desktop, 5120 × 1440 rendered pixels, 144.00 Hz
```

A **2560 × 720 desktop** with the same rendered pixels makes text and windows larger. For a different monitor, choose its own native resolution and a supported refresh rate.

**If the picture looks right**, type `y` and press **Return** within 15 seconds. Look for **Saved and verified**.

**If the picture goes blank or looks wrong**, leave Terminal running and wait. After 15 seconds without confirmation, the script attempts to restore the previous mode.

## Check available modes without changing anything

```sh
swift "$HOME/Downloads/mac-display-fix-main/display-mode.swift" --list
```

If the desired mode is missing, check the monitor's input settings and try a direct connection without a hub. Look for the same resolution at a lower refresh rate. The script cannot add a mode that macOS does not offer.
