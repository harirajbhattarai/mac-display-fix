import AppKit
import CoreGraphics
import Darwin

func stop(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func describe(_ mode: CGDisplayMode) -> String {
    let refresh = mode.refreshRate > 0 ? String(format: "%.2f Hz", mode.refreshRate) : "refresh rate not reported"
    return "\(mode.width) × \(mode.height) desktop, \(mode.pixelWidth) × \(mode.pixelHeight) rendered pixels, \(refresh)"
}

func isFullDesktop(_ mode: CGDisplayMode) -> Bool {
    mode.width == 5120 && mode.height == 1440 &&
        mode.pixelWidth == 5120 && mode.pixelHeight == 1440
}

func reportScaling(_ mode: CGDisplayMode) {
    if isFullDesktop(mode) {
        print("  Full 5120 × 1440 desktop is already active (100% scaling).")
    } else if mode.width == 2560 && mode.height == 720 &&
                mode.pixelWidth == 5120 && mode.pixelHeight == 1440 {
        print("  2× scaling makes text and windows larger. The desktop is only 2560 × 720.")
    }
}

func reportMissing(_ modes: [CGDisplayMode]) {
    print("  macOS does not offer a 5120 × 1440 desktop at 100% scaling on this connection.")
    if modes.contains(where: { $0.pixelWidth == 5120 && $0.pixelHeight == 1440 }) {
        print("  A scaled 5120 × 1440 image is available, but it gives less desktop space.")
    }
    print("  Try a direct cable without a hub and run --check again.")
    if let alternative = modes.first(where: {
        $0.width > 2560 && $0.width < 5120 && $0.width * 9 == $0.height * 32
    }) {
        print("  For more space than 2560 × 720, the regular menu also offers:")
        print("  \(describe(alternative))")
    }
}

func signature(_ mode: CGDisplayMode) -> [Int] {
    [mode.pixelWidth, mode.pixelHeight, mode.width, mode.height, Int((mode.refreshRate * 100).rounded())]
}

func modes(for id: CGDirectDisplayID) -> [CGDisplayMode] {
    let options = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
    let available = CGDisplayCopyAllDisplayModes(id, options) as? [CGDisplayMode] ?? []
    var seen = Set<[Int]>()
    return available.filter { $0.isUsableForDesktopGUI() && seen.insert(signature($0)).inserted }
        .sorted { signature($1).lexicographicallyPrecedes(signature($0)) }
}

func choose(_ prompt: String, count: Int) -> Int {
    print("\(prompt) [1–\(count), Enter to quit]: ", terminator: "")
    guard let input = readLine(), !input.isEmpty else { exit(0) }
    guard let number = Int(input), (1...count).contains(number) else { stop("Invalid selection.") }
    return number - 1
}

func apply(_ mode: CGDisplayMode, to id: CGDirectDisplayID, scope: CGConfigureOption) -> CGError {
    var configuration: CGDisplayConfigRef?
    let begin = CGBeginDisplayConfiguration(&configuration)
    guard begin == .success, let configuration else { return begin == .success ? .failure : begin }
    let set = CGConfigureDisplayWithDisplayMode(configuration, id, mode, nil)
    guard set == .success else {
        CGCancelDisplayConfiguration(configuration)
        return set
    }
    return CGCompleteDisplayConfiguration(configuration, scope)
}

func askToKeep(_ mode: CGDisplayMode, on name: String) -> Bool {
    let question = "\nKeep \(describe(mode)) on \(name)? Type y and press Return within 15 seconds: "
    FileHandle.standardOutput.write(Data(question.utf8))
    var input = pollfd(fd: STDIN_FILENO, events: Int16(POLLIN), revents: 0)
    return poll(&input, 1, 15_000) > 0 && readLine()?.lowercased() == "y"
}

func runBetterDisplay(on id: CGDirectDisplayID, previous: CGDisplayMode) {
    print("TYPE-C before: \(describe(previous))")
    if isFullDesktop(previous) && abs(previous.refreshRate - 144) < 0.1 {
        print("Already at 5120 × 1440 and 144 Hz. No changes needed.")
        return
    }
    let paths = ["/Applications", NSHomeDirectory() + "/Applications"]
        .map { $0 + "/BetterDisplay.app/Contents/MacOS/BetterDisplay" }
    guard let binary = paths.first(where: { FileManager.default.isExecutableFile(atPath: $0) })
        else { stop("Open BetterDisplay from Applications and try again. No changes made.") }

    func current() -> CGDisplayMode {
        guard CGDisplayIsOnline(id) != 0, CGDisplayIsBuiltin(id) == 0,
              let mode = CGDisplayCopyDisplayMode(id) else {
            stop("TYPE-C disconnected or changed ID. Check System Settings → Displays before retrying.")
        }
        return mode
    }
    func restore() -> Never {
        let original = modes(for: id).first { signature($0) == signature(previous) } ?? previous
        let result = apply(original, to: id, scope: .permanently)
        Thread.sleep(forTimeInterval: 0.5)
        guard result == .success, signature(current()) == signature(previous) else {
            stop("Restore failed. Use System Settings → Displays → TYPE-C to reselect \(describe(previous)).")
        }
        stop("Restored the previous TYPE-C mode.")
    }

    // BetterDisplay can expose a LoDPI mode missing from the normal CoreGraphics list.
    for force144 in [true, false] {
        let before = current()
        if !force144 && isFullDesktop(before) { break }
        print(force144 ? "Requesting 5120 × 1440 at 144 Hz…" : "Retrying without a refresh rate preference…")
        let command = Process()
        command.executableURL = URL(fileURLWithPath: binary)
        command.arguments = ["set", "-displayID=\(id)", "-resolution=5120x1440", "-hiDPI=off"]
            + (force144 ? ["-refreshRate=144"] : [])
        do { try command.run() } catch { stop("Could not launch BetterDisplay: \(error)") }
        command.waitUntilExit()
        // Check the actual desktop even if the CLI reports success.
        for _ in 0..<12 {
            Thread.sleep(forTimeInterval: 0.25)
            if isFullDesktop(current()) { break }
        }
        if isFullDesktop(current()) { break }
    }

    let actual = current()
    print("TYPE-C after: \(describe(actual))")
    guard isFullDesktop(actual) else {
        if signature(actual) != signature(previous) { restore() }
        stop("Full desktop unavailable. TYPE-C remains on its previous mode.")
    }
    if signature(actual) != signature(previous) && !askToKeep(actual, on: "TYPE-C") { restore() }
    let verified = current()
    guard isFullDesktop(verified) else { stop("The desktop changed again. Run --check to inspect it.") }
    print("Verified TYPE-C: \(describe(verified))")
}

let displays = NSScreen.screens.compactMap { screen -> (name: String, id: CGDirectDisplayID)? in
    guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
          CGDisplayIsBuiltin(number.uint32Value) == 0 else { return nil }
    return (screen.localizedName, number.uint32Value)
}
guard !displays.isEmpty else { stop("No external display found. Connect the monitor and try again.") }

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["--list"] || arguments == ["--check"] {
    for display in displays {
        print("\(display.name) (ID \(display.id))")
        if let current = CGDisplayCopyDisplayMode(display.id) {
            print("  Current: \(describe(current))")
            if arguments == ["--check"] { reportScaling(current) }
        }
        let all = modes(for: display.id)
        if arguments == ["--check"] {
            let full = all.filter(isFullDesktop)
            if full.isEmpty { reportMissing(all) }
            for mode in full { print("  Available: \(describe(mode))") }
        } else {
            for mode in all { print("  \(describe(mode))") }
        }
    }
    exit(0)
}
let ultrawide = arguments == ["--ultrawide"]
let direct = arguments == ["--betterdisplay"]
guard arguments.isEmpty || ultrawide || direct else {
    stop("Usage: swift display-mode.swift [--betterdisplay | --check | --ultrawide | --list]")
}
guard isatty(STDIN_FILENO) != 0 else { stop("Run this script in an interactive Terminal, or use --list.") }

if direct {
    let matches = displays.filter { $0.name == "TYPE-C" }
    guard matches.count == 1, let display = matches.first else {
        stop("Expected exactly one external screen named TYPE-C. No changes made. Run --check to see display names.")
    }
    guard CGDisplayIsInMirrorSet(display.id) == 0 else {
        stop("TYPE-C is mirrored. Choose Extended display first. No changes made.")
    }
    guard let previous = CGDisplayCopyDisplayMode(display.id) else { stop("Cannot read TYPE-C mode.") }
    runBetterDisplay(on: display.id, previous: previous)
    exit(0)
}

for (index, display) in displays.enumerated() { print("\(index + 1). \(display.name) (ID \(display.id))") }
let display = displays[choose("Choose the external display", count: displays.count)]
guard let previous = CGDisplayCopyDisplayMode(display.id) else { stop("Couldn't read the current mode.") }
let all = modes(for: display.id)
print("\nCurrent: \(describe(previous))")
reportScaling(previous)
let available = ultrawide ? all.filter(isFullDesktop) : all
if ultrawide {
    guard !available.isEmpty else {
        reportMissing(all)
        stop("No settings changed.")
    }
    print("Only 5120 × 1440 desktops at 100% scaling are shown. Choose a refresh rate.")
}
guard !available.isEmpty else { stop("macOS returned no usable modes for this display.") }
for (index, mode) in available.enumerated() {
    print("\(index + 1). \(describe(mode))")
}
let target = available[choose("Choose a mode", count: available.count)]
if signature(previous) == signature(target) {
    print("That mode is already active.")
    exit(0)
}

let trial = apply(target, to: display.id, scope: .forSession)
guard trial == .success else { stop("macOS rejected the mode (\(trial.rawValue)).") }

let confirmed = askToKeep(target, on: display.name)
if !confirmed {
    let restored = apply(previous, to: display.id, scope: .forSession)
    guard restored == .success else { stop("Could not restore the previous mode (\(restored.rawValue)). Use System Settings → Displays to select the previous resolution on \(display.name).") }
    print("\nRestored the previous mode.")
    exit(0)
}

let saved = apply(target, to: display.id, scope: .permanently)
guard saved == .success,
      let current = CGDisplayCopyDisplayMode(display.id),
      signature(current) == signature(target) else {
    let restored = apply(previous, to: display.id, scope: .permanently)
    stop("Couldn't verify the saved mode. Restore status: \(restored.rawValue) (0 means success).")
}
print("Saved and verified: \(describe(current)).")
