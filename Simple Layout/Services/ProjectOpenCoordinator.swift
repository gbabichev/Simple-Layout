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
    private var pendingProjectURLs: [URL] = []

    private init() {}

    func queueProjectURLs(_ urls: [URL]) {
        let projectURLs = urls.filter { url in
            url.pathExtension.lowercased() == "simplelayout" || url.pathExtension.lowercased() == "json"
        }
        guard !projectURLs.isEmpty else { return }

        pendingProjectURLs.append(contentsOf: projectURLs)
        pendingRequestID = UUID()

        if SimpleLayoutWindowRouter.hasReusableMainWindow {
            SimpleLayoutWindowRouter.bringReusableMainWindowToFront()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            republishRequestAfterLaunchSettlesIfNeeded()
        }
    }

    func hasPendingProjectURLs() -> Bool {
        !pendingProjectURLs.isEmpty
    }

    func consumeNextProjectURL() -> URL? {
        guard !pendingProjectURLs.isEmpty else { return nil }

        SimpleLayoutWindowRouter.bringReusableMainWindowToFront()
        return pendingProjectURLs.removeFirst()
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
        NSApp.windows.first { window in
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
        ProjectOpenCoordinator.shared.queueProjectURLs(urls)
    }

    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        ProjectOpenCoordinator.shared.queueProjectURLs([URL(fileURLWithPath: filename)])
        return true
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        ProjectOpenCoordinator.shared.queueProjectURLs(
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
