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
    @EnvironmentObject private var aboutController: AboutOverlayController
    @EnvironmentObject private var updateCenter: AppUpdateCenter
    @EnvironmentObject private var projectOpenCoordinator: ProjectOpenCoordinator
    @StateObject private var quickLookPreviewer = QuickLookPreviewer()
    @StateObject private var pdfPrintController = PDFPrintController()
    @State private var undoHistory: [LayoutHistoryEntry] = []
    @State private var redoHistory: [LayoutHistoryEntry] = []
    @State private var savedProjectFingerprint: Data?
    @State private var savedProjectHasMeaningfulContent = false
    @State private var isPresentingUnsavedCloseAlert = false
    @State private var hostWindow: NSWindow?
    @State private var pendingProjectOpenRetryTask: Task<Void, Never>?
    @State private var currentProjectURL: URL?
    @State private var projectDisplayName: String?
    @State private var imageAccessIssues: [ImageAccessIssue] = []
    @State private var isPresentingImageReconnectPanel = false

    @State private var imageSlots: [ImageFile?] = []
    @State private var imageLibrary: [ImageFile] = []
    @State private var minimumVisibleSlotCount = 0
    @State private var arrangementMode: ImageArrangementMode = .auto
    @State private var selectedGrid: GridPreset = .twoByThree
    @State private var customColumns = 2
    @State private var customRows = 2
    @State private var imageTilePadding = LayoutDefaults.imageTilePadding
    @State private var pageMargin = LayoutDefaults.pageMargin
    @State private var imageScaleMode: ImageScaleMode = .fit
    @State private var selectedPageSize: PageSizePreset = .letter
    @State private var orientation: PageOrientation = .portrait
    @State private var customPageWidth = 8.5
    @State private var customPageHeight = 11.0
    @State private var showsPageNumbers = false
    @State private var pageNumberPlacement: PageNumberPlacement = .bottomTrailing
    @State private var pdfCompression: PDFCompressionPreset = .balanced
    @State private var headerText = ""
    @State private var headerFontFamily: HeaderFontFamily = .system
    @State private var headerFontWeight: HeaderFontWeight = .semibold
    @State private var headerFontSize = LayoutDefaults.headerFontSize
    @State private var headerAlignment: HeaderAlignment = .center
    @State private var showsHeaderRule = true
    @State private var noteFontFamily: HeaderFontFamily = .system
    @State private var noteFontWeight: HeaderFontWeight = .semibold
    @State private var noteFontSize = LayoutDefaults.noteFontSize
    @State private var noteAlignment: HeaderAlignment = .center
    @State private var notePlacement: NotePlacement = .top
    @State private var noteTemplatePreset: NoteTemplatePreset = .step
    @State private var customNoteTemplatePattern = "Step {n}"
    @State private var alert: AppAlert?
    @State private var isExporting = false
    @State private var isPrinting = false
    @State private var pdfGenerationTask: Task<Void, Never>?
    @State private var pdfGenerationProgress: PDFExportProgress?
    @State private var pdfProgressTitle = "Exporting PDF"
    @State private var isShowingPDFProgress = false
    @State private var pdfProgressDelayTask: Task<Void, Never>?
    @State private var isPresentingPDFSavePanel = false
    @State private var isPresentingProjectSavePanel = false
    @State private var isPresentingProjectImporter = false
    @State private var isGeneratingPreview = false
    @AppStorage("isInspectorPresented") private var isInspectorPresented = true
    @AppStorage("showsImageFilenamesInPreview") private var showsImageFilenamesInPreview = true
    @State private var previewPageIndex = 0
    @State private var noteEditor: ImageNoteEditorState?
    @State private var cropEditor: ImageCropEditorState?

    private var gridDimensions: GridDimensions {
        selectedGrid.dimensions(customColumns: customColumns, customRows: customRows)
    }

    private var pageCount: Int {
        guard gridDimensions.capacity > 0, placedImageCount > 0 else { return 0 }
        return Int(ceil(Double(visibleSlotCount) / Double(gridDimensions.capacity)))
    }

    private var layoutNavigationSubtitle: String {
        "\(gridDimensions.columns)x\(gridDimensions.rows) • \(gridDimensions.capacity)/page • \(pageSizeDescription)"
    }

    private var layoutNavigationTitle: String {
        guard let projectDisplayName, !projectDisplayName.isEmpty else {
            return "Simple Layout"
        }

        return "Simple Layout • \(projectDisplayName)"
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

    private var noteSettings: NoteSettings {
        NoteSettings(
            fontFamily: noteFontFamily,
            fontWeight: noteFontWeight,
            fontSize: noteFontSize,
            alignment: noteAlignment,
            placement: notePlacement
        )
    }

    private var activePreviewPageIndex: Int {
        min(previewPageIndex, max(pageCount - 1, 0))
    }

    private var placedImages: [ImageFile] {
        imageSlots.compactMap(\.self)
    }

    private var imagePlacements: [ImagePlacement] {
        imageSlots.enumerated().compactMap { index, image in
            guard let image else { return nil }
            return ImagePlacement(slotIndex: index, image: image)
        }
    }

    private var imageSidebarItems: [ImageSidebarItem] {
        let slotIndicesByPath = Dictionary(grouping: imagePlacements, by: { imageLibraryKey(for: $0.image.url) })
            .mapValues { placements in
                placements.map(\.slotIndex).sorted()
            }

        return imageLibraryForDisplay.map { image in
            let slotIndices = slotIndicesByPath[imageLibraryKey(for: image.url)] ?? []
            return ImageSidebarItem(
                image: image,
                placementSlotIndices: slotIndices,
                placementSummary: placementSummary(for: slotIndices)
            )
        }
    }

    private var imageLibraryForDisplay: [ImageFile] {
        imageLibraryIncludingPlacedImages()
    }

    private var placedImageCount: Int {
        imagePlacements.count
    }

    private var visibleSlotCount: Int {
        guard gridDimensions.capacity > 0, placedImageCount > 0 else { return 0 }

        switch arrangementMode {
        case .auto:
            return placedImageCount
        case .free:
            return max(trimmedImageSlots(imageSlots).count, minimumVisibleSlotCount, gridDimensions.capacity)
        }
    }

    private var visibleImageSlots: [ImageFile?] {
        switch arrangementMode {
        case .auto:
            return placedImages.map { Optional.some($0) }
        case .free:
            var slots = trimmedImageSlots(imageSlots)
            let requiredSlotCount = max(slots.count, minimumVisibleSlotCount)
            if slots.count < requiredSlotCount {
                slots.append(contentsOf: Array(repeating: nil, count: requiredSlotCount - slots.count))
            }
            return slots
        }
    }

    private var previewPageImageSlots: [ImageFile?] {
        guard gridDimensions.capacity > 0 else { return [] }

        let startIndex = activePreviewPageStartIndex

        return (0..<gridDimensions.capacity).map { offset in
            let slotIndex = startIndex + offset
            guard imageSlots.indices.contains(slotIndex) else { return nil }
            return imageSlots[slotIndex]
        }
    }

    private var exportImageSlots: [PDFImageSlot?] {
        pdfImageSlots(from: visibleImageSlots)
    }

    private var arrangementModeBinding: Binding<ImageArrangementMode> {
        Binding(
            get: { arrangementMode },
            set: { setArrangementMode($0) }
        )
    }

    private var activePreviewPageStartIndex: Int {
        activePreviewPageIndex * gridDimensions.capacity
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
        makePDFExportSettings(pageNumberStart: 1)
    }

    private func makePDFExportSettings(pageNumberStart: Int) -> PDFExportSettings {
        PDFExportSettings(
            columns: gridDimensions.columns,
            rows: gridDimensions.rows,
            pageSize: currentPageSize,
            cellSpacing: CGFloat(imageTilePadding),
            margin: CGFloat(pageMargin),
            imageScaleMode: imageScaleMode,
            showsPageNumbers: showsPageNumbers,
            pageNumberPlacement: pageNumberPlacement,
            pageNumberStart: pageNumberStart,
            imageCompression: pdfCompression,
            header: headerSettings,
            note: noteSettings
        )
    }

    private var currentLayoutProject: LayoutProject {
        LayoutProject(
            schemaVersion: LayoutProject.currentSchemaVersion,
            arrangementMode: arrangementMode,
            selectedGrid: selectedGrid,
            customColumns: customColumns,
            customRows: customRows,
            imageTilePadding: imageTilePadding,
            pageMargin: pageMargin,
            imageScaleMode: imageScaleMode,
            selectedPageSize: selectedPageSize,
            orientation: orientation,
            customPageWidth: customPageWidth,
            customPageHeight: customPageHeight,
            showsPageNumbers: showsPageNumbers,
            pageNumberPlacement: pageNumberPlacement,
            pdfCompression: pdfCompression,
            headerText: headerText,
            headerFontFamily: headerFontFamily,
            headerFontWeight: headerFontWeight,
            headerFontSize: headerFontSize,
            headerAlignment: headerAlignment,
            showsHeaderRule: showsHeaderRule,
            noteFontFamily: noteFontFamily,
            noteFontWeight: noteFontWeight,
            noteFontSize: noteFontSize,
            noteAlignment: noteAlignment,
            notePlacement: notePlacement,
            noteTemplatePreset: noteTemplatePreset,
            customNoteTemplatePattern: customNoteTemplatePattern,
            imageLibrary: imageLibraryForDisplay.map { image in
                LayoutProjectImageSlot(
                    url: image.url,
                    note: image.note,
                    rotationDegrees: image.rotationDegrees,
                    cropAdjustment: image.cropAdjustment
                )
            },
            imageSlots: visibleImageSlots.map { image in
                image.map(LayoutProjectImageSlot.init)
            }
        )
    }

    private var currentProjectFingerprint: Data? {
        try? LayoutProjectDocument.data(from: currentLayoutProject)
    }

    private var isDocumentDirty: Bool {
        guard hasMeaningfulProjectContent || savedProjectHasMeaningfulContent else { return false }
        guard let savedProjectFingerprint, let currentProjectFingerprint else { return false }
        return savedProjectFingerprint != currentProjectFingerprint
    }

    private var hasProjectImages: Bool {
        !imageLibraryForDisplay.isEmpty || !visibleImageSlots.compactMap(\.self).isEmpty
    }

    private var hasMeaningfulProjectContent: Bool {
        hasProjectImages || headerSettings.hasText || showsPageNumbers
    }

    private var currentHistorySnapshot: LayoutHistorySnapshot {
        LayoutHistorySnapshot(
            imageSlots: imageSlots,
            imageLibrary: imageLibrary,
            minimumVisibleSlotCount: minimumVisibleSlotCount,
            arrangementMode: arrangementMode,
            previewPageIndex: activePreviewPageIndex
        )
    }

    private var layoutUndoCommand: LayoutUndoCommand {
        LayoutUndoCommand(
            canUndo: !undoHistory.isEmpty,
            canRedo: !redoHistory.isEmpty,
            undoTitle: undoHistory.last.map { "Undo \($0.actionName)" } ?? "Undo",
            redoTitle: redoHistory.last.map { "Redo \($0.actionName)" } ?? "Redo",
            undo: undoLayoutChange,
            redo: redoLayoutChange
        )
    }

    private var canGeneratePDF: Bool {
        placedImageCount > 0
            && !isExporting
            && !isGeneratingPreview
            && !isPrinting
            && !isPresentingPDFSavePanel
    }

    private var canClearImages: Bool {
        placedImageCount > 0 || !imageLibrary.isEmpty
    }

    private var canExportPDF: Bool {
        canGeneratePDF
    }

    private var canAddBlankPage: Bool {
        gridDimensions.capacity > 0 && placedImageCount > 0
    }

    private var canMovePageEarlier: Bool {
        activePreviewPageIndex > 0
    }

    private var canMovePageLater: Bool {
        activePreviewPageIndex < pageCount - 1
    }

    private var canDeletePage: Bool {
        pageCount > 0
    }

    private var canDeleteAllPages: Bool {
        !imageSlots.isEmpty || minimumVisibleSlotCount > 0
    }

    var body: some View {
        NavigationSplitView {
            ImageSidebarView(
                items: imageSidebarItems,
                canMoveUp: canMoveImageUp,
                canMoveDown: canMoveImageDown,
                moveUp: { moveImage(from: $0, to: $0 - 1) },
                moveDown: { moveImage(from: $0, to: $0 + 1) },
                rotate: rotateImage,
                rotateLibraryImage: rotateLibraryImage,
                remove: removeImage,
                removeLibraryImage: removeLibraryImage,
                canAutoArrange: !imageLibraryForDisplay.isEmpty,
                autoArrange: autoArrangeSidebarImages
            )
            .navigationSplitViewColumnWidth(min: 300, ideal: 280)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        addImages()
                    } label: {
                        Label("Add Images", systemImage: "photo.badge.plus")
                    }
                    .labelStyle(.iconOnly)
                    .help("Add image files (Command-I)")
                }
            }
        } detail: {
            settingsView
                .navigationTitle(layoutNavigationTitle)
                .navigationSubtitle(layoutNavigationSubtitle)
                .inspector(isPresented: $isInspectorPresented) {
                    inspectorView
                        .inspectorColumnWidth(300)
                }
        }
        .frame(minWidth: 700, minHeight: 640)
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button {
                    openProject()
                } label: {
                    Label("Open Project", systemImage: "folder")
                }
                .labelStyle(.iconOnly)
                .keyboardShortcut("o", modifiers: [.command])
                .help("Open a Simple Layout project")

                Button {
                    saveProject()
                } label: {
                    Label("Save Project", systemImage: "tray.and.arrow.down")
                }
                .labelStyle(.iconOnly)
                .keyboardShortcut("s", modifiers: [.command])
                .help("Save this layout as a project")
            }

            ToolbarItemGroup {
//                Button {
//                    clearImages()
//                } label: {
//                    Label("Clear", systemImage: "trash")
//                }
//                .labelStyle(.iconOnly)
//                .disabled(!canClearImages)
//                .help("Clear selected images")

                Button {
                    previewPDF()
                } label: {
                    Label(isGeneratingPreview ? "Previewing" : "Preview", systemImage: "eye")
                }
                .labelStyle(.iconOnly)
                .keyboardShortcut("y", modifiers: [.command])
                .disabled(!canGeneratePDF)
                .help("Preview PDF with Quick Look (Command-Y)")

                Button {
                    exportPDF()
                } label: {
                    Label(isExporting ? "Exporting" : "Export", systemImage: "square.and.arrow.down")
                }
                .labelStyle(.iconOnly)
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(!canExportPDF)
                .help("Export PDF (Shift-Command-E)")
            }

            ToolbarItem {
                Button {
                    isInspectorPresented.toggle()
                } label: {
                    Label("Inspector", systemImage: "sidebar.right")
                }
                .labelStyle(.iconOnly)
                .help(isInspectorPresented ? "Hide inspector" : "Show inspector")
            }
        }
        .alert(item: $alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .fileImporter(
            isPresented: $isPresentingProjectImporter,
            allowedContentTypes: [.simpleLayoutProject, .json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let projectURL = urls.first else { return }
                openSelectedProject(at: projectURL)
            case .failure(let error):
                alert = AppAlert(
                    title: "Open Project Failed",
                    message: error.localizedDescription
                )
            }
        }
        .sheet(item: $noteEditor) { editor in
            ImageNoteEditorSheet(
                initialNote: editor.initialNote,
                save: { note in
                    updateNote(note, at: editor.slotIndex)
                    noteEditor = nil
                },
                remove: {
                    updateNote("", at: editor.slotIndex)
                    noteEditor = nil
                },
                cancel: {
                    noteEditor = nil
                }
            )
        }
        .sheet(item: $cropEditor) { editor in
            ImageCropEditorSheet(
                image: editor.image,
                imageScaleMode: imageScaleMode,
                containerAspectRatio: editor.containerAspectRatio,
                initialAdjustment: editor.image.cropAdjustment,
                save: { adjustment in
                    updateCropAdjustment(adjustment, at: editor.slotIndex)
                    cropEditor = nil
                },
                cancel: {
                    cropEditor = nil
                }
            )
        }
        .overlay {
            if aboutController.isPresented {
                AboutOverlayView(isPresented: $aboutController.isPresented)
            }
        }
        .overlay {
            if let update = updateCenter.availableUpdate {
                UpdateAvailableOverlayView(
                    update: update,
                    onLater: { updateCenter.dismissAvailableUpdate() },
                    onDownload: { updateCenter.openAvailableUpdateDownloadPage() }
                )
            }
        }
        .overlay {
            if isShowingPDFProgress, let pdfGenerationProgress {
                PDFProgressOverlay(
                    title: pdfProgressTitle,
                    progress: pdfGenerationProgress,
                    cancel: cancelPDFGeneration
                )
            }
        }
        .overlay {
            if !imageAccessIssues.isEmpty {
                ImageAccessRecoveryOverlay(
                    issues: imageAccessIssues,
                    locate: { locateImageAccess(for: $0.slotIndex) },
                    findInFolder: { findImageAccessInFolder(for: imageAccessIssues.map(\.slotIndex)) },
                    retry: refreshImageAccessIssues,
                    ignore: { imageAccessIssues = [] }
                )
            }
        }
        .background {
            WindowDocumentStateView(
                isDocumentEdited: isDocumentDirty,
                requestClose: requestWindowClose
            )
        }
        .background {
            WindowHostReader(window: $hostWindow)
        }
        .onChange(of: hostWindow?.isVisible ?? false) { _, _ in
            openPendingProjectURLIfNeeded()
        }
        .onAppear {
            UserDefaults.standard.removeObject(forKey: "headerText")
            markCurrentProjectSavedIfNeeded()
            openPendingProjectURLIfNeeded()
        }
        .onOpenURL { url in
            projectOpenCoordinator.queueExternalProjectURLs([url])
        }
        .onReceive(projectOpenCoordinator.$pendingRequestID) { _ in
            openPendingProjectURLIfNeeded()
        }
        .focusedSceneValue(\.layoutUndoCommand, layoutUndoCommand)
        .focusedSceneValue(
            \.layoutPrintCommand,
            LayoutPrintCommand(
                canPrint: canGeneratePDF,
                print: printPDF
            )
        )
        .focusedSceneValue(
            \.layoutFileCommand,
            LayoutFileCommand(
                canClearImages: canClearImages,
                canPreviewPDF: canGeneratePDF,
                canExportPDF: canExportPDF,
                openProject: openProject,
                saveProject: saveProject,
                saveProjectAs: saveProjectAs,
                importImages: addImages,
                clearImages: clearImages,
                previewPDF: previewPDF,
                exportPDF: exportPDF
            )
        )
        .focusedSceneValue(
            \.layoutPageCommand,
            LayoutPageCommand(
                canAddBlankPage: canAddBlankPage,
                canMovePageEarlier: canMovePageEarlier,
                canMovePageLater: canMovePageLater,
                canDeletePage: canDeletePage,
                canDeleteAllPages: canDeleteAllPages,
                addBlankPage: addBlankPageAfterCurrentPage,
                movePageEarlier: moveCurrentPageEarlier,
                movePageLater: moveCurrentPageLater,
                deletePage: removeCurrentPage,
                deleteAllPages: deleteAllPages
            )
        )
    }

    private var settingsView: some View {
        PreviewColumn(
            gridDimensions: gridDimensions,
            pageSize: currentPageSize,
            orientation: orientation,
            cellSpacing: CGFloat(imageTilePadding),
            pageMargin: CGFloat(pageMargin),
            imageScaleMode: imageScaleMode,
            imageSlots: previewPageImageSlots,
            allImageSlots: visibleImageSlots,
            arrangementMode: arrangementModeBinding,
            activePageIndex: activePreviewPageIndex,
            pageCount: pageCount,
            showsPageNumber: showsPageNumbers,
            pageNumberPlacement: pageNumberPlacement,
            header: headerSettings,
            note: noteSettings,
            showsImageFilenames: showsImageFilenamesInPreview,
            imageCount: placedImageCount,
            pageStartIndex: activePreviewPageStartIndex,
            placeImage: placeImage,
            importDroppedImages: importDroppedImages,
            removeImage: removeImage,
            editNote: editNote,
            editCrop: editCrop,
            rotateImage: rotateImage,
            previewPage: previewActivePagePDF,
            addBlankPage: addBlankPageAfterCurrentPage,
            removePage: removeCurrentPage,
            movePageEarlier: moveCurrentPageEarlier,
            movePageLater: moveCurrentPageLater,
            previousPage: {
                previewPageIndex = max(activePreviewPageIndex - 1, 0)
            },
            nextPage: {
                previewPageIndex = min(activePreviewPageIndex + 1, max(pageCount - 1, 0))
            },
            selectPage: { pageIndex in
                previewPageIndex = min(max(pageIndex, 0), max(pageCount - 1, 0))
            }
        )
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var inspectorView: some View {
        InspectorColumn(
            selectedGrid: $selectedGrid,
            customColumns: $customColumns,
            customRows: $customRows,
            imageTilePadding: $imageTilePadding,
            pageMargin: $pageMargin,
            imageScaleMode: $imageScaleMode,
            showsImageFilenamesInPreview: $showsImageFilenamesInPreview,
            selectedPageSize: $selectedPageSize,
            customPageWidth: $customPageWidth,
            customPageHeight: $customPageHeight,
            orientation: $orientation,
            showsPageNumbers: $showsPageNumbers,
            pageNumberPlacement: $pageNumberPlacement,
            pdfCompression: $pdfCompression,
            headerText: $headerText,
            headerFontFamily: $headerFontFamily,
            headerFontWeight: $headerFontWeight,
            headerFontSize: $headerFontSize,
            headerAlignment: $headerAlignment,
            showsHeaderRule: $showsHeaderRule,
            noteFontFamily: $noteFontFamily,
            noteFontWeight: $noteFontWeight,
            noteFontSize: $noteFontSize,
            noteAlignment: $noteAlignment,
            notePlacement: $notePlacement,
            noteTemplatePreset: $noteTemplatePreset,
            customNoteTemplatePattern: $customNoteTemplatePattern,
            canApplyNoteTemplate: placedImageCount > 0,
            pageSizeDescription: pageSizeDescription,
            applyNoteTemplate: applyNoteTemplate,
            clearNotes: clearImageNotes
        )
    }

    private func formattedInches(_ value: CGFloat) -> String {
        let roundedHundredths = Int((Double(value) * 100).rounded())
        let whole = roundedHundredths / 100
        let fractional = abs(roundedHundredths % 100)

        if fractional == 0 {
            return "\(whole)"
        }

        if fractional.isMultiple(of: 10) {
            return "\(whole).\(fractional / 10)"
        }

        return "\(whole).\(fractional < 10 ? "0" : "")\(fractional)"
    }

    private func addImages() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.prompt = "Add"

        guard panel.runModal() == .OK else { return }

        let newImages = sortedImageImportURLs(panel.urls).map { ImageFile(url: $0) }
        guard !newImages.isEmpty else { return }

        addImportedImages(newImages, destination: nil, placesWhenLibraryHasImages: false)
    }

    private func sortedImageImportURLs(_ urls: [URL]) -> [URL] {
        urls.sorted { lhs, rhs in
            let nameComparison = lhs.lastPathComponent.localizedStandardCompare(rhs.lastPathComponent)
            if nameComparison != .orderedSame {
                return nameComparison == .orderedAscending
            }

            return lhs.standardizedFileURL.path.localizedStandardCompare(rhs.standardizedFileURL.path) == .orderedAscending
        }
    }

    private func importDroppedImages(_ urls: [URL], destination: Int?) {
        let imageURLs = supportedImageImportURLs(from: urls)
        guard !imageURLs.isEmpty else { return }

        let newImages = imageURLs.map { ImageFile(url: $0) }
        addImportedImages(newImages, destination: destination, placesWhenLibraryHasImages: true)
    }

    private func supportedImageImportURLs(from urls: [URL]) -> [URL] {
        sortedImageImportURLs(urls)
            .map(\.standardizedFileURL)
            .filter(isSupportedImageImportURL)
    }

    private func isSupportedImageImportURL(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }

        if let type = UTType(filenameExtension: url.pathExtension), type.conforms(to: .image) {
            return true
        }

        return NSImage(contentsOf: url) != nil
    }

    private func addImportedImages(
        _ newImages: [ImageFile],
        destination: Int?,
        placesWhenLibraryHasImages: Bool
    ) {
        guard !newImages.isEmpty else { return }

        performUndoableLayoutChange(newImages.count == 1 ? "Add Image" : "Add Images") {
            let shouldPlaceImportedImages = placesWhenLibraryHasImages
                || destination != nil
                || (placedImageCount == 0 && imageLibrary.isEmpty)

            appendImagesToLibrary(newImages)

            if placedImageCount == 0 {
                minimumVisibleSlotCount = 0
            }

            if shouldPlaceImportedImages {
                placeImportedImages(newImages, destination: destination)
            }

            previewPageIndex = activePreviewPageIndex
        }
    }

    private func placeImportedImages(_ images: [ImageFile], destination: Int?) {
        switch arrangementMode {
        case .auto:
            var packedImages = placedImages
            let insertionIndex = min(max(destination ?? packedImages.count, 0), packedImages.count)
            packedImages.insert(contentsOf: images, at: insertionIndex)
            imageSlots = packedImages.map { Optional.some($0) }
        case .free:
            if let destination {
                placeImportedImagesInFreeArrangement(images, startingAt: destination)
            } else {
                images.forEach(placeNewImageInNextAvailableSlot)
            }
        }
    }

    private func placeImportedImagesInFreeArrangement(_ images: [ImageFile], startingAt destination: Int) {
        var insertionIndex = max(destination, 0)

        for image in images {
            ensureSlotExists(insertionIndex)

            if imageSlots[insertionIndex] == nil {
                imageSlots[insertionIndex] = image
            } else {
                imageSlots.insert(image, at: insertionIndex)
            }

            insertionIndex += 1
        }

        minimumVisibleSlotCount = max(minimumVisibleSlotCount, imageSlots.count)
    }

    private func clearImages() {
        performUndoableLayoutChange("Clear Images") {
            imageSlots.removeAll()
            imageLibrary.removeAll()
            minimumVisibleSlotCount = 0
            previewPageIndex = 0
        }
    }

    private func addBlankPageAfterCurrentPage() {
        let capacity = gridDimensions.capacity
        guard capacity > 0, placedImageCount > 0 else { return }

        let insertedPageIndex = activePreviewPageIndex + 1
        let insertionIndex = insertedPageIndex * capacity

        performUndoableLayoutChange("Add Blank Page") {
            if arrangementMode == .auto {
                arrangementMode = .free
                compactImageSlots()
            }

            ensureSlotExists(insertionIndex - 1)
            imageSlots.insert(
                contentsOf: Array(repeating: nil, count: capacity),
                at: insertionIndex
            )
            minimumVisibleSlotCount = max(
                minimumVisibleSlotCount,
                imageSlots.count,
                insertionIndex + capacity
            )
            previewPageIndex = insertedPageIndex
        }
    }

    private func removeCurrentPage() {
        let capacity = gridDimensions.capacity
        guard capacity > 0, pageCount > 0 else { return }

        let removedPageIndex = activePreviewPageIndex
        let removalStartIndex = removedPageIndex * capacity

        performUndoableLayoutChange("Remove Page") {
            prepareSlotsForPageEditing(capacity: capacity)
            guard imageSlots.indices.contains(removalStartIndex) else { return }

            let removalEndIndex = min(removalStartIndex + capacity, imageSlots.count)
            imageSlots.removeSubrange(removalStartIndex..<removalEndIndex)

            let visibleSlotCountAfterRemoval = imageSlots.count
            trimTrailingEmptySlots()
            minimumVisibleSlotCount = placedImageCount == 0 ? 0 : visibleSlotCountAfterRemoval
            previewPageIndex = min(removedPageIndex, max(pageCount - 1, 0))
        }
    }

    private func deleteAllPages() {
        guard canDeleteAllPages else { return }

        performUndoableLayoutChange("Delete All Pages") {
            imageSlots.removeAll()
            minimumVisibleSlotCount = 0
            previewPageIndex = 0
            noteEditor = nil
            cropEditor = nil
        }
    }

    private func moveCurrentPageEarlier() {
        moveCurrentPage(to: activePreviewPageIndex - 1)
    }

    private func moveCurrentPageLater() {
        moveCurrentPage(to: activePreviewPageIndex + 1)
    }

    private func moveCurrentPage(to destinationPageIndex: Int) {
        let capacity = gridDimensions.capacity
        let sourcePageIndex = activePreviewPageIndex
        guard
            capacity > 0,
            pageCount > 1,
            destinationPageIndex >= 0,
            destinationPageIndex < pageCount,
            destinationPageIndex != sourcePageIndex
        else { return }

        performUndoableLayoutChange(destinationPageIndex < sourcePageIndex ? "Move Page Earlier" : "Move Page Later") {
            prepareSlotsForPageEditing(capacity: capacity)

            let sourceStartIndex = sourcePageIndex * capacity
            let destinationStartIndex = destinationPageIndex * capacity
            guard
                sourceStartIndex + capacity <= imageSlots.count,
                destinationStartIndex + capacity <= imageSlots.count
            else { return }

            let sourceRange = sourceStartIndex..<(sourceStartIndex + capacity)
            let destinationRange = destinationStartIndex..<(destinationStartIndex + capacity)
            let sourcePage = Array(imageSlots[sourceRange])
            let destinationPage = Array(imageSlots[destinationRange])

            imageSlots.replaceSubrange(sourceRange, with: destinationPage)
            imageSlots.replaceSubrange(destinationRange, with: sourcePage)
            minimumVisibleSlotCount = max(minimumVisibleSlotCount, imageSlots.count)
            previewPageIndex = destinationPageIndex
        }
    }

    private func moveImage(from source: Int, to destination: Int) {
        moveImage(at: source, to: destination)
    }

    private func canMoveImageUp(from slotIndex: Int) -> Bool {
        switch arrangementMode {
        case .auto:
            return slotIndex > 0
        case .free:
            return slotIndex > 0
        }
    }

    private func canMoveImageDown(from slotIndex: Int) -> Bool {
        switch arrangementMode {
        case .auto:
            return slotIndex < placedImageCount - 1
        case .free:
            let maxVisibleSlotIndex = max(pageCount * gridDimensions.capacity - 1, 0)
            return slotIndex < maxVisibleSlotIndex
        }
    }

    private func placeImage(_ payload: ImageDragPayload, at destination: Int) {
        switch payload.operation {
        case .move:
            moveImage(id: payload.imageID, to: destination)
        case .copy:
            copyImage(id: payload.imageID, to: destination)
        }
    }

    private func moveImage(id: ImageFile.ID, to destination: Int) {
        guard let source = imageSlots.firstIndex(where: { $0?.id == id }) else { return }

        moveImage(at: source, to: destination)
    }

    private func moveImage(at source: Int, to destination: Int) {
        performUndoableLayoutChange("Move Image") {
            switch arrangementMode {
            case .auto:
                moveAutoArrangedImage(at: source, to: destination)
            case .free:
                moveFreeArrangedImage(at: source, to: destination)
            }
        }
    }

    private func moveAutoArrangedImage(at source: Int, to destination: Int) {
        var packedImages = placedImages
        guard packedImages.indices.contains(source), !packedImages.isEmpty else { return }

        let safeDestination = min(max(destination, 0), packedImages.count - 1)
        guard source != safeDestination else { return }

        let image = packedImages.remove(at: source)
        packedImages.insert(image, at: safeDestination)
        imageSlots = packedImages.map { Optional.some($0) }
        previewPageIndex = activePreviewPageIndex
    }

    private func moveFreeArrangedImage(at source: Int, to destination: Int) {
        guard destination >= 0, imageSlots.indices.contains(source), let image = imageSlots[source] else { return }

        ensureSlotExists(destination)
        guard source != destination else { return }

        if let destinationImage = imageSlots[destination] {
            imageSlots[source] = destinationImage
        } else {
            imageSlots[source] = nil
        }
        imageSlots[destination] = image
        trimTrailingEmptySlots()
        previewPageIndex = activePreviewPageIndex
    }

    private func copyImage(id: ImageFile.ID, to destination: Int) {
        guard let image = imageForDragPayload(id: id) else { return }

        performUndoableLayoutChange("Duplicate Image") {
            switch arrangementMode {
            case .auto:
                copyAutoArrangedImage(image, to: destination)
            case .free:
                copyFreeArrangedImage(image, to: destination)
            }
        }
    }

    private func imageForDragPayload(id: ImageFile.ID) -> ImageFile? {
        imageSlots.compactMap(\.self).first { $0.id == id }
            ?? imageLibrary.first { $0.id == id }
    }

    private func copyAutoArrangedImage(_ image: ImageFile, to destination: Int) {
        var packedImages = placedImages
        let safeDestination = min(max(destination, 0), packedImages.count)
        packedImages.insert(
            ImageFile(
                url: image.url,
                note: image.note,
                rotationDegrees: image.rotationDegrees,
                cropAdjustment: image.cropAdjustment
            ),
            at: safeDestination
        )
        imageSlots = packedImages.map { Optional.some($0) }
        previewPageIndex = activePreviewPageIndex
    }

    private func copyFreeArrangedImage(_ image: ImageFile, to destination: Int) {
        guard destination >= 0 else { return }

        ensureSlotExists(destination)
        let copiedImage = ImageFile(
            url: image.url,
            note: image.note,
            rotationDegrees: image.rotationDegrees,
            cropAdjustment: image.cropAdjustment
        )
        if imageSlots[destination] == nil {
            imageSlots[destination] = copiedImage
        } else {
            imageSlots.insert(copiedImage, at: destination)
        }
        previewPageIndex = activePreviewPageIndex
    }

    private func editNote(at index: Int) {
        guard imageSlots.indices.contains(index), let image = imageSlots[index] else { return }

        noteEditor = ImageNoteEditorState(slotIndex: index, initialNote: image.note)
    }

    private func updateNote(_ note: String, at index: Int) {
        guard imageSlots.indices.contains(index), var image = imageSlots[index] else { return }

        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        performUndoableLayoutChange(trimmedNote.isEmpty ? "Remove Note" : "Edit Note") {
            image.note = trimmedNote
            imageSlots[index] = image
        }
    }

    private func editCrop(at index: Int) {
        guard imageSlots.indices.contains(index), let image = imageSlots[index] else { return }

        cropEditor = ImageCropEditorState(
            slotIndex: index,
            image: image,
            containerAspectRatio: cropEditorAspectRatio()
        )
    }

    private func updateCropAdjustment(_ adjustment: ImageCropAdjustment, at index: Int) {
        guard imageSlots.indices.contains(index), var image = imageSlots[index] else { return }

        performUndoableLayoutChange(adjustment.isDefault ? "Reset Crop" : "Adjust Crop") {
            image.cropAdjustment = adjustment
            imageSlots[index] = image
        }
    }

    private func cropEditorAspectRatio() -> CGFloat {
        let columns = max(gridDimensions.columns, 1)
        let rows = max(gridDimensions.rows, 1)
        let availableWidth = max(currentPageSize.width - CGFloat(pageMargin) * 2, 1)
        let availableHeight = max(currentPageSize.height - CGFloat(pageMargin) * 2, 1)
        let horizontalSpacing = CGFloat(columns - 1) * CGFloat(imageTilePadding)
        let verticalSpacing = CGFloat(rows - 1) * CGFloat(imageTilePadding)
        let cellWidth = max((availableWidth - horizontalSpacing) / CGFloat(columns), 1)
        let cellHeight = max((availableHeight - verticalSpacing) / CGFloat(rows), 1)

        return max(cellWidth / cellHeight, 0.2)
    }

    private func applyNoteTemplate() {
        let pattern = activeNoteTemplatePattern
        guard !pattern.isEmpty else { return }

        performUndoableLayoutChange("Apply Note Template") {
            var imageNumber = 1

            for slotIndex in imageSlots.indices {
                guard var image = imageSlots[slotIndex] else { continue }

                image.note = noteTemplateText(
                    pattern: pattern,
                    imageNumber: imageNumber,
                    slotIndex: slotIndex
                )
                imageSlots[slotIndex] = image
                imageNumber += 1
            }

        }
    }

    private func clearImageNotes() {
        performUndoableLayoutChange("Clear Notes") {
            for slotIndex in imageSlots.indices {
                guard var image = imageSlots[slotIndex], image.hasNote else { continue }

                image.note = ""
                imageSlots[slotIndex] = image
            }
        }
    }

    private var activeNoteTemplatePattern: String {
        let pattern = noteTemplatePreset == .custom
            ? customNoteTemplatePattern
            : noteTemplatePreset.pattern

        return pattern.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func noteTemplateText(
        pattern: String,
        imageNumber: Int,
        slotIndex: Int
    ) -> String {
        let capacity = max(gridDimensions.capacity, 1)
        let columns = max(gridDimensions.columns, 1)
        let pageSlotIndex = slotIndex % capacity
        let pageNumber = (slotIndex / capacity) + 1
        let slotNumber = pageSlotIndex + 1
        let rowNumber = (pageSlotIndex / columns) + 1
        let columnNumber = (pageSlotIndex % columns) + 1

        return pattern
            .replacingOccurrences(of: "{n}", with: "\(imageNumber)")
            .replacingOccurrences(of: "{A}", with: alphabeticLabel(for: imageNumber, uppercase: true))
            .replacingOccurrences(of: "{a}", with: alphabeticLabel(for: imageNumber, uppercase: false))
            .replacingOccurrences(of: "{page}", with: "\(pageNumber)")
            .replacingOccurrences(of: "{slot}", with: "\(slotNumber)")
            .replacingOccurrences(of: "{row}", with: "\(rowNumber)")
            .replacingOccurrences(of: "{col}", with: "\(columnNumber)")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func alphabeticLabel(for number: Int, uppercase: Bool) -> String {
        guard number > 0 else { return "" }

        var value = number
        var scalars: [UnicodeScalar] = []
        let base = uppercase ? 65 : 97

        while value > 0 {
            value -= 1
            guard let scalar = UnicodeScalar(base + (value % 26)) else { break }
            scalars.insert(scalar, at: 0)
            value /= 26
        }

        return String(String.UnicodeScalarView(scalars))
    }

    private func rotateImage(at index: Int) {
        guard imageSlots.indices.contains(index), var image = imageSlots[index] else { return }

        performUndoableLayoutChange("Rotate Image") {
            image.rotationDegrees = (image.normalizedRotationDegrees + 90) % 360
            imageSlots[index] = image
        }
    }

    private func rotateLibraryImage(id: ImageFile.ID) {
        guard let index = imageLibrary.firstIndex(where: { $0.id == id }) else { return }

        performUndoableLayoutChange("Rotate Image") {
            imageLibrary[index].rotationDegrees = (imageLibrary[index].normalizedRotationDegrees + 90) % 360
        }
    }

    private func removeImage(at index: Int) {
        guard imageSlots.indices.contains(index), imageSlots[index] != nil else { return }

        performUndoableLayoutChange("Remove Image") {
            switch arrangementMode {
            case .auto:
                imageSlots.remove(at: index)
                compactImageSlots()
            case .free:
                imageSlots[index] = nil
                trimTrailingEmptySlots()
            }
            if placedImageCount == 0 {
                minimumVisibleSlotCount = 0
            }
            previewPageIndex = activePreviewPageIndex
        }
    }

    private func removeLibraryImage(id: ImageFile.ID) {
        guard let index = imageLibrary.firstIndex(where: { $0.id == id }) else { return }

        performUndoableLayoutChange("Remove Photo") {
            imageLibrary.remove(at: index)
        }
    }

    private func setArrangementMode(_ newMode: ImageArrangementMode) {
        performUndoableLayoutChange("Change Arrangement") {
            arrangementMode = newMode

            switch newMode {
            case .auto:
                compactImageSlots()
            case .free:
                trimTrailingEmptySlots()
            }
            previewPageIndex = activePreviewPageIndex
        }
    }

    private func autoArrangeSidebarImages() {
        let sidebarImages = imageLibraryForDisplay
        guard !sidebarImages.isEmpty else { return }

        performUndoableLayoutChange("Auto Arrange") {
            var arrangedImages = visibleImageSlots.compactMap(\.self)
            var arrangedKeys = Set(arrangedImages.map { imageLibraryKey(for: $0.url) })

            for image in sidebarImages {
                guard arrangedKeys.insert(imageLibraryKey(for: image.url)).inserted else { continue }
                arrangedImages.append(image)
            }

            arrangementMode = .auto
            imageSlots = arrangedImages.map { Optional.some($0) }
            minimumVisibleSlotCount = 0
            previewPageIndex = min(activePreviewPageIndex, max(pageCount - 1, 0))
        }
    }

    private func placeNewImageInNextAvailableSlot(_ image: ImageFile) {
        if let availableIndex = imageSlots.firstIndex(where: { $0 == nil }) {
            imageSlots[availableIndex] = image
        } else {
            imageSlots.append(image)
        }
    }

    private func appendImagesToLibrary(_ images: [ImageFile]) {
        var existingKeys = Set(imageLibrary.map { imageLibraryKey(for: $0.url) })

        for image in images {
            guard existingKeys.insert(imageLibraryKey(for: image.url)).inserted else { continue }
            imageLibrary.append(
                ImageFile(
                    url: image.url,
                    rotationDegrees: image.rotationDegrees,
                    cropAdjustment: image.cropAdjustment
                )
            )
        }
    }

    private func imageLibraryIncludingPlacedImages() -> [ImageFile] {
        var images = imageLibrary
        var existingKeys = Set(images.map { imageLibraryKey(for: $0.url) })

        for image in placedImages {
            guard existingKeys.insert(imageLibraryKey(for: image.url)).inserted else { continue }
            images.append(
                ImageFile(
                    url: image.url,
                    rotationDegrees: image.rotationDegrees,
                    cropAdjustment: image.cropAdjustment
                )
            )
        }

        return images
    }

    private func syncImageLibraryWithPlacedImages() {
        imageLibrary = imageLibraryIncludingPlacedImages()
    }

    private func imageLibraryKey(for url: URL) -> String {
        url.standardizedFileURL.path
    }

    private func placementSummary(for slotIndices: [Int]) -> String {
        guard let firstSlotIndex = slotIndices.first else {
            return "Unused"
        }

        let capacity = max(gridDimensions.capacity, 1)
        let pageNumber = (firstSlotIndex / capacity) + 1
        let slotNumber = (firstSlotIndex % capacity) + 1

        guard slotIndices.count > 1 else {
            return "Page \(pageNumber), Slot \(slotNumber)"
        }

        return "\(slotIndices.count)x used, first on page \(pageNumber)"
    }

    private func prepareSlotsForPageEditing(capacity: Int) {
        if arrangementMode == .auto {
            arrangementMode = .free
        }

        imageSlots = visibleImageSlots
        let requiredSlotCount = max(pageCount, 1) * capacity
        if imageSlots.count < requiredSlotCount {
            imageSlots.append(contentsOf: Array(repeating: nil, count: requiredSlotCount - imageSlots.count))
        }
        minimumVisibleSlotCount = max(minimumVisibleSlotCount, imageSlots.count)
    }

    private func compactImageSlots() {
        imageSlots = placedImages.map { Optional.some($0) }
        minimumVisibleSlotCount = 0
    }

    private func trimTrailingEmptySlots() {
        imageSlots = trimmedImageSlots(imageSlots)
    }

    private func trimmedImageSlots(_ slots: [ImageFile?]) -> [ImageFile?] {
        var trimmedSlots = slots
        while let last = trimmedSlots.last, last == nil {
            trimmedSlots.removeLast()
        }
        return trimmedSlots
    }

    private func ensureSlotExists(_ index: Int) {
        guard index >= 0, imageSlots.count <= index else { return }

        imageSlots.append(contentsOf: Array(repeating: nil, count: index - imageSlots.count + 1))
    }

    private func openProject() {
        isPresentingProjectImporter = true
    }

    private func openPendingProjectURLIfNeeded() {
        guard canConsumePendingProjectURL else {
            schedulePendingProjectOpenRetryIfNeeded()
            return
        }

        guard let projectURL = projectOpenCoordinator.consumeNextProjectURL(
            for: hostWindow,
            isDocumentDirty: isDocumentDirty
        ) else {
            schedulePendingProjectOpenRetryIfNeeded()
            return
        }
        pendingProjectOpenRetryTask?.cancel()
        pendingProjectOpenRetryTask = nil
        openProject(at: projectURL)
    }

    private var canConsumePendingProjectURL: Bool {
        guard let hostWindow else { return false }

        return hostWindow.canBecomeMain
            && !hostWindow.isSheet
            && !(hostWindow is NSPanel)
            && (hostWindow.isVisible || hostWindow.isMiniaturized)
    }

    private func schedulePendingProjectOpenRetryIfNeeded() {
        guard projectOpenCoordinator.hasPendingProjectURLs() else { return }
        guard pendingProjectOpenRetryTask == nil else { return }

        pendingProjectOpenRetryTask = Task { @MainActor in
            defer {
                pendingProjectOpenRetryTask = nil
            }

            let delays: [Duration] = [
                .milliseconds(50),
                .milliseconds(150),
                .milliseconds(300),
                .milliseconds(600)
            ]

            for delay in delays {
                do {
                    try await Task.sleep(for: delay)
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                openPendingProjectURLIfNeeded()

                if !projectOpenCoordinator.hasPendingProjectURLs() {
                    return
                }
            }
        }
    }

    private func openProject(at url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let project = try LayoutProjectDocument.project(from: data)
            applyProject(project)
            clearLayoutHistory()
            currentProjectURL = url
            markCurrentProjectSaved()
            updateProjectDisplayName(from: url)
            warnAboutInaccessibleImagesIfNeeded()
        } catch {
            alert = AppAlert(
                title: "Open Project Failed",
                message: error.localizedDescription
            )
        }
    }

    private func openSelectedProject(at url: URL) {
        guard isDocumentDirty else {
            openProject(at: url)
            return
        }

        projectOpenCoordinator.queueProjectURLs(
            [url],
            presentation: .newWindow(excludingWindowNumbers: Set([hostWindow?.windowNumber].compactMap(\.self)))
        )
    }

    private func saveProject() {
        saveProject(afterSave: nil, afterCancel: nil)
    }

    private func saveProjectAs() {
        saveProjectAs(afterSave: nil, afterCancel: nil)
    }

    private func saveProject(
        afterSave: (@MainActor () -> Void)?,
        afterCancel: (@MainActor () -> Void)? = nil
    ) {
        guard let currentProjectURL else {
            saveProjectAs(afterSave: afterSave, afterCancel: afterCancel)
            return
        }

        let project = currentLayoutProject
        writeProject(
            project,
            to: currentProjectURL,
            afterSave: afterSave,
            afterCancel: afterCancel
        )
    }

    private func saveProjectAs(
        afterSave: (@MainActor () -> Void)?,
        afterCancel: (@MainActor () -> Void)? = nil
    ) {
        let project = currentLayoutProject
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.simpleLayoutProject]
        if #available(macOS 15.0, *) {
            panel.currentContentType = .simpleLayoutProject
        }
        panel.directoryURL = currentProjectURL?.deletingLastPathComponent()
        panel.nameFieldStringValue = currentProjectURL?.lastPathComponent ?? "Simple Layout Project.simplelayout"
        panel.nameFieldLabel = "Save As:"
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.allowsOtherFileTypes = false
        panel.prompt = "Save As"

        configureModernSavePanel(panel)

        isPresentingProjectSavePanel = true

        let handleResponse: (NSApplication.ModalResponse) -> Void = { response in
            isPresentingProjectSavePanel = false
            guard response == .OK, let url = panel.url else {
                Task { @MainActor in
                    afterCancel?()
                }
                return
            }

            writeProject(
                project,
                to: url,
                afterSave: afterSave,
                afterCancel: afterCancel
            )
        }

        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: handleResponse)
        } else {
            let response = panel.runModal()
            handleResponse(response)
        }
    }

    private func writeProject(
        _ project: LayoutProject,
        to url: URL,
        afterSave: (@MainActor () -> Void)?,
        afterCancel: (@MainActor () -> Void)?
    ) {
        do {
            let data = try LayoutProjectDocument.data(from: project)
            try data.write(to: url, options: .atomic)
            currentProjectURL = url
            markProjectSaved(data)
            updateProjectDisplayName(from: url)
            Task { @MainActor in
                afterSave?()
            }
        } catch {
            alert = AppAlert(
                title: "Save Project Failed",
                message: error.localizedDescription
            )
            Task { @MainActor in
                afterCancel?()
            }
        }
    }

    private func warnAboutInaccessibleImagesIfNeeded() {
        refreshImageAccessIssues()
    }

    private func refreshImageAccessIssues() {
        imageAccessIssues = currentImageAccessIssues()
    }

    private func validateImageFilesBeforeGeneration() -> Bool {
        refreshImageAccessIssues()
        return imageAccessIssues.isEmpty
    }

    private func currentImageAccessIssues() -> [ImageAccessIssue] {
        let capacity = max(gridDimensions.capacity, 1)

        return imageSlots.enumerated().compactMap { (index: Int, image: ImageFile?) -> ImageAccessIssue? in
            guard let image, let kind = imageAccessIssueKind(for: image.url) else { return nil }

            return ImageAccessIssue(
                slotIndex: index,
                fileName: image.url.lastPathComponent,
                path: image.url.path,
                pageNumber: (index / capacity) + 1,
                slotNumber: (index % capacity) + 1,
                kind: kind
            )
        }
    }

    private func imageAccessIssueKind(for url: URL) -> ImageAccessIssueKind? {
        var isDirectory: ObjCBool = false
        guard unsafe FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue else {
            return .missing
        }

        guard FileManager.default.isReadableFile(atPath: url.path) else {
            return .unreadable
        }

        guard let image = NSImage(contentsOf: url), image.size.width > 0, image.size.height > 0 else {
            return .unreadable
        }

        return nil
    }

    private func locateImageAccess(for slotIndex: Int) {
        guard !isPresentingImageReconnectPanel else { return }
        guard imageSlots.indices.contains(slotIndex), let image = imageSlots[slotIndex] else { return }

        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.prompt = "Locate"
        panel.message = "Choose the exact image for \(image.url.lastPathComponent)."

        isPresentingImageReconnectPanel = true

        let handleResponse: (NSApplication.ModalResponse) -> Void = { response in
            isPresentingImageReconnectPanel = false
            guard response == .OK, let selectedURL = panel.url else { return }

            _ = refreshImageAccess(at: slotIndex, using: selectedURL)

            warnAboutInaccessibleImagesIfNeeded()
        }

        if let window = hostWindow ?? NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: handleResponse)
        } else {
            let response = panel.runModal()
            handleResponse(response)
        }
    }

    private func findImageAccessInFolder(for slotIndices: [Int]) {
        guard !isPresentingImageReconnectPanel else { return }

        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.folder]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "Find"
        panel.message = "Choose a folder that contains the affected images. Simple Layout will reconnect matching filenames."

        isPresentingImageReconnectPanel = true

        let handleResponse: (NSApplication.ModalResponse) -> Void = { response in
            isPresentingImageReconnectPanel = false
            guard response == .OK, let folderURL = panel.url else { return }

            _ = refreshImageAccess(for: slotIndices, in: folderURL)

            warnAboutInaccessibleImagesIfNeeded()
        }

        if let window = hostWindow ?? NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: handleResponse)
        } else {
            let response = panel.runModal()
            handleResponse(response)
        }
    }

    private func refreshImageAccess(at slotIndex: Int, using selectedURL: URL) -> Bool {
        guard imageSlots.indices.contains(slotIndex), let image = imageSlots[slotIndex] else { return false }
        guard imageAccessIssueKind(for: selectedURL) == nil else { return false }

        imageSlots[slotIndex] = ImageFile(
            url: selectedURL,
            note: image.note,
            rotationDegrees: image.rotationDegrees,
            cropAdjustment: image.cropAdjustment
        )
        updateImageLibraryURL(from: image.url, to: selectedURL)
        return true
    }

    private func refreshImageAccess(for slotIndices: [Int], in folderURL: URL) -> Int {
        var refreshedCount = 0
        for slotIndex in slotIndices {
            guard imageSlots.indices.contains(slotIndex), let image = imageSlots[slotIndex] else { continue }
            guard let refreshedImage = refreshedImageAccess(for: image, in: folderURL) else { continue }

            imageSlots[slotIndex] = refreshedImage
            updateImageLibraryURL(from: image.url, to: refreshedImage.url)
            refreshedCount += 1
        }

        return refreshedCount
    }

    private func refreshedImageAccess(for image: ImageFile, in folderURL: URL) -> ImageFile? {
        for candidateURL in reconnectCandidateURLs(for: image.url, in: folderURL) {
            guard imageAccessIssueKind(for: candidateURL) == nil else { continue }

            return ImageFile(
                url: candidateURL,
                note: image.note,
                rotationDegrees: image.rotationDegrees,
                cropAdjustment: image.cropAdjustment
            )
        }

        return nil
    }

    private func updateImageLibraryURL(from oldURL: URL, to newURL: URL) {
        guard imageAccessIssueKind(for: newURL) == nil else { return }

        let oldKey = imageLibraryKey(for: oldURL)
        let newKey = imageLibraryKey(for: newURL)
        if let index = imageLibrary.firstIndex(where: { imageLibraryKey(for: $0.url) == oldKey }) {
            if let existingIndex = imageLibrary.firstIndex(where: { imageLibraryKey(for: $0.url) == newKey }),
               existingIndex != index {
                imageLibrary.remove(at: index)
                return
            }

            imageLibrary[index] = ImageFile(
                url: newURL,
                note: imageLibrary[index].note,
                rotationDegrees: imageLibrary[index].rotationDegrees,
                cropAdjustment: imageLibrary[index].cropAdjustment
            )
        } else {
            appendImagesToLibrary([ImageFile(url: newURL)])
        }
    }

    private func reconnectCandidateURLs(for originalURL: URL, in folderURL: URL) -> [URL] {
        var candidates: [URL] = [originalURL]
        let originalFilename = originalURL.lastPathComponent

        if originalURL.standardizedFileURL.path.hasPrefix(folderURL.standardizedFileURL.path) {
            candidates.append(originalURL)
        }
        candidates.append(folderURL.appendingPathComponent(originalFilename))
        candidates.append(contentsOf: imageURLs(named: originalFilename, in: folderURL))

        var seenPaths = Set<String>()
        return candidates.filter { url in
            seenPaths.insert(url.standardizedFileURL.path).inserted
        }
    }

    private func imageURLs(named filename: String, in folderURL: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var matches: [URL] = []
        for case let fileURL as URL in enumerator where fileURL.lastPathComponent == filename {
            matches.append(fileURL)
        }

        return matches
    }
    private func requestWindowClose(
        window: NSWindow,
        performClose: @escaping @MainActor () -> Void,
        cancelClose: @escaping @MainActor () -> Void
    ) {
        guard isDocumentDirty else {
            performClose()
            return
        }

        guard !isPresentingUnsavedCloseAlert else {
            cancelClose()
            return
        }
        isPresentingUnsavedCloseAlert = true

        let alert = NSAlert()
        alert.messageText = "Save Changes Before Closing?"
        alert.informativeText = "This layout has unsaved changes. Save the project before closing?"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Discard")
        alert.addButton(withTitle: "Cancel")
        if alert.buttons.indices.contains(1) {
            alert.buttons[1].hasDestructiveAction = true
        }

        alert.beginSheetModal(for: window) { response in
            isPresentingUnsavedCloseAlert = false

            switch response {
            case .alertFirstButtonReturn:
                saveProject(afterSave: performClose, afterCancel: cancelClose)
            case .alertSecondButtonReturn:
                performClose()
            default:
                cancelClose()
            }
        }
    }

    private func markCurrentProjectSavedIfNeeded() {
        guard savedProjectFingerprint == nil else { return }
        markCurrentProjectSaved()
    }

    private func markCurrentProjectSaved() {
        guard let currentProjectFingerprint else { return }
        markProjectSaved(currentProjectFingerprint)
    }

    private func markProjectSaved(_ fingerprint: Data) {
        savedProjectFingerprint = fingerprint
        savedProjectHasMeaningfulContent = hasMeaningfulProjectContent
    }

    private func updateProjectDisplayName(from url: URL) {
        let name = url.deletingPathExtension().lastPathComponent
            .trimmingCharacters(in: .whitespacesAndNewlines)
        projectDisplayName = name.isEmpty ? nil : name
    }

    private func applyProject(_ project: LayoutProject) {
        arrangementMode = project.arrangementMode
        selectedGrid = project.selectedGrid
        customColumns = project.customColumns
        customRows = project.customRows
        imageTilePadding = project.imageTilePadding
        pageMargin = project.pageMargin
        imageScaleMode = project.imageScaleMode
        selectedPageSize = project.selectedPageSize
        orientation = project.orientation
        customPageWidth = project.customPageWidth
        customPageHeight = project.customPageHeight
        showsPageNumbers = project.showsPageNumbers
        pageNumberPlacement = project.pageNumberPlacement
        pdfCompression = project.pdfCompression
        headerText = project.headerText
        headerFontFamily = project.headerFontFamily
        headerFontWeight = project.headerFontWeight
        headerFontSize = project.headerFontSize
        headerAlignment = project.headerAlignment
        showsHeaderRule = project.showsHeaderRule
        noteFontFamily = project.noteFontFamily
        noteFontWeight = project.noteFontWeight
        noteFontSize = project.noteFontSize
        noteAlignment = project.noteAlignment
        notePlacement = project.notePlacement
        noteTemplatePreset = project.noteTemplatePreset
        customNoteTemplatePattern = project.customNoteTemplatePattern
        imageLibrary = project.imageLibrary.map { slot in
            slot.imageFile()
        }
        imageSlots = project.imageSlots.map { slot in
            slot?.imageFile()
        }
        syncImageLibraryWithPlacedImages()

        if arrangementMode == .auto {
            compactImageSlots()
        } else {
            minimumVisibleSlotCount = imageSlots.count
            trimTrailingEmptySlots()
        }

        noteEditor = nil
        cropEditor = nil
        previewPageIndex = 0
    }

    private func performUndoableLayoutChange(_ actionName: String, _ change: () -> Void) {
        let previousSnapshot = currentHistorySnapshot
        change()

        guard currentHistorySnapshot != previousSnapshot else { return }

        pushUndoHistory(LayoutHistoryEntry(actionName: actionName, snapshot: previousSnapshot))
        redoHistory.removeAll()
    }

    private func undoLayoutChange() {
        guard let entry = undoHistory.popLast() else { return }

        pushRedoHistory(LayoutHistoryEntry(actionName: entry.actionName, snapshot: currentHistorySnapshot))
        applyHistorySnapshot(entry.snapshot)
    }

    private func redoLayoutChange() {
        guard let entry = redoHistory.popLast() else { return }

        pushUndoHistory(LayoutHistoryEntry(actionName: entry.actionName, snapshot: currentHistorySnapshot))
        applyHistorySnapshot(entry.snapshot)
    }

    private func pushUndoHistory(_ entry: LayoutHistoryEntry) {
        undoHistory.append(entry)
        if undoHistory.count > LayoutHistorySnapshot.maximumUndoSnapshots {
            undoHistory.removeFirst(undoHistory.count - LayoutHistorySnapshot.maximumUndoSnapshots)
        }
    }

    private func pushRedoHistory(_ entry: LayoutHistoryEntry) {
        redoHistory.append(entry)
        if redoHistory.count > LayoutHistorySnapshot.maximumUndoSnapshots {
            redoHistory.removeFirst(redoHistory.count - LayoutHistorySnapshot.maximumUndoSnapshots)
        }
    }

    private func applyHistorySnapshot(_ snapshot: LayoutHistorySnapshot) {
        arrangementMode = snapshot.arrangementMode
        imageSlots = snapshot.imageSlots
        imageLibrary = snapshot.imageLibrary
        minimumVisibleSlotCount = snapshot.minimumVisibleSlotCount
        previewPageIndex = min(snapshot.previewPageIndex, max(pageCount - 1, 0))
        noteEditor = nil
        cropEditor = nil
    }

    private func clearLayoutHistory() {
        undoHistory.removeAll()
        redoHistory.removeAll()
    }

    private func previewPDF() {
        guard canGeneratePDF else { return }
        guard validateImageFilesBeforeGeneration() else { return }

        startPDFPreview(
            imageSlots: exportImageSlots,
            settings: pdfExportSettings,
            filename: "Simple Layout Preview.pdf",
            progressTitle: "Preparing Preview"
        )
    }

    private func previewActivePagePDF() {
        guard canGeneratePDF else { return }
        guard validateImageFilesBeforeGeneration() else { return }

        let pageNumber = activePreviewPageIndex + 1
        let pageImageSlots = pdfImageSlots(from: previewPageImageSlots)
        guard pageImageSlots.contains(where: { $0 != nil }) else { return }

        startPDFPreview(
            imageSlots: pageImageSlots,
            settings: makePDFExportSettings(pageNumberStart: pageNumber),
            filename: "Simple Layout Page \(pageNumber) Preview.pdf",
            progressTitle: "Preparing Page Preview"
        )
    }

    private func pdfImageSlots(from imageSlots: [ImageFile?]) -> [PDFImageSlot?] {
        imageSlots.map { image in
            image.map {
                PDFImageSlot(
                    url: $0.url,
                    note: $0.note,
                    rotationDegrees: $0.rotationDegrees,
                    cropAdjustment: $0.cropAdjustment
                )
            }
        }
    }

    private func startPDFPreview(
        imageSlots: [PDFImageSlot?],
        settings: PDFExportSettings,
        filename: String,
        progressTitle: String
    ) {
        guard imageSlots.contains(where: { $0 != nil }) else { return }

        isGeneratingPreview = true

        let task = Task { @MainActor in
            defer { finishPDFProgress() }

            do {
                let outputURL = try quickLookPreviewURL(filename: filename)
                startPDFProgressDelay(title: progressTitle)

                for try await event in pdfGenerationEvents(
                    imageSlots: imageSlots,
                    settings: settings,
                    outputURL: outputURL,
                    includesOutputData: false
                ) {
                    try Task.checkCancellation()

                    switch event {
                    case .progress(let progress):
                        pdfGenerationProgress = progress
                    case .finished:
                        quickLookPreviewer.preview(url: outputURL)
                    }
                }
            } catch is CancellationError {
            } catch {
                alert = AppAlert(
                    title: "Preview Failed",
                    message: error.localizedDescription
                )
            }
        }

        pdfGenerationTask = task
    }

    private func printPDF() {
        guard canGeneratePDF else { return }
        guard validateImageFilesBeforeGeneration() else { return }

        isPrinting = true

        let imageSlots = exportImageSlots
        let settings = pdfExportSettings

        let task = Task { @MainActor in
            defer { finishPDFProgress() }

            do {
                let outputURL = try temporaryPrintURL()
                startPDFProgressDelay(title: "Preparing Print")

                for try await event in pdfGenerationEvents(
                    imageSlots: imageSlots,
                    settings: settings,
                    outputURL: outputURL,
                    includesOutputData: false
                ) {
                    try Task.checkCancellation()

                    switch event {
                    case .progress(let progress):
                        pdfGenerationProgress = progress
                    case .finished:
                        hidePDFProgressOverlay()
                        try pdfPrintController.print(url: outputURL)
                    }
                }
            } catch is CancellationError {
            } catch {
                alert = AppAlert(
                    title: "Print Failed",
                    message: error.localizedDescription
                )
            }
        }

        pdfGenerationTask = task
    }

    private func quickLookPreviewURL(filename: String) throws -> URL {
        let directoryURL = FileManager.default.temporaryDirectory.appendingPathComponent(
            "Simple Layout Quick Look",
            isDirectory: true
        )
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )

        let outputURL = directoryURL.appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: outputURL.path) {
            try FileManager.default.removeItem(at: outputURL)
        }

        return outputURL
    }

    private func temporaryPrintURL() throws -> URL {
        let directoryURL = FileManager.default.temporaryDirectory.appendingPathComponent(
            "Simple Layout Print",
            isDirectory: true
        )
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )

        let outputURL = directoryURL.appendingPathComponent("Simple Layout Print.pdf")
        if FileManager.default.fileExists(atPath: outputURL.path) {
            try FileManager.default.removeItem(at: outputURL)
        }

        return outputURL
    }

    private func exportPDF() {
        let exportStartTime = Date.timeIntervalSinceReferenceDate

        func elapsedMilliseconds() -> String {
            ((Date.timeIntervalSinceReferenceDate - exportStartTime) * 1000)
                .formatted(.number.precision(.fractionLength(2)))
        }

        let spacingDescription = imageTilePadding.formatted(.number.precision(.fractionLength(2)))
        let marginDescription = pageMargin.formatted(.number.precision(.fractionLength(2)))

        exportDebugLog(
            """
            Export requested; canExport=\(canExportPDF); images=\(placedImageCount); pages=\(pageCount); grid=\(gridDimensions.columns)x\(gridDimensions.rows); spacing=\(spacingDescription); margin=\(marginDescription); compression=\(pdfCompression.label); fit=\(imageScaleMode.label); isExporting=\(isExporting); isPreviewing=\(isGeneratingPreview); isPrinting=\(isPrinting); savePanelPresented=\(isPresentingPDFSavePanel)
            """
        )

        guard canExportPDF else {
            exportDebugLog("Export blocked by guard at \(elapsedMilliseconds()) ms")
            return
        }

        guard validateImageFilesBeforeGeneration() else {
            exportDebugLog("Export blocked by image file validation at \(elapsedMilliseconds()) ms")
            return
        }

        let imageSlots = exportImageSlots
        let settings = pdfExportSettings
        let filledSlots = imageSlots.reduce(0) { count, slot in slot == nil ? count : count + 1 }
        exportDebugLog("Export snapshot ready at \(elapsedMilliseconds()) ms; slots=\(imageSlots.count); filledSlots=\(filledSlots)")

        presentPDFSavePanel { destinationURL in
            exportDebugLog("Save panel returned at \(elapsedMilliseconds()) ms; selected=\(destinationURL?.path ?? "nil")")

            guard let destinationURL else {
                return
            }

            startPDFExport(
                to: destinationURL,
                imageSlots: imageSlots,
                settings: settings,
                exportStartTime: exportStartTime
            )
        }
    }

    private func presentPDFSavePanel(completion: @escaping (URL?) -> Void) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        if #available(macOS 15.0, *) {
            panel.currentContentType = .pdf
        }
        panel.nameFieldStringValue = "Simple Layout.pdf"
        panel.nameFieldLabel = "Export As:"
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.allowsOtherFileTypes = false
        panel.prompt = "Export"

        configureModernSavePanel(panel)

        isPresentingPDFSavePanel = true

        let handleResponse: (NSApplication.ModalResponse) -> Void = { response in
            isPresentingPDFSavePanel = false
            guard response == .OK, let url = panel.url else {
                exportDebugLog("Save panel cancelled")
                completion(nil)
                return
            }
            completion(url)
        }

        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: handleResponse)
        } else {
            let response = panel.runModal()
            handleResponse(response)
        }
    }

    private func configureModernSavePanel(_ panel: NSSavePanel) {
        panel.title = ""
        panel.message = ""
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.styleMask.insert(.fullSizeContentView)
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
    }

    private func startPDFExport(
        to destinationURL: URL,
        imageSlots: [PDFImageSlot?],
        settings: PDFExportSettings,
        exportStartTime: TimeInterval
    ) {
        func elapsedMilliseconds() -> String {
            ((Date.timeIntervalSinceReferenceDate - exportStartTime) * 1000)
                .formatted(.number.precision(.fractionLength(2)))
        }

        isExporting = true
        exportDebugLog("Export state set to active at \(elapsedMilliseconds()) ms")

        let task = Task { @MainActor in
            var lastLoggedProgressPercent = -1
            var didFinishExport = false

            do {
                startPDFProgressDelay(title: "Exporting PDF")
                exportDebugLog("Progress delay scheduled at \(elapsedMilliseconds()) ms")

                for try await event in pdfGenerationEvents(
                    imageSlots: imageSlots,
                    settings: settings,
                    outputURL: destinationURL,
                    includesOutputData: false
                ) {
                    try Task.checkCancellation()

                    switch event {
                    case .progress(let progress):
                        pdfGenerationProgress = progress
                        let progressPercent = Int((progress.fractionCompleted * 100).rounded())
                        if lastLoggedProgressPercent < 0
                            || progressPercent == 100
                            || progressPercent - lastLoggedProgressPercent >= 25 {
                            lastLoggedProgressPercent = progressPercent
                            exportDebugLog(
                                "Progress at \(elapsedMilliseconds()) ms: \(progress.completedImages)/\(progress.totalImages) images, \(progress.completedPages)/\(progress.totalPages) pages (\(progressPercent)%)"
                            )
                        }
                    case .finished(let data):
                        didFinishExport = true
                        exportDebugLog("PDF generation finished at \(elapsedMilliseconds()) ms; dataBytes=\(data?.count ?? 0)")
                    }
                }
            } catch is CancellationError {
                exportDebugLog("Export cancelled at \(elapsedMilliseconds()) ms")
                try? FileManager.default.removeItem(at: destinationURL)
                finishPDFProgress()
                return
            } catch {
                exportDebugLog("Export failed at \(elapsedMilliseconds()) ms: \(error.localizedDescription)")
                try? FileManager.default.removeItem(at: destinationURL)
                alert = AppAlert(
                    title: "Export Failed",
                    message: error.localizedDescription
                )
                finishPDFProgress()
                return
            }

            guard didFinishExport else {
                exportDebugLog("Export stream ended without a finished event at \(elapsedMilliseconds()) ms")
                finishPDFProgress()
                return
            }

            exportDebugLog("Cleaning up export progress at \(elapsedMilliseconds()) ms")
            finishPDFProgress()
            exportDebugLog("Export completed successfully at \(elapsedMilliseconds()) ms: \(destinationURL.path)")
        }

        pdfGenerationTask = task
        exportDebugLog("Export task stored at \(elapsedMilliseconds()) ms")
    }

    private func exportDebugLog(_ message: String) {
        print("[Export] \(message)")
    }

    private func pdfGenerationEvents(
        imageSlots: [PDFImageSlot?],
        settings: PDFExportSettings,
        outputURL: URL,
        includesOutputData: Bool
    ) -> AsyncThrowingStream<PDFGenerationEvent, Error> {
        AsyncThrowingStream { continuation in
            let worker = Task.detached(priority: .medium) {
                do {
                    try PDFLayoutGenerator.export(
                        imageSlots: imageSlots,
                        settings: settings,
                        outputURL: outputURL
                    ) { progress in
                        continuation.yield(.progress(progress))
                    }
                    try Task.checkCancellation()
                    let data = includesOutputData ? try Data(contentsOf: outputURL) : nil
                    continuation.yield(.finished(data))
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { @Sendable _ in
                worker.cancel()
            }
        }
    }

    private func startPDFProgressDelay(title: String) {
        pdfProgressTitle = title
        pdfProgressDelayTask?.cancel()
        isShowingPDFProgress = false
        pdfProgressDelayTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(650))
            guard !Task.isCancelled, isExporting || isGeneratingPreview || isPrinting else { return }
            isShowingPDFProgress = true
        }
    }

    private func hidePDFProgressOverlay() {
        pdfProgressDelayTask?.cancel()
        pdfProgressDelayTask = nil
        pdfGenerationProgress = nil
        isShowingPDFProgress = false
    }

    private func cancelPDFGeneration() {
        pdfGenerationTask?.cancel()
        isShowingPDFProgress = false
    }

    private func finishPDFProgress() {
        pdfProgressDelayTask?.cancel()
        pdfProgressDelayTask = nil
        pdfGenerationTask = nil
        pdfGenerationProgress = nil
        isShowingPDFProgress = false
        isExporting = false
        isGeneratingPreview = false
        isPrinting = false
    }

}

private enum PDFGenerationEvent: Sendable {
    case progress(PDFExportProgress)
    case finished(Data?)
}

private struct PDFProgressOverlay: View {
    let title: String
    let progress: PDFExportProgress
    let cancel: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "doc.richtext")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.secondary)

                    Text(title)
                        .font(.headline)

                    Spacer()

                    Text(progress.percentText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                ProgressView(value: progress.fractionCompleted)
                    .progressViewStyle(.linear)

                HStack {
                    Text(progress.detailText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()

                    Spacer()

                    Button("Cancel", role: .cancel, action: cancel)
                        .keyboardShortcut(.cancelAction)
                }
            }
            .padding(18)
            .frame(width: 360)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.secondary.opacity(0.18))
            }
            .shadow(color: .black.opacity(0.2), radius: 18, y: 8)
        }
    }
}

private extension PDFExportProgress {
    var detailText: String {
        let imageLabel = totalImages == 1 ? "image" : "images"
        let pageLabel = totalPages == 1 ? "page" : "pages"
        return "\(completedImages) of \(totalImages) \(imageLabel) - page \(min(completedPages + 1, max(totalPages, 1))) of \(totalPages) \(pageLabel)"
    }

    var percentText: String {
        "\(Int((fractionCompleted * 100).rounded()))%"
    }
}

private struct LayoutHistorySnapshot: Equatable {
    static let maximumUndoSnapshots = 20

    let imageSlots: [ImageFile?]
    let imageLibrary: [ImageFile]
    let minimumVisibleSlotCount: Int
    let arrangementMode: ImageArrangementMode
    let previewPageIndex: Int
}

private struct LayoutHistoryEntry: Equatable {
    let actionName: String
    let snapshot: LayoutHistorySnapshot
}

#Preview {
    ContentView()
}
