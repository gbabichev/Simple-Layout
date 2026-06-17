//
//  ProjectOpenCoordinator.swift
//  Simple Layout
//
//  Created by George Babichev on 6/12/26.
//

import AppKit
import Combine
import Foundation

@MainActor
final class ProjectOpenCoordinator: ObservableObject {
    static let shared = ProjectOpenCoordinator()

    @Published private(set) var pendingRequestID = UUID()
    private var pendingProjectOpens: [PendingProjectOpen] = []

    private init() {}

    func queueProjectURLs(
        _ urls: [URL],
        presentation: ProjectOpenPresentation = .automatic
    ) {
        let projectURLs = urls.filter { url in
            url.pathExtension.lowercased() == "simplelayout" || url.pathExtension.lowercased() == "json"
        }
        guard !projectURLs.isEmpty else { return }

        let presentation = presentation.excludingWindowNumbers(SimpleLayoutWindowRouter.reusableMainWindowNumbers)
        pendingProjectOpens.append(
            contentsOf: projectURLs.map { PendingProjectOpen(url: $0, presentation: presentation) }
        )
        pendingRequestID = UUID()

        if shouldOpenNewWindowForPendingProject {
            NSApp.activate(ignoringOtherApps: true)
        } else if SimpleLayoutWindowRouter.hasReusableMainWindow {
            SimpleLayoutWindowRouter.bringReusableMainWindowToFront()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            republishRequestAfterLaunchSettlesIfNeeded()
        }
    }

    func queueExternalProjectURLs(_ urls: [URL]) {
        let presentation: ProjectOpenPresentation = SimpleLayoutTerminationCoordinator.shared.hasDirtyDocumentWindow
            ? .newWindow(excludingWindowNumbers: [])
            : .automatic

        queueProjectURLs(urls, presentation: presentation)
    }

    func hasPendingProjectURLs() -> Bool {
        !pendingProjectOpens.isEmpty
    }

    var shouldOpenNewWindowForPendingProject: Bool {
        pendingProjectOpens.first?.presentation.requiresNewWindow == true
    }

    func consumeNextProjectURL(for window: NSWindow?, isDocumentDirty: Bool) -> URL? {
        guard let pendingOpen = pendingProjectOpens.first else { return nil }
        if !pendingOpen.canBeConsumed(by: window, isDocumentDirty: isDocumentDirty) {
            return nil
        }

        pendingProjectOpens.removeFirst()
        if pendingOpen.presentation == .automatic {
            SimpleLayoutWindowRouter.bringReusableMainWindowToFront()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            window?.makeKeyAndOrderFront(nil)
        }
        return pendingOpen.url
    }

    private func republishRequestAfterLaunchSettlesIfNeeded() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard let self else { return }
            guard hasPendingProjectURLs(), !SimpleLayoutWindowRouter.hasReusableMainWindow else { return }

            pendingRequestID = UUID()
        }
    }
}

enum ProjectOpenPresentation: Equatable {
    case automatic
    case newWindow(excludingWindowNumbers: Set<Int>)

    var requiresNewWindow: Bool {
        switch self {
        case .automatic:
            false
        case .newWindow:
            true
        }
    }

    func excludingWindowNumbers(_ windowNumbers: Set<Int>) -> ProjectOpenPresentation {
        switch self {
        case .automatic:
            return self
        case .newWindow(let excludedWindowNumbers):
            return .newWindow(excludingWindowNumbers: excludedWindowNumbers.union(windowNumbers))
        }
    }
}

private struct PendingProjectOpen {
    let url: URL
    let presentation: ProjectOpenPresentation

    func canBeConsumed(by window: NSWindow?, isDocumentDirty: Bool) -> Bool {
        switch presentation {
        case .automatic:
            return true
        case .newWindow(let excludedWindowNumbers):
            guard !isDocumentDirty else { return false }
            guard let window else { return true }

            return !excludedWindowNumbers.contains(window.windowNumber)
        }
    }
}

@MainActor
enum SimpleLayoutWindowRouter {
    static var hasReusableMainWindow: Bool {
        reusableMainWindow != nil
    }

    static func bringReusableMainWindowToFront() {
        bringWindowToFront(reusableMainWindow)
    }

    private static func bringWindowToFront(_ window: NSWindow?) {
        NSApp.activate(ignoringOtherApps: true)

        guard let window else { return }
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        window.makeKeyAndOrderFront(nil)
    }

    private static var reusableMainWindow: NSWindow? {
        reusableMainWindows.first
    }

    static var reusableMainWindowNumbers: Set<Int> {
        Set(reusableMainWindows.map(\.windowNumber))
    }

    private static var reusableMainWindows: [NSWindow] {
        NSApp.windows.filter { window in
            window.canBecomeMain
                && !window.isSheet
                && !(window is NSPanel)
                && (window.isVisible || window.isMiniaturized)
        }
    }
}

@MainActor
final class SimpleLayoutAppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        ProjectOpenCoordinator.shared.queueExternalProjectURLs(urls)
    }

    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        ProjectOpenCoordinator.shared.queueExternalProjectURLs([URL(fileURLWithPath: filename)])
        return true
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        ProjectOpenCoordinator.shared.queueExternalProjectURLs(
            filenames.map { URL(fileURLWithPath: $0) }
        )
        sender.reply(toOpenOrPrint: .success)
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        SimpleLayoutTerminationCoordinator.shared.applicationShouldTerminate(sender)
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        return true
    }
}
