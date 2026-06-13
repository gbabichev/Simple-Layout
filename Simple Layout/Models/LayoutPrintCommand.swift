//
//  LayoutPrintCommand.swift
//  Simple Layout
//
//  Created by George Babichev on 6/8/26.
//

import SwiftUI

struct LayoutPrintCommand {
    let canPrint: Bool
    let print: () -> Void
}

struct LayoutFileCommand {
    let canClearImages: Bool
    let canPreviewPDF: Bool
    let canExportPDF: Bool
    let openProject: () -> Void
    let saveProject: () -> Void
    let saveProjectAs: () -> Void
    let importImages: () -> Void
    let clearImages: () -> Void
    let previewPDF: () -> Void
    let exportPDF: () -> Void
}

struct LayoutPageCommand {
    let canAddBlankPage: Bool
    let canMovePageEarlier: Bool
    let canMovePageLater: Bool
    let canDeletePage: Bool
    let canDeleteAllPages: Bool
    let addBlankPage: () -> Void
    let movePageEarlier: () -> Void
    let movePageLater: () -> Void
    let deletePage: () -> Void
    let deleteAllPages: () -> Void
}

struct LayoutUndoCommand {
    let canUndo: Bool
    let canRedo: Bool
    let undoTitle: String
    let redoTitle: String
    let undo: () -> Void
    let redo: () -> Void
}

private struct LayoutPrintCommandKey: FocusedValueKey {
    typealias Value = LayoutPrintCommand
}

private struct LayoutFileCommandKey: FocusedValueKey {
    typealias Value = LayoutFileCommand
}

private struct LayoutPageCommandKey: FocusedValueKey {
    typealias Value = LayoutPageCommand
}

private struct LayoutUndoCommandKey: FocusedValueKey {
    typealias Value = LayoutUndoCommand
}

extension FocusedValues {
    var layoutPrintCommand: LayoutPrintCommand? {
        get { self[LayoutPrintCommandKey.self] }
        set { self[LayoutPrintCommandKey.self] = newValue }
    }

    var layoutFileCommand: LayoutFileCommand? {
        get { self[LayoutFileCommandKey.self] }
        set { self[LayoutFileCommandKey.self] = newValue }
    }

    var layoutPageCommand: LayoutPageCommand? {
        get { self[LayoutPageCommandKey.self] }
        set { self[LayoutPageCommandKey.self] = newValue }
    }

    var layoutUndoCommand: LayoutUndoCommand? {
        get { self[LayoutUndoCommandKey.self] }
        set { self[LayoutUndoCommandKey.self] = newValue }
    }
}
