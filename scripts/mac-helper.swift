// scripts/mac-helper.swift: two small fixes macOS and Amethyst leave open.
//
//  1. Re-tile the moment a window closes. Amethyst waits for an Accessibility notice
//     ("element destroyed") that macOS 26 does not send, so a closed window keeps its
//     place (github.com/ianyh/Amethyst/issues/1857). The window server does announce
//     it: on that event, press Amethyst's own "re-tile now" shortcut. No polling.
//  2. Suppr (forward delete) in Finder moves the selected files to the Trash, by sending
//     Cmd-Backspace. Not while a name or a search is being edited: there it deletes text.
//     A menu shortcut on "Move to Trash" cannot tell the two apart and trashes the file.
//     The key tap is on only while Finder is in front: no other app's keys pass through.
//
// Built and started at login by scripts/setup-mac-helper.sh. Needs Accessibility.
// The SLS* functions are private to macOS (yabai and JankyBorders use them too): an
// update may break part 1; Ctrl-Option-Z then still re-tiles by hand.
import AppKit

typealias Proc = @convention(c) (UInt32, UnsafeMutableRawPointer?, Int, UnsafeMutableRawPointer?) -> Void
@_silgen_name("SLSMainConnectionID") func SLSMainConnectionID() -> Int32
@_silgen_name("SLSRegisterNotifyProc") func SLSRegisterNotifyProc(_ p: Proc, _ event: UInt32, _ context: UnsafeMutableRawPointer?) -> Int32
@_silgen_name("SLSGetEventPort") func SLSGetEventPort(_ cid: Int32, _ port: UnsafeMutablePointer<mach_port_t>) -> Int32
@_silgen_name("SLEventCreateNextEvent") func SLEventCreateNextEvent(_ cid: Int32) -> Unmanaged<CGEvent>?
@_silgen_name("SLSRequestNotificationsForWindows") func SLSRequestNotificationsForWindows(_ cid: Int32, _ ids: UnsafePointer<UInt32>, _ count: Int32) -> Int32

setvbuf(stdout, nil, _IOLBF, 0)
let verbose = CommandLine.arguments.contains("-v")
func log(_ s: @autoclosure () -> String) { if verbose { print(Int(Date().timeIntervalSince1970 * 1000) % 1_000_000, s()) } }

// Started at login, before or without the permission: ask once, then wait for it.
if !AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary) {
    while !AXIsProcessTrusted() { sleep(2) }
}

func press(_ key: CGKeyCode, _ flags: CGEventFlags) {
    for down in [true, false] {
        let e = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)
        e?.flags = flags
        e?.post(tap: .cghidEventTap)
    }
}

// ── 1. Re-tile when a window goes away ──────────────────────────────────────────
let cid = SLSMainConnectionID()
var tiles = Set<UInt32>()   // ordinary windows seen on screen

func watchVisibleWindows() {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in list {
        guard w["kCGWindowLayer"] as? Int == 0, let b = w["kCGWindowBounds"] as? [String: Any],
              let width = b["Width"] as? Double, let height = b["Height"] as? Double, width > 100, height > 100,
              let id = (w["kCGWindowNumber"] as? NSNumber)?.uint32Value else { continue }
        tiles.insert(id)
    }
    let ids = Array(tiles)
    _ = SLSRequestNotificationsForWindows(cid, ids, Int32(ids.count))
}

// Amethyst's "re-tile now" shortcut, read from its settings: it follows amethyst.yml.
func retile() {
    guard let s = UserDefaults(suiteName: "com.amethyst.Amethyst")?.string(forKey: "KeyboardShortcuts_reevaluate-windows"),
          let j = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Int],
          let key = j["carbonKeyCode"], let mods = j["carbonModifiers"],
          NSWorkspace.shared.runningApplications.contains(where: { $0.bundleIdentifier == "com.amethyst.Amethyst" }) else { return }
    var flags: CGEventFlags = []
    if mods & 256 != 0 { flags.insert(.maskCommand) }
    if mods & 512 != 0 { flags.insert(.maskShift) }
    if mods & 2048 != 0 { flags.insert(.maskAlternate) }
    if mods & 4096 != 0 { flags.insert(.maskControl) }
    log("re-tile")
    press(CGKeyCode(key), flags)
}

// The first window re-tiles at once; others closing with it share one more, 60 ms later.
var busy = false, again = false
func windowGone() {
    if busy { again = true; return }
    busy = true
    retile()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
        busy = false
        if again { again = false; windowGone() }
    }
}

let onServerEvent: Proc = { event, data, _, _ in
    if event == 1325 {   // a window was created: watch it once it is on screen
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { watchVisibleWindows() }
        return
    }
    guard let data else { return }   // 816 hidden, 804 closed: id first; 1326 destroyed: after the desktop's id
    let id = data.loadUnaligned(fromByteOffset: event == 1326 ? 8 : 0, as: UInt32.self)
    guard tiles.remove(id) != nil else { return }
    log("window \(id) gone (event \(event))")
    windowGone()
}

var port: mach_port_t = 0
if SLSGetEventPort(cid, &port) == 0,
   let mach = CFMachPortCreateWithPort(nil, port, { _, _, _, _ in while let e = SLEventCreateNextEvent(cid) { e.release() } }, nil, nil) {
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, mach, 0), .commonModes)
}
for event: UInt32 in [1325, 1326, 804, 816] { _ = SLSRegisterNotifyProc(onServerEvent, event, nil) }

// ── 2. Suppr in Finder ──────────────────────────────────────────────────────────
let suppr: Int64 = 117, backspace: CGKeyCode = 51
var tap: CFMachPort?

// True only when the focus is known and is not a text field.
func focusIsOnFiles() -> Bool {
    guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return false }
    let app = AXUIElementCreateApplication(finder.processIdentifier)
    AXUIElementSetMessagingTimeout(app, 0.3)
    var focused: CFTypeRef?, role: CFTypeRef?
    guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &focused) == .success, let focused,
          AXUIElementCopyAttributeValue(focused as! AXUIElement, kAXRoleAttribute as CFString, &role) == .success,
          let name = role as? String else { return false }
    log("focus: \(name)")
    return !["AXTextField", "AXTextArea", "AXComboBox", "AXWindow", "AXSheet"].contains(name)
}

let onKey: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout {
        if let tap { CGEvent.tapEnable(tap: tap, enable: finderInFront()) }
        return Unmanaged.passUnretained(event)
    }
    guard type == .keyDown, event.getIntegerValueField(.keyboardEventKeycode) == suppr,
          event.flags.intersection([.maskCommand, .maskShift, .maskAlternate, .maskControl]).isEmpty,
          focusIsOnFiles() else { return Unmanaged.passUnretained(event) }
    // Holding the key must not trash one file after another.
    if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { press(backspace, .maskCommand) }
    return nil
}

func finderInFront() -> Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder" }

tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                        eventsOfInterest: CGEventMask(1 << CGEventType.keyDown.rawValue), callback: onKey, userInfo: nil)
if let tap {
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
    CGEvent.tapEnable(tap: tap, enable: finderInFront())
}

let center = NSWorkspace.shared.notificationCenter
_ = center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
    let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
    if let tap { CGEvent.tapEnable(tap: tap, enable: app?.bundleIdentifier == "com.apple.finder") }
    watchVisibleWindows()
}
_ = center.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { _ in watchVisibleWindows() }

watchVisibleWindows()
log("ready, key tap \(tap != nil)")
RunLoop.main.run()
