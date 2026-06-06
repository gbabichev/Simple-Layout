//
//  ContentView.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var quickLookPreviewer = QuickLookPreviewer()

    @State private var images: [ImageFile] = []
    @State private var selectedGrid: GridPreset = .twoByTwo
    @State private var customColumns = 2
    @State private var customRows = 2
    @State private var imageTilePadding = 12.0
    @State private var selectedPageSize: PageSizePreset = .letter
    @State private var orientation: PageOrientation = .portrait
    @State private var customPageWidth = 8.5
    @State private var customPageHeight = 11.0
    @State private var showsPageNumbers = false
    @State private var pageNumberPlacement: PageNumberPlacement = .bottomTrailing
    @State private var headerText = ""
    @State private var headerFontFamily: HeaderFontFamily = .system
    @State private var headerFontWeight: HeaderFontWeight = .semibold
    @State private var headerFontSize = 18.0
    @State private var headerAlignment: HeaderAlignment = .center
    @State private var showsHeaderRule = true
    @State private var exportMessage: String?
    @State private var alert: AppAlert?
    @State private var isExporting = false
    @State private var isGeneratingPreview = false
    @State private var previewPageIndex = 0

    private var gridDimensions: GridDimensions {
        selectedGrid.dimensions(customColumns: customColumns, customRows: customRows)
    }

    private var pageCount: Int {
        guard gridDimensions.capacity > 0, !images.isEmpty else { return 0 }
        return Int(ceil(Double(images.count) / Double(gridDimensions.capacity)))
    }

    private var layoutNavigationSubtitle: String {
        let imageLabel = gridDimensions.capacity == 1 ? "image" : "images"
        return "\(gridDimensions.columns)x\(gridDimensions.rows), \(gridDimensions.capacity) \(imageLabel) per page"
    }

    private var headerSettings: HeaderSettings {
        HeaderSettings(
            text: headerText,
            fontFamily: headerFontFamily,
            fontWeight: headerFontWeight,
            fontSize: headerFontSize,
            alignment: headerAlignment,
            showsRule: showsHeaderRule
        )
    }

    private var activePreviewPageIndex: Int {
        min(previewPageIndex, max(pageCount - 1, 0))
    }

    private var previewPageImages: [ImageFile] {
        guard gridDimensions.capacity > 0, !images.isEmpty else { return [] }

        let startIndex = activePreviewPageIndex * gridDimensions.capacity
        let endIndex = min(startIndex + gridDimensions.capacity, images.count)
        guard startIndex < endIndex else { return [] }

        return Array(images[startIndex..<endIndex])
    }

    private var currentPageSize: CGSize {
        let baseSize = selectedPageSize.size(width: customPageWidth, height: customPageHeight)
        return orientation.apply(to: baseSize)
    }

    private var pageSizeDescription: String {
        let width = currentPageSize.width / 72
        let height = currentPageSize.height / 72
        return "\(formattedInches(width)) x \(formattedInches(height)) in"
    }

    private var pdfExportSettings: PDFExportSettings {
        PDFExportSettings(
            columns: gridDimensions.columns,
            rows: gridDimensions.rows,
            pageSize: currentPageSize,
            cellSpacing: CGFloat(imageTilePadding),
            showsPageNumbers: showsPageNumbers,
            pageNumberPlacement: pageNumberPlacement,
            header: headerSettings
        )
    }

    private var canGeneratePDF: Bool {
        !images.isEmpty && !isExporting && !isGeneratingPreview
    }

    var body: some View {
        NavigationSplitView {
            ImageSidebarView(
                images: images,
                moveUp: { moveImage(from: $0, to: $0 - 1) },
                moveDown: { moveImage(from: $0, to: $0 + 1) },
                remove: removeImage
            )
            .navigationSplitViewColumnWidth(min: 200, ideal: 200, max: 440)
        } detail: {
            settingsView
                .navigationTitle("Simple Layout")
                .navigationSubtitle(layoutNavigationSubtitle)
        }
        .frame(minWidth: 1180, minHeight: 640)
        .background(
            SpaceKeyShortcut(isEnabled: canGeneratePDF) {
                previewPDF()
            }
        )
        .toolbar {
            ToolbarItemGroup {
                Button {
                    addImages()
                } label: {
                    Label("Add File", systemImage: "plus")
                }
                .keyboardShortcut("o", modifiers: [.command])
                .help("Add image files")

                Button {
                    clearImages()
                } label: {
                    Label("Clear", systemImage: "trash")
                }
                .disabled(images.isEmpty)
                .help("Clear selected images")

                Button {
                    previewPDF()
                } label: {
                    Label(isGeneratingPreview ? "Previewing" : "Preview", systemImage: "eye")
                }
                .disabled(!canGeneratePDF)
                .help("Preview PDF with Quick Look (Space)")

                Button {
                    exportPDF()
                } label: {
                    Label(isExporting ? "Exporting" : "Export", systemImage: "square.and.arrow.down")
                }
                .keyboardShortcut("s", modifiers: [.command])
                .disabled(images.isEmpty || isExporting)
                .help("Export PDF")
            }
        }
        .alert(item: $alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private var settingsView: some View {
        HStack(spacing: 0) {
            PreviewColumn(
                gridDimensions: gridDimensions,
                pageSize: currentPageSize,
                orientation: orientation,
                cellSpacing: CGFloat(imageTilePadding),
                imageURLs: previewPageImages.map(\.url),
                activePageIndex: activePreviewPageIndex,
                pageCount: pageCount,
                showsPageNumber: showsPageNumbers,
                pageNumberPlacement: pageNumberPlacement,
                header: headerSettings,
                pageSizeDescription: pageSizeDescription,
                imageCount: images.count,
                exportMessage: exportMessage,
                previousPage: {
                    previewPageIndex = max(activePreviewPageIndex - 1, 0)
                },
                nextPage: {
                    previewPageIndex = min(activePreviewPageIndex + 1, max(pageCount - 1, 0))
                }
            )

            Divider()

            InspectorColumn(
                selectedGrid: $selectedGrid,
                customColumns: $customColumns,
                customRows: $customRows,
                imageTilePadding: $imageTilePadding,
                selectedPageSize: $selectedPageSize,
                customPageWidth: $customPageWidth,
                customPageHeight: $customPageHeight,
                orientation: $orientation,
                showsPageNumbers: $showsPageNumbers,
                pageNumberPlacement: $pageNumberPlacement,
                headerText: $headerText,
                headerFontFamily: $headerFontFamily,
                headerFontWeight: $headerFontWeight,
                headerFontSize: $headerFontSize,
                headerAlignment: $headerAlignment,
                showsHeaderRule: $showsHeaderRule,
                pageSizeDescription: pageSizeDescription
            )
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func formattedInches(_ value: CGFloat) -> String {
        var text = String(format: "%.2f", Double(value))
        while text.last == "0" {
            text.removeLast()
        }
        if text.last == "." {
            text.removeLast()
        }
        return text
    }

    private func addImages() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.prompt = "Add"

        guard panel.runModal() == .OK else { return }

        let newImages = panel.urls.map(ImageFile.init(url:))
        let existingURLs = Set(images.map(\.url))
        images.append(contentsOf: newImages.filter { !existingURLs.contains($0.url) })
        exportMessage = nil
        previewPageIndex = activePreviewPageIndex
    }

    private func clearImages() {
        images.removeAll()
        exportMessage = nil
        previewPageIndex = 0
    }

    private func moveImage(from source: Int, to destination: Int) {
        guard images.indices.contains(source), images.indices.contains(destination) else { return }
        let image = images.remove(at: source)
        images.insert(image, at: destination)
        exportMessage = nil
        previewPageIndex = activePreviewPageIndex
    }

    private func removeImage(at index: Int) {
        guard images.indices.contains(index) else { return }
        images.remove(at: index)
        exportMessage = nil
        previewPageIndex = activePreviewPageIndex
    }

    private func previewPDF() {
        guard canGeneratePDF else { return }

        isGeneratingPreview = true
        defer { isGeneratingPreview = false }

        do {
            let outputURL = try quickLookPreviewURL()
            try PDFLayoutGenerator.export(
                imageURLs: images.map(\.url),
                settings: pdfExportSettings,
                outputURL: outputURL
            )
            quickLookPreviewer.preview(url: outputURL)
        } catch {
            alert = AppAlert(
                title: "Preview Failed",
                message: error.localizedDescription
            )
        }
    }

    private func quickLookPreviewURL() throws -> URL {
        let directoryURL = FileManager.default.temporaryDirectory.appendingPathComponent(
            "Simple Layout Quick Look",
            isDirectory: true
        )
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )

        let outputURL = directoryURL.appendingPathComponent("Simple Layout Preview.pdf")
        if FileManager.default.fileExists(atPath: outputURL.path) {
            try FileManager.default.removeItem(at: outputURL)
        }

        return outputURL
    }

    private func exportPDF() {
        guard !images.isEmpty else { return }

        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.pdf]
        savePanel.canCreateDirectories = true
        savePanel.isExtensionHidden = false
        savePanel.nameFieldStringValue = "Simple Layout.pdf"

        guard savePanel.runModal() == .OK, let outputURL = savePanel.url else { return }

        isExporting = true
        defer { isExporting = false }

        do {
            try PDFLayoutGenerator.export(
                imageURLs: images.map(\.url),
                settings: pdfExportSettings,
                outputURL: outputURL
            )
            exportMessage = "Saved \(outputURL.lastPathComponent)"
        } catch {
            alert = AppAlert(
                title: "Export Failed",
                message: error.localizedDescription
            )
        }
    }
}

#Preview {
    ContentView()
}
