import Carbon.HIToolbox
import Cocoa

/// Global `Cmd+Shift+Space` quick-capture hotkey (TASK-106 context,
/// Doc 01 §6A.23-3). Carbon `RegisterEventHotKey` works inside the App
/// Sandbox without a separate helper.
final class GlobalHotkey {
  private var hotKeyRef: EventHotKeyRef?
  private var eventHandler: EventHandlerRef?
  private let handler: () -> Void

  /// Registers the global hotkey; returns `nil` when registration fails.
  init?(keyCode: UInt32 = UInt32(kVK_Space), modifiers: UInt32 = UInt32(cmdKey | shiftKey), handler: @escaping () -> Void) {
    self.handler = handler
    var eventType = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard),
      eventKind: UInt32(kEventHotKeyPressed)
    )
    let userData = Unmanaged.passUnretained(self).toOpaque()
    let installStatus = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, userData in
        guard let userData else { return noErr }
        let instance = Unmanaged<GlobalHotkey>.fromOpaque(userData).takeUnretainedValue()
        DispatchQueue.main.async { instance.handler() }
        return noErr
      },
      1,
      &eventType,
      userData,
      &eventHandler
    )
    guard installStatus == noErr else { return nil }
    let hotKeyId = EventHotKeyID(signature: OSType(0x4C4F5331), id: 1)
    let registerStatus = RegisterEventHotKey(
      keyCode,
      modifiers,
      hotKeyId,
      GetApplicationEventTarget(),
      0,
      &hotKeyRef
    )
    guard registerStatus == noErr else {
      if let eventHandler { RemoveEventHandler(eventHandler) }
      return nil
    }
  }

  deinit {
    if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
    if let eventHandler { RemoveEventHandler(eventHandler) }
  }
}
