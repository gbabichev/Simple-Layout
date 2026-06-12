//
//  WindowDocumentStateView.swift
//  Simple Layout
//
//  Created by George Babichev on 6/12/26.
//

import AppKit
import SwiftUI

struct WindowDocumentStateView: NSViewRepresentable {
    let isDocumentEdited: Bool
    let requestClose: (NSWindow, @escaping @MainActor () -> Void) -> Void

    func makeNSView(context: Context) -> WindowDocumentStateNSView {
        let view = WindowDocumentStateNSView()
        view.requestClose = requestClose
        return view
    }

    func updateNSView(_ nsView: WindowDocumentStateNSView, context: Context) {
        nsView.isDocumentEdited = isDocumentEdited
        nsView.requestClose = requestClose
        nsView.attachIfNeeded()
        nsView.applyDocumentEditedState()
    }
}

final class WindowDocumentStateNSView: NSView {
    var isDocumentEdited = false
    var requestClose: ((NSWindow, @escaping @MainActor () -> Void) -> Void)?

    private let delegateProxy = WindowCloseDelegateProxy()
    private weak var observedWindow: NSWindow?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        guard unsafe self.window != nil else {
            detachFromObservedWindow()
            return
        }

        attachIfNeeded()
        applyDocumentEditedState()
    }

    deinit {
        MainActor.assumeIsolated {
            detachFromObservedWindow()
        }
    }

    func attachIfNeeded() {
        guard let window = unsafe self.window else { return }
        guard observedWindow !== window else { return }

        detachFromObservedWindow()
        observedWindow = window

        if window.delegate !== delegateProxy {
            unsafe delegateProxy.originalDelegate = window.delegate
        }

        delegateProxy.shouldAllowWindowClose = { [weak self] window in
            guard let self else { return true }

            guard isDocumentEdited else {
                return true
            }

            requestClose?(window) { [weak self, weak window] in
                guard let self, let window else { return }
                delegateProxy.performDeferredWindowClose(for: window)
            }
            return false
        }

        window.delegate = delegateProxy
    }

    func applyDocumentEditedState() {
        guard let window = unsafe self.window else { return }
        if window.isDocumentEdited != isDocumentEdited {
            window.isDocumentEdited = isDocumentEdited
        }
    }

    private func detachFromObservedWindow() {
        if let observedWindow, observedWindow.delegate === delegateProxy {
            unsafe observedWindow.delegate = delegateProxy.originalDelegate
        }
        delegateProxy.reset()
        observedWindow = nil
    }
}

private final class WindowCloseDelegateProxy: NSObject, NSWindowDelegate {
    nonisolated(unsafe) var originalDelegate: (NSObjectProtocol & NSWindowDelegate)?
    var shouldAllowWindowClose: ((NSWindow) -> Bool)?
    private var shouldBypassNextClose = false

    nonisolated override func responds(to aSelector: Selector!) -> Bool {
        super.responds(to: aSelector) || (unsafe originalDelegate?.responds(to: aSelector) ?? false)
    }

    nonisolated override func forwardingTarget(for aSelector: Selector!) -> Any? {
        if unsafe originalDelegate?.responds(to: aSelector) == true {
            return unsafe originalDelegate
        }

        return super.forwardingTarget(for: aSelector)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if shouldBypassNextClose {
            shouldBypassNextClose = false
            return unsafe originalDelegate?.windowShouldClose?(sender) ?? true
        }

        guard shouldAllowWindowClose?(sender) ?? true else {
            return false
        }

        return unsafe originalDelegate?.windowShouldClose?(sender) ?? true
    }

    func performDeferredWindowClose(for window: NSWindow) {
        shouldBypassNextClose = true
        DispatchQueue.main.async {
            window.performClose(nil)
            if window.isVisible {
                window.close()
            }
        }
    }

    func reset() {
        unsafe originalDelegate = nil
        shouldAllowWindowClose = nil
        shouldBypassNextClose = false
    }
}
