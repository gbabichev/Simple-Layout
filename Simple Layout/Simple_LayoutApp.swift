//
//  Simple_LayoutApp.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

@main
struct Simple_LayoutApp: App {
    @StateObject private var aboutController = AboutOverlayController()
    @StateObject private var updateCenter = AppUpdateCenter.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(aboutController)
                .environmentObject(updateCenter)
        }
        .commands {
            SimpleLayoutCommands(
                aboutController: aboutController,
                updateCenter: updateCenter
            )
        }
    }
}

private struct SimpleLayoutCommands: Commands {
    @Environment(\.undoManager) private var undoManager
    @FocusedValue(\.layoutPrintCommand) private var layoutPrintCommand

    @ObservedObject var aboutController: AboutOverlayController
    @ObservedObject var updateCenter: AppUpdateCenter

    var body: some Commands {
        CommandGroup(replacing: .printItem) {
            Button("Print…") {
                layoutPrintCommand?.print()
            }
            .keyboardShortcut("p", modifiers: [.command])
            .disabled(!(layoutPrintCommand?.canPrint ?? false))
        }

        CommandGroup(replacing: .undoRedo) {
            Button(undoManager?.undoMenuItemTitle ?? "Undo") {
                undoManager?.undo()
            }
            .keyboardShortcut("z", modifiers: [.command])
            .disabled(!(undoManager?.canUndo ?? false))

            Button(undoManager?.redoMenuItemTitle ?? "Redo") {
                undoManager?.redo()
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(!(undoManager?.canRedo ?? false))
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
