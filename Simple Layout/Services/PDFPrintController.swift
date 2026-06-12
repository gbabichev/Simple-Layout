//
//  PDFPrintController.swift
//  Simple Layout
//
//  Created by George Babichev on 6/8/26.
//

import AppKit
import Combine
import PDFKit

@MainActor
final class PDFPrintController: NSObject, ObservableObject {
    private var activePrintOperation: NSPrintOperation?

    func print(url: URL) throws {
        guard let document = PDFDocument(url: url) else {
            throw PDFPrintError.couldNotOpenPDF
        }

        let printInfo = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
        printInfo.horizontalPagination = .automatic
        printInfo.verticalPagination = .automatic
        printInfo.isHorizontallyCentered = true
        printInfo.isVerticallyCentered = true

        guard let operation = document.printOperation(
            for: printInfo,
            scalingMode: .pageScaleDownToFit,
            autoRotate: true
        ) else {
            throw PDFPrintError.couldNotCreatePrintOperation
        }

        operation.showsPrintPanel = true
        operation.showsProgressPanel = true

        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            activePrintOperation = operation
            unsafe operation.runModal(
                for: window,
                delegate: self,
                didRun: #selector(printOperationDidRun(_:success:contextInfo:)),
                contextInfo: nil
            )
        } else {
            operation.run()
        }
    }

    @objc private func printOperationDidRun(
        _ printOperation: NSPrintOperation,
        success _: Bool,
        contextInfo _: UnsafeMutableRawPointer?
    ) {
        if activePrintOperation === printOperation {
            activePrintOperation = nil
        }
    }
}

private enum PDFPrintError: LocalizedError {
    case couldNotOpenPDF
    case couldNotCreatePrintOperation

    var errorDescription: String? {
        switch self {
        case .couldNotOpenPDF:
            "The PDF could not be opened for printing."
        case .couldNotCreatePrintOperation:
            "The print operation could not be created."
        }
    }
}
