import Foundation
import Carbon
import AppKit
import LucidShotCore

extension HotKeyFormatter {
    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var m: UInt32 = 0
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        if flags.contains(.option)  { m |= UInt32(optionKey) }
        if flags.contains(.control) { m |= UInt32(controlKey) }
        if flags.contains(.shift)   { m |= UInt32(shiftKey) }
        return m
    }
}

@MainActor
final class HotKeyManager {
    static let shared = HotKeyManager()

    private var eventHandlerRef: EventHandlerRef?
    private var captureHotKeyRef: EventHotKeyRef?
    private var recordScreenHotKeyRef: EventHotKeyRef?
    private var ghostExitHotKeyRef: EventHotKeyRef?
    private var handler: ((HotKeyAction) -> Void)?

    private let signature: OSType = 0x4C435354 // 'LCST'

    private init() {}

    func installHandlerIfNeeded(onTrigger: @escaping (HotKeyAction) -> Void) {
        self.handler = onTrigger
        guard eventHandlerRef == nil else { return }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, event, userData in
            guard let event = event, let userData = userData else { return noErr }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr, let action = HotKeyAction(rawValue: hotKeyID.id) else {
                return noErr
            }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async {
                manager.handler?(action)
            }
            return noErr
        }

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            selfPtr,
            &eventHandlerRef
        )
    }

    @discardableResult
    func registerCaptureHotKey(keyCode: UInt32, modifiers: UInt32) -> Bool {
        if let existing = captureHotKeyRef {
            UnregisterEventHotKey(existing)
            captureHotKeyRef = nil
        }
        var ref: EventHotKeyRef?
        let hkID = EventHotKeyID(signature: signature, id: HotKeyAction.captureStandard.rawValue)
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hkID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if status == noErr {
            captureHotKeyRef = ref
            return true
        }
        return false
    }

    @discardableResult
    func registerScreenRecordHotKey() -> Bool {
        if let existing = recordScreenHotKeyRef {
            UnregisterEventHotKey(existing)
            recordScreenHotKeyRef = nil
        }
        var ref: EventHotKeyRef?
        let hkID = EventHotKeyID(signature: signature, id: HotKeyAction.recordScreen.rawValue)
        let status = RegisterEventHotKey(
            CaptureShortcutCatalog.defaultScreenRecordKeyCode,
            CaptureShortcutCatalog.defaultScreenRecordModifiers,
            hkID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if status == noErr {
            recordScreenHotKeyRef = ref
            return true
        }
        return false
    }

    @discardableResult
    func registerFromSettings(onTrigger: @escaping (HotKeyAction) -> Void) -> [String] {
        installHandlerIfNeeded(onTrigger: onTrigger)
        let s = AppSettings.shared
        var conflicts: [String] = []
        if !registerCaptureHotKey(keyCode: s.captureHotKeyCode, modifiers: s.captureHotKeyModifiers) {
            conflicts.append(s.captureHotKeyDisplay)
        }
        if !registerScreenRecordHotKey() {
            conflicts.append("⌥⇧R")
        }
        return conflicts
    }

    /// 仅当存在「鼠标穿透」贴图时动态注册 ⌥⇧X，平时绝不占用任何额外全局键位
    func setGhostExitHotKeyEnabled(_ enabled: Bool) {
        if enabled {
            guard ghostExitHotKeyRef == nil else { return }
            var ref: EventHotKeyRef?
            let hkID = EventHotKeyID(signature: signature, id: HotKeyAction.exitPinClickThrough.rawValue)
            let status = RegisterEventHotKey(
                UInt32(kVK_ANSI_X),
                UInt32(optionKey | shiftKey),
                hkID,
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if status == noErr {
                ghostExitHotKeyRef = ref
            }
        } else {
            if let existing = ghostExitHotKeyRef {
                UnregisterEventHotKey(existing)
                ghostExitHotKeyRef = nil
            }
        }
    }

    func unregisterAll() {
        if let ref = captureHotKeyRef {
            UnregisterEventHotKey(ref)
            captureHotKeyRef = nil
        }
        if let ref = recordScreenHotKeyRef {
            UnregisterEventHotKey(ref)
            recordScreenHotKeyRef = nil
        }
        if let ref = ghostExitHotKeyRef {
            UnregisterEventHotKey(ref)
            ghostExitHotKeyRef = nil
        }
        if let handlerRef = eventHandlerRef {
            RemoveEventHandler(handlerRef)
            eventHandlerRef = nil
        }
    }
}
