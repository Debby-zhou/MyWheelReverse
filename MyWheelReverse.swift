import AppKit
import ApplicationServices
import CoreGraphics

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var status: NSTextField!
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 245),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "MyWheelReverse"

        let description = NSTextField(wrappingLabelWithString:
            """
            只反轉一般滾輪的垂直方向。
            不處理鍵盤，不記錄輸入，不連網。

            第一次使用：按「要求權限」，在系統設定中允許
            MyWheelReverse 的輔助使用權限，再按「啟用」。
            """
        )

        status = NSTextField(labelWithString: "狀態：未啟用")

        let permission = NSButton(
            title: "要求權限",
            target: self,
            action: #selector(requestPermission)
        )
        let start = NSButton(
            title: "啟用",
            target: self,
            action: #selector(startReversing)
        )
        let stop = NSButton(
            title: "停用",
            target: self,
            action: #selector(stopReversing)
        )
        let quit = NSButton(
            title: "結束 App",
            target: self,
            action: #selector(quitApp)
        )

        let buttons = NSStackView(
            views: [permission, start, stop, quit]
        )
        buttons.orientation = .horizontal
        buttons.spacing = 10

        let layout = NSStackView(
            views: [description, status, buttons]
        )
        layout.orientation = .vertical
        layout.alignment = .leading
        layout.spacing = 18
        layout.translatesAutoresizingMaskIntoConstraints = false

        let content = window.contentView!
        content.addSubview(layout)

        NSLayoutConstraint.activate([
            layout.leadingAnchor.constraint(
                equalTo: content.leadingAnchor, constant: 22
            ),
            layout.trailingAnchor.constraint(
                equalTo: content.trailingAnchor, constant: -22
            ),
            layout.topAnchor.constraint(
                equalTo: content.topAnchor, constant: 22
            )
        ])

        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        //已有權限時，自動啟用反轉
        startReversing()
    }

    @objc private func requestPermission() {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue()
                as String: true
        ] as CFDictionary

        let trusted = AXIsProcessTrustedWithOptions(options)
        status.stringValue = trusted
            ? "狀態：已有權限，請按啟用"
            : "狀態：請在系統設定允許此 App，必要時重新開啟"
    }

    @objc private func startReversing() {
        guard tap == nil else { return }

        guard AXIsProcessTrusted() else {
            status.stringValue = "狀態：尚未取得輔助使用權限"
            return
        }

        let mask = CGEventMask(1)
            << CGEventType.scrollWheel.rawValue

        let context = Unmanaged.passUnretained(self).toOpaque()

        guard let newTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, context in
                guard let context = context else {
                    return Unmanaged.passUnretained(event)
                }

                let owner = Unmanaged<AppDelegate>
                    .fromOpaque(context)
                    .takeUnretainedValue()

                if type == .tapDisabledByTimeout ||
                   type == .tapDisabledByUserInput {
                    if let tap = owner.tap {
                        CGEvent.tapEnable(tap: tap, enable: true)
                    }
                    return Unmanaged.passUnretained(event)
                }

                guard type == .scrollWheel,
                      event.getIntegerValueField(
                        .scrollWheelEventIsContinuous
                      ) == 0 else {
                    return Unmanaged.passUnretained(event)
                }

                let delta = event.getIntegerValueField(
                    .scrollWheelEventDeltaAxis1
                )
                let fixed = event.getDoubleValueField(
                    .scrollWheelEventFixedPtDeltaAxis1
                )
                let point = event.getIntegerValueField(
                    .scrollWheelEventPointDeltaAxis1
                )

                event.setIntegerValueField(
                    .scrollWheelEventDeltaAxis1,
                    value: -delta
                )
                event.setDoubleValueField(
                    .scrollWheelEventFixedPtDeltaAxis1,
                    value: -fixed
                )
                event.setIntegerValueField(
                    .scrollWheelEventPointDeltaAxis1,
                    value: -point
                )

                return Unmanaged.passUnretained(event)
            },
            userInfo: context
        ) else {
            status.stringValue = "狀態：無法啟用，請檢查權限並重開 App"
            return
        }

        guard let newSource = CFMachPortCreateRunLoopSource(
            kCFAllocatorDefault, newTap, 0
        ) else {
            CFMachPortInvalidate(newTap)
            status.stringValue = "狀態：無法建立事件來源"
            return
        }

        tap = newTap
        source = newSource

        CFRunLoopAddSource(
            CFRunLoopGetMain(), newSource, .commonModes
        )
        CGEvent.tapEnable(tap: newTap, enable: true)

        status.stringValue = "狀態：已啟用垂直滾輪反轉"
    }

    @objc private func stopReversing() {
        if let tap = tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }

        if let source = source {
            CFRunLoopRemoveSource(
                CFRunLoopGetMain(), source, .commonModes
            )
        }

        tap = nil
        source = nil
        status.stringValue = "狀態：已停用"
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        true
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopReversing()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
