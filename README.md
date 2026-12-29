# Mac display fix

Use Terminal to select an external Mac display mode. If everything looks huge on a 5120 × 1440 ultrawide, check the **desktop** size. A 2560 × 720 desktop rendered at 5120 × 1440 uses 2× scaling.

## Direct BetterDisplay fix for TYPE-C

Use this on a 5120 × 1440 ultrawide named **TYPE-C**. Open [BetterDisplay](https://betterdisplay.pro/) from Applications. Keep the MacBook screen available in case you need to restore the display manually. Paste this into Terminal.

```sh
folder=$(mktemp -d) && curl -fsSL https://raw.githubusercontent.com/harirajbhattarai/mac-display-fix/main/display-mode.swift -o "$folder/display-mode.swift" && swift "$folder/display-mode.swift" --betterdisplay
```

**If the picture looks right, type `y` and press Return within 15 seconds.** Otherwise leave Terminal open. The script attempts to restore the previous mode. If that fails, use **System Settings → Displays → TYPE-C** on the MacBook to reselect the previous resolution.

The script requires exactly one extended external screen named TYPE-C. It uses that screen’s macOS display ID to request **5120 × 1440 with HiDPI off at 144 Hz**. If the full desktop is unavailable at that rate, it tries again without specifying a rate. Read the **Verified TYPE-C** line for the actual desktop size, rendered pixels and refresh rate. The script cannot create a missing mode or change the monitor’s native panel definition.

For a read-only check in the same Terminal window, run `swift "$folder/display-mode.swift" --check`. If Swift is missing, install Apple's Command Line Tools with `xcode-select --install` and retry.

### BetterDisplay commands without Swift

These [BetterDisplay CLI](https://betterdisplay.pro/guide/integration/cli-reference/) commands change the display immediately and skip the script’s confirmation and rollback. Use only if one display is named TYPE-C. Run the first command on its own.

```sh
/Applications/BetterDisplay.app/Contents/MacOS/BetterDisplay set -name=TYPE-C -resolution=5120x1440 -hiDPI=off -refreshRate=144
```

If 144 Hz is unavailable, let BetterDisplay select the refresh rate.

```sh
/Applications/BetterDisplay.app/Contents/MacOS/BetterDisplay set -name=TYPE-C -resolution=5120x1440 -hiDPI=off
```

## Choose a 5120 × 1440 mode without BetterDisplay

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
