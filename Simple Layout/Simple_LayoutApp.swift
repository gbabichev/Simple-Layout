//
//  Simple_LayoutApp.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import AppKit
import SwiftUI

@main
struct Simple_LayoutApp: App {
    @Environment(\.openWindow) private var openWindow
    @NSApplicationDelegateAdaptor(SimpleLayoutAppDelegate.self) private var appDelegate
    @StateObject private var aboutController = AboutOverlayController.shared
    @StateObject private var updateCenter = AppUpdateCenter.shared
    @StateObject private var projectOpenCoordinator = ProjectOpenCoordinator.shared

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environmentObject(aboutController)
                .environmentObject(updateCenter)
                .environmentObject(projectOpenCoordinator)
        }
        .handlesExternalEvents(matching: ["*"])
        .commands {
            SimpleLayoutCommands(
                aboutController: aboutController,
                updateCenter: updateCenter
            )
        }
        .onChange(of: projectOpenCoordinator.pendingRequestID) { _, _ in
            openWindowForPendingProjectIfNeeded()
        }
    }

    private func openWindowForPendingProjectIfNeeded() {
        guard projectOpenCoordinator.hasPendingProjectURLs() else { return }

        if projectOpenCoordinator.shouldOpenNewWindowForPendingProject {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "main")
        } else if SimpleLayoutWindowRouter.hasReusableMainWindow {
            SimpleLayoutWindowRouter.bringReusableMainWindowToFront()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "main")
        }
    }
}

private struct SimpleLayoutCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    @FocusedValue(\.layoutFileCommand) private var layoutFileCommand
    @FocusedValue(\.layoutPageCommand) private var layoutPageCommand
    @FocusedValue(\.layoutPrintCommand) private var layoutPrintCommand
    @FocusedValue(\.layoutUndoCommand) private var layoutUndoCommand

    @ObservedObject var aboutController: AboutOverlayController
    @ObservedObject var updateCenter: AppUpdateCenter

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button {
                openWindow(id: "main")
            } label: {
                Label("New Window", systemImage: "macwindow.badge.plus")
            }
            .keyboardShortcut("n", modifiers: [.command])

            Divider()

            Button {
                layoutFileCommand?.openProject()
            } label: {
                Label("Open Project…", systemImage: "folder")
            }
            .keyboardShortcut("o", modifiers: [.command])
            .disabled(layoutFileCommand == nil)

            Button {
                layoutFileCommand?.saveProject()
            } label: {
                Label("Save Project", systemImage: "tray.and.arrow.down")
            }
            .keyboardShortcut("s", modifiers: [.command])
            .disabled(layoutFileCommand == nil)

            Button {
                layoutFileCommand?.saveProjectAs()
            } label: {
                Label("Save Project As…", systemImage: "square.and.arrow.down.on.square")
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
            .disabled(layoutFileCommand == nil)

            Button {
                layoutFileCommand?.importImages()
            } label: {
                Label("Import Images…", systemImage: "photo.badge.plus")
            }
            .keyboardShortcut("i", modifiers: [.command])
            .disabled(layoutFileCommand == nil)

            Button(role: .destructive) {
                layoutFileCommand?.clearImages()
            } label: {
                Label("Clear Images", systemImage: "trash")
            }
            .disabled(!(layoutFileCommand?.canClearImages ?? false))

            Divider()

            Button {
                layoutFileCommand?.previewPDF()
            } label: {
                Label("Preview PDF", systemImage: "eye")
            }
            .keyboardShortcut("y", modifiers: [.command])
            .disabled(!(layoutFileCommand?.canPreviewPDF ?? false))

            Button {
                layoutFileCommand?.exportPDF()
            } label: {
                Label("Export PDF…", systemImage: "square.and.arrow.down")
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .disabled(!(layoutFileCommand?.canExportPDF ?? false))
        }

        CommandMenu("Pages") {
            Button {
                layoutPageCommand?.addBlankPage()
            } label: {
                Label("Add Blank Page", systemImage: "plus.square")
            }
            .disabled(!(layoutPageCommand?.canAddBlankPage ?? false))

            Divider()

            Button {
                layoutPageCommand?.movePageEarlier()
            } label: {
                Label("Move Page Earlier", systemImage: "arrow.left")
            }
            .disabled(!(layoutPageCommand?.canMovePageEarlier ?? false))

            Button {
                layoutPageCommand?.movePageLater()
            } label: {
                Label("Move Page Later", systemImage: "arrow.right")
            }
            .disabled(!(layoutPageCommand?.canMovePageLater ?? false))

            Divider()

            Button(role: .destructive) {
                layoutPageCommand?.deletePage()
            } label: {
                Label("Delete Page", systemImage: "trash")
            }
            .disabled(!(layoutPageCommand?.canDeletePage ?? false))

            Button(role: .destructive) {
                layoutPageCommand?.deleteAllPages()
            } label: {
                Label("Delete All Pages", systemImage: "trash.slash")
            }
            .disabled(!(layoutPageCommand?.canDeleteAllPages ?? false))
        }

        CommandGroup(replacing: .printItem) {
            Button {
                layoutPrintCommand?.print()
            } label: {
                Label("Print…", systemImage: "printer")
            }
            .keyboardShortcut("p", modifiers: [.command])
            .disabled(!(layoutPrintCommand?.canPrint ?? false))
        }

        CommandGroup(replacing: .undoRedo) {
            Button {
                layoutUndoCommand?.undo()
            } label: {
                Label(layoutUndoCommand?.undoTitle ?? "Undo", systemImage: "arrow.uturn.backward")
            }
            .keyboardShortcut("z", modifiers: [.command])
            .disabled(!(layoutUndoCommand?.canUndo ?? false))

            Button {
                layoutUndoCommand?.redo()
            } label: {
                Label(layoutUndoCommand?.redoTitle ?? "Redo", systemImage: "arrow.uturn.forward")
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(!(layoutUndoCommand?.canRedo ?? false))
        }

        CommandGroup(replacing: .appInfo) {
            Button {
                aboutController.present()
            } label: {
                Label("About Simple Layout", systemImage: "info.circle")
            }

            Button {
                updateCenter.checkForUpdates(trigger: .manual)
            } label: {
                Label("Check for Updates…", systemImage: "arrow.triangle.2.circlepath.circle")
            }
            .disabled(updateCenter.isChecking)
        }
    }
}
