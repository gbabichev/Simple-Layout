//
//  SpaceKeyShortcut.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import AppKit
import SwiftUI

struct SpaceKeyShortcut: NSViewRepresentable {
    let isEnabled: Bool
    let action: () -> Void

    func makeNSView(context: Context) -> SpaceKeyShortcutView {
        let view = SpaceKeyShortcutView()
        view.isEnabled = isEnabled
        view.action = action
        return view
    }

    func updateNSView(_ nsView: SpaceKeyShortcutView, context: Context) {
        nsView.isEnabled = isEnabled
        nsView.action = action
    }
}

final class SpaceKeyShortcutView: NSView {
    var isEnabled = false
    var action: () -> Void = {}

    private var monitor: Any?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        if window == nil {
            removeMonitor()
        } else {
            installMonitor()
        }
    }

    deinit {
        removeMonitor()
    }

    private func installMonitor() {
        guard monitor == nil else { return }

        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event) ?? event
        }
    }

    private func removeMonitor() {
        guard let monitor else { return }

        NSEvent.removeMonitor(monitor)
        self.monitor = nil
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        guard isEnabled else { return event }
        guard event.window === window else { return event }
        guard event.keyCode == 49 else { return event }

        let shortcutModifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]
        guard event.modifierFlags.intersection(shortcutModifiers).isEmpty else { return event }
        guard !isEditingText else { return event }

        action()
        return nil
    }

    private var isEditingText: Bool {
        guard let responder = window?.firstResponder else { return false }

        return responder is NSTextView || responder is NSTextField
    }
}
