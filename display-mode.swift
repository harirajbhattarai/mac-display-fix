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

let displays = NSScreen.screens.compactMap { screen -> (name: String, id: CGDirectDisplayID)? in
    guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
          CGDisplayIsBuiltin(number.uint32Value) == 0 else { return nil }
    return (screen.localizedName, number.uint32Value)
}
guard !displays.isEmpty else { stop("No external display found. Connect the monitor and try again.") }

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["--list"] {
    for display in displays {
        print("\(display.name) (ID \(display.id))")
        if let current = CGDisplayCopyDisplayMode(display.id) { print("  Current: \(describe(current))") }
        for mode in modes(for: display.id) { print("  \(describe(mode))") }
    }
    exit(0)
}
guard arguments.isEmpty else { stop("Run with no arguments to choose a mode, or use --list to inspect modes.") }
guard isatty(STDIN_FILENO) != 0 else { stop("Run this script in an interactive Terminal, or use --list.") }

for (index, display) in displays.enumerated() { print("\(index + 1). \(display.name) (ID \(display.id))") }
let display = displays[choose("Choose the external display", count: displays.count)]
guard let previous = CGDisplayCopyDisplayMode(display.id) else { stop("Couldn't read the current mode.") }
let available = modes(for: display.id)
guard !available.isEmpty else { stop("macOS returned no usable modes for this display.") }

print("\nCurrent: \(describe(previous))")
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

let question = "\nKeep \(describe(target)) on \(display.name)? Type y within 15 seconds: "
FileHandle.standardOutput.write(Data(question.utf8))
var input = pollfd(fd: STDIN_FILENO, events: Int16(POLLIN), revents: 0)
let confirmed = poll(&input, 1, 15_000) > 0 && readLine()?.lowercased() == "y"
if !confirmed {
    let restored = apply(previous, to: display.id, scope: .forSession)
    guard restored == .success else { stop("Could not restore the previous mode (\(restored.rawValue)).") }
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
