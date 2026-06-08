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

private struct LayoutPrintCommandKey: FocusedValueKey {
    typealias Value = LayoutPrintCommand
}

extension FocusedValues {
    var layoutPrintCommand: LayoutPrintCommand? {
        get { self[LayoutPrintCommandKey.self] }
        set { self[LayoutPrintCommandKey.self] = newValue }
    }
}
