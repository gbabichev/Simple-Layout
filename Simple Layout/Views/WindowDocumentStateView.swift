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
    let requestClose: (
        NSWindow,
        @escaping @MainActor () -> Void,
        @escaping @MainActor () -> Void
    ) -> Void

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
    var requestClose: ((
        NSWindow,
        @escaping @MainActor () -> Void,
        @escaping @MainActor () -> Void
    ) -> Void)?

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

            requestClose?(
                window,
                { [weak self, weak window] in
                    guard let self, let window else { return }
                    delegateProxy.performDeferredWindowClose(for: window)
                },
                {}
            )
            return false
        }

        window.delegate = delegateProxy
        SimpleLayoutTerminationCoordinator.shared.register(
            window: window,
            isDocumentEdited: { [weak self] in
                self?.isDocumentEdited ?? false
            },
            requestClose: { [weak self, weak window] completion in
                guard let self, let window else {
                    completion(true)
                    return
                }

                guard isDocumentEdited else {
                    completion(true)
                    return
                }

                requestClose?(
                    window,
                    { [weak self, weak window] in
                        guard let self, let window else {
                            completion(true)
                            return
                        }
                        delegateProxy.performDeferredWindowClose(for: window)
                        completion(true)
                    },
                    {
                        completion(false)
                    }
                )
            }
        )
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
        if let observedWindow {
            SimpleLayoutTerminationCoordinator.shared.unregister(window: observedWindow)
        }
        delegateProxy.reset()
        observedWindow = nil
    }
}

@MainActor
final class SimpleLayoutTerminationCoordinator {
    static let shared = SimpleLayoutTerminationCoordinator()

    private final class Entry {
        weak var window: NSWindow?
        var isDocumentEdited: () -> Bool
        var requestClose: (@escaping @MainActor (Bool) -> Void) -> Void

        init(
            window: NSWindow,
            isDocumentEdited: @escaping () -> Bool,
            requestClose: @escaping (@escaping @MainActor (Bool) -> Void) -> Void
        ) {
            self.window = window
            self.isDocumentEdited = isDocumentEdited
            self.requestClose = requestClose
        }
    }

    private var entries: [ObjectIdentifier: Entry] = [:]
    private var pendingApplication: NSApplication?
    private var isResolvingTermination = false

    private init() {}

    func register(
        window: NSWindow,
        isDocumentEdited: @escaping () -> Bool,
        requestClose: @escaping (@escaping @MainActor (Bool) -> Void) -> Void
    ) {
        entries[ObjectIdentifier(window)] = Entry(
            window: window,
            isDocumentEdited: isDocumentEdited,
            requestClose: requestClose
        )
    }

    func unregister(window: NSWindow) {
        entries.removeValue(forKey: ObjectIdentifier(window))
    }

    var hasDirtyDocumentWindow: Bool {
        !currentDirtyEntries().isEmpty
    }

    func applicationShouldTerminate(_ application: NSApplication) -> NSApplication.TerminateReply {
        let dirtyEntries = currentDirtyEntries()
        guard !dirtyEntries.isEmpty else { return .terminateNow }
        guard !isResolvingTermination else { return .terminateLater }

        isResolvingTermination = true
        pendingApplication = application
        resolveTermination(for: dirtyEntries, index: 0)
        return .terminateLater
    }

    private func currentDirtyEntries() -> [Entry] {
        entries = entries.filter { _, entry in
            entry.window != nil
        }

        return entries.values.filter { entry in
            guard let window = entry.window else { return false }
            return (window.isVisible || window.isMiniaturized) && entry.isDocumentEdited()
        }
    }

    private func resolveTermination(for entries: [Entry], index: Int) {
        guard index < entries.count else {
            finishTermination(shouldTerminate: true)
            return
        }

        let entry = entries[index]
        guard let window = entry.window, entry.isDocumentEdited() else {
            resolveTermination(for: entries, index: index + 1)
            return
        }

        NSApp.activate(ignoringOtherApps: true)
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        window.makeKeyAndOrderFront(nil)

        entry.requestClose { [weak self] shouldContinue in
            guard let self else { return }

            if shouldContinue {
                resolveTermination(for: entries, index: index + 1)
            } else {
                finishTermination(shouldTerminate: false)
            }
        }
    }

    private func finishTermination(shouldTerminate: Bool) {
        let application = pendingApplication ?? NSApplication.shared
        pendingApplication = nil
        isResolvingTermination = false
        application.reply(toApplicationShouldTerminate: shouldTerminate)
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
