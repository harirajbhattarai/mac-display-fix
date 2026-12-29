# Mac display fix

Use this Swift script to try a resolution and refresh rate on an external Mac display. It lists the modes macOS offers for the current connection. It leaves the built-in screen alone.

## Run on another Mac

1. Connect the monitor. For a separate desktop, choose **Extended display** in **System Settings → Displays**.
2. Download [the ZIP](https://github.com/harirajbhattarai/mac-display-fix/archive/refs/heads/main.zip) while signed into GitHub with access to this repository. You can AirDrop the ZIP to the other Mac. Double-click it to extract the files.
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
