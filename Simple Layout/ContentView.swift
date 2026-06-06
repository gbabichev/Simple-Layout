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
    @State private var images: [ImageFile] = []
    @State private var selectedGrid: GridPreset = .twoByTwo
    @State private var customColumns = 2
    @State private var customRows = 2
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

    var body: some View {
        NavigationSplitView {
            imageSidebar
                .navigationSplitViewColumnWidth(min: 300, ideal: 360, max: 440)
        } detail: {
            settingsView
                .navigationTitle("Simple Layout")
                .navigationSubtitle(layoutNavigationSubtitle)
        }
        .frame(minWidth: 1180, minHeight: 640)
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

    private var imageSidebar: some View {
        VStack(spacing: 0) {
            if images.isEmpty {
                ContentUnavailableView(
                    "No Images",
                    systemImage: "photo.on.rectangle.angled"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(Array(images.enumerated()), id: \.element.id) { index, image in
                        ImageRow(
                            image: image,
                            index: index,
                            canMoveUp: index > 0,
                            canMoveDown: index < images.count - 1,
                            moveUp: { moveImage(from: index, to: index - 1) },
                            moveDown: { moveImage(from: index, to: index + 1) },
                            remove: { removeImage(at: index) }
                        )
                        .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }

            Divider()

            HStack {
                Text("\(images.count) selected")
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding(20)
        }
    }

    private var settingsView: some View {
        HStack(spacing: 0) {
            previewColumn

            Divider()

            inspectorColumn
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var previewColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LayoutPreview(
                    dimensions: gridDimensions,
                    pageSize: currentPageSize,
                    orientation: orientation,
                    imageURLs: previewPageImages.map(\.url),
                    pageNumber: activePreviewPageIndex + 1,
                    showsPageNumber: showsPageNumbers,
                    pageNumberPlacement: pageNumberPlacement,
                    header: headerSettings
                )

                if pageCount > 1 {
                    previewPageControls
                }

                previewSummary

                exportSummary
            }
            .padding(32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 360, idealWidth: 460, maxWidth: 560)
        .background(Color(nsColor: .textBackgroundColor).opacity(0.45))
    }

    private var inspectorColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                ToolSection("Layout", systemImage: "square.grid.2x2") {
                    layoutControls
                }

                ToolSection("Page", systemImage: "doc") {
                    pageControls
                }

                ToolSection("Header", systemImage: "textformat") {
                    headerControls
                }
            }
            .padding(28)
            .frame(maxWidth: 540, alignment: .leading)
        }
        .frame(minWidth: 500, idealWidth: 520)
    }

    private var layoutControls: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsRow("Preset", subtitle: "Choose how images are arranged on each page.") {
                Picker("Layout", selection: $selectedGrid) {
                    ForEach(GridPreset.allCases) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 260)
            }

            if selectedGrid == .custom {
                SettingsRow("Custom Grid", subtitle: "Set the number of image slots on each page.") {
                    HStack(spacing: 14) {
                        Stepper(value: $customColumns, in: 1...12) {
                            Text("Columns \(customColumns)")
                                .monospacedDigit()
                        }

                        Stepper(value: $customRows, in: 1...12) {
                            Text("Rows \(customRows)")
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
    }

    private var pageControls: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsRow("Sheet Size", subtitle: pageSizeDescription) {
                Picker("Page", selection: $selectedPageSize) {
                    ForEach(PageSizePreset.allCases) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .frame(width: 280)
            }

            if selectedPageSize == .custom {
                SettingsRow("Custom Size", subtitle: "Measured in inches before orientation is applied.") {
                    HStack(spacing: 14) {
                        MeasurementField(title: "Width", value: $customPageWidth, suffix: "in")
                        MeasurementField(title: "Height", value: $customPageHeight, suffix: "in")
                    }
                }
            }

            SettingsRow("Orientation", subtitle: orientation.label) {
                Picker("Orientation", selection: $orientation) {
                    ForEach(PageOrientation.allCases) { orientation in
                        Text(orientation.label).tag(orientation)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 220)
            }

            SettingsRow("Page Numbers", subtitle: "Show a small number in the PDF footer.") {
                Toggle("", isOn: $showsPageNumbers)
                    .toggleStyle(.switch)
            }

            if showsPageNumbers {
                SettingsRow("Number Placement", subtitle: "Choose where the footer number appears.") {
                    Picker("Number Placement", selection: $pageNumberPlacement) {
                        ForEach(PageNumberPlacement.allCases) { placement in
                            Label(placement.label, systemImage: placement.systemImage)
                                .tag(placement)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 260)
                }
            }
        }
    }

    private var headerControls: some View {
        VStack(alignment: .leading, spacing: 18) {
            InspectorGroup("Text") {
                HeaderTextEditor(text: $headerText)
            }

            InspectorGroup("Typography") {
                VStack(alignment: .leading, spacing: 14) {
                    SettingsRow("Font", subtitle: "Select the system font design and weight.") {
                        HStack(spacing: 10) {
                            Picker("Family", selection: $headerFontFamily) {
                                ForEach(HeaderFontFamily.allCases) { family in
                                    Text(family.label).tag(family)
                                }
                            }
                            .frame(width: 160)

                            Picker("Weight", selection: $headerFontWeight) {
                                ForEach(HeaderFontWeight.allCases) { weight in
                                    Text(weight.label).tag(weight)
                                }
                            }
                            .frame(width: 138)
                        }
                    }

                    ControlRow("Size") {
                        HStack(spacing: 12) {
                            Slider(value: $headerFontSize, in: 8...72, step: 1)
                                .frame(width: 240)

                            Text("\(Int(headerFontSize)) pt")
                                .monospacedDigit()
                                .frame(width: 54, alignment: .trailing)
                        }
                    }
                }
            }

            InspectorGroup("Placement") {
                SettingsRow("Alignment", subtitle: headerAlignment.label) {
                    Picker("Alignment", selection: $headerAlignment) {
                        ForEach(HeaderAlignment.allCases) { alignment in
                            Label(alignment.label, systemImage: alignment.systemImage)
                                .tag(alignment)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 240)
                }
            }

            InspectorGroup("Options") {
                SettingsRow("Header Rule", subtitle: "Draw a line below the header text.") {
                    Toggle("", isOn: $showsHeaderRule)
                        .toggleStyle(.switch)
                }
            }
        }
    }

    private var previewSummary: some View {
        HStack(spacing: 18) {
            SummaryMetric(title: "Sheet", value: pageSizeDescription)
            SummaryMetric(title: "Grid", value: "\(gridDimensions.columns)x\(gridDimensions.rows)")
            SummaryMetric(title: "Slots", value: "\(gridDimensions.capacity)")
        }
    }

    private var previewPageControls: some View {
        HStack(spacing: 12) {
            Text("Preview page \(activePreviewPageIndex + 1) of \(pageCount)")
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Spacer()

            Button {
                previewPageIndex = max(activePreviewPageIndex - 1, 0)
            } label: {
                Image(systemName: "chevron.left")
            }
            .help("Previous page")
            .disabled(activePreviewPageIndex == 0)

            Button {
                previewPageIndex = min(activePreviewPageIndex + 1, max(pageCount - 1, 0))
            } label: {
                Image(systemName: "chevron.right")
            }
            .help("Next page")
            .disabled(activePreviewPageIndex >= pageCount - 1)
        }
        .buttonStyle(.bordered)
        .frame(maxWidth: 420)
    }

    private var exportSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 18) {
                SummaryMetric(title: "Images", value: "\(images.count)")
                SummaryMetric(title: "Per Page", value: "\(gridDimensions.capacity)")
                SummaryMetric(title: "Pages", value: "\(pageCount)")
            }

            if let exportMessage {
                Label(exportMessage, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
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

    private func exportPDF() {
        guard !images.isEmpty else { return }

        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.pdf]
        savePanel.canCreateDirectories = true
        savePanel.isExtensionHidden = false
        savePanel.nameFieldStringValue = "Simple Layout.pdf"

        guard savePanel.runModal() == .OK, let outputURL = savePanel.url else { return }

        let settings = PDFExportSettings(
            columns: gridDimensions.columns,
            rows: gridDimensions.rows,
            pageSize: currentPageSize,
            showsPageNumbers: showsPageNumbers,
            pageNumberPlacement: pageNumberPlacement,
            header: headerSettings
        )

        isExporting = true
        defer { isExporting = false }

        do {
            try PDFLayoutGenerator.export(
                imageURLs: images.map(\.url),
                settings: settings,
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

private struct ToolSection<Content: View>: View {
    let title: String
    let systemImage: String
    let content: Content

    init(_ title: String, systemImage: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18)

                Text(title)
                    .font(.headline)
            }

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ControlRow<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Text(title)
                .foregroundStyle(.secondary)
                .frame(width: 82, alignment: .leading)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SettingsRow<Control: View>: View {
    let title: String
    let subtitle: String?
    let control: Control

    init(_ title: String, subtitle: String? = nil, @ViewBuilder control: () -> Control) {
        self.title = title
        self.subtitle = subtitle
        self.control = control()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)

                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 16)

            control
                .labelsHidden()
                .controlSize(.large)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    }
}

private struct InspectorGroup<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct HeaderTextEditor: View {
    @Binding var text: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(nsColor: .textBackgroundColor).opacity(0.65))

            TextEditor(text: $text)
                .font(.body)
                .scrollContentBackground(.hidden)
                .padding(4)

            if text.isEmpty {
                Text("Header text")
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 96, maxHeight: 96)
        .overlay {
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.secondary.opacity(0.28))
        }
    }
}

private struct ImageRow: View {
    let image: ImageFile
    let index: Int
    let canMoveUp: Bool
    let canMoveDown: Bool
    let moveUp: () -> Void
    let moveDown: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            ThumbnailView(url: image.url)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 2) {
                Text(image.url.deletingPathExtension().lastPathComponent)
                    .lineLimit(1)

                Text("#\(index + 1)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 4) {
                Button(action: moveUp) {
                    Image(systemName: "chevron.up")
                }
                .disabled(!canMoveUp)
                .help("Move up")

                Button(action: moveDown) {
                    Image(systemName: "chevron.down")
                }
                .disabled(!canMoveDown)
                .help("Move down")

                Button(action: remove) {
                    Image(systemName: "trash")
                }
                .help("Remove")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }
}

private struct ThumbnailView: View {
    let url: URL

    var body: some View {
        Group {
            if let image = loadImage() {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Color(nsColor: .quaternaryLabelColor)
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func loadImage() -> NSImage? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        return NSImage(contentsOf: url)
    }
}

private struct LayoutPreview: View {
    let dimensions: GridDimensions
    let pageSize: CGSize
    let orientation: PageOrientation
    let imageURLs: [URL]
    let pageNumber: Int
    let showsPageNumber: Bool
    let pageNumberPlacement: PageNumberPlacement
    let header: HeaderSettings

    private var previewAspectRatio: CGFloat {
        guard pageSize.height > 0 else { return 8.5 / 11.0 }
        return pageSize.width / pageSize.height
    }

    private var previewWidth: CGFloat {
        orientation == .portrait ? 310 : 390
    }

    private var previewScale: CGFloat {
        guard pageSize.width > 0 else { return 1 }
        return previewWidth / pageSize.width
    }

    private var headerPreviewFontSize: CGFloat {
        max(header.clampedFontSize * previewScale, 5)
    }

    private var pageNumberPreviewFontSize: CGFloat {
        max(9 * previewScale, 5)
    }

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 14, y: 6)

            VStack(spacing: 10) {
                if header.hasText {
                    Text(header.trimmedText)
                        .font(.system(
                            size: headerPreviewFontSize,
                            weight: header.fontWeight.swiftUIFontWeight,
                            design: header.fontFamily.swiftUIFontDesign
                        ))
                        .multilineTextAlignment(header.alignment.swiftUITextAlignment)
                        .lineLimit(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: header.alignment.swiftUIFrameAlignment)

                    if header.showsRule {
                        Divider()
                    }
                }

                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: 6),
                        count: dimensions.columns
                    ),
                    spacing: 6
                ) {
                    ForEach(0..<dimensions.capacity, id: \.self) { index in
                        if imageURLs.indices.contains(index) {
                            PreviewImageCell(url: imageURLs[index])
                                .aspectRatio(1, contentMode: .fit)
                        } else {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(nsColor: .controlBackgroundColor))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(Color.black.opacity(0.08))
                                }
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
            .padding(18)
        }
        .overlay(alignment: pageNumberPlacement.swiftUIAlignment) {
            if showsPageNumber {
                Text("\(pageNumber)")
                    .font(.system(size: pageNumberPreviewFontSize, weight: .regular))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .padding(.horizontal, max(36 * previewScale, 12))
                    .padding(.bottom, max(18 * previewScale, 8))
            }
        }
        .aspectRatio(previewAspectRatio, contentMode: .fit)
        .frame(width: previewWidth)
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct PreviewImageCell: View {
    let url: URL

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white)

            if let image = loadImage() {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            } else {
                Image(systemName: "photo")
                    .foregroundStyle(.secondary)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.black.opacity(0.1))
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func loadImage() -> NSImage? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        return NSImage(contentsOf: url)
    }
}

private struct MeasurementField: View {
    let title: String
    @Binding var value: Double
    let suffix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TextField("", value: $value, format: .number.precision(.fractionLength(0...2)))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 76)

                Text(suffix)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct SummaryMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .frame(minWidth: 92, alignment: .leading)
    }
}

private struct AppAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

struct ImageFile: Identifiable, Hashable {
    let id = UUID()
    let url: URL
}

struct HeaderSettings: Equatable {
    let text: String
    let fontFamily: HeaderFontFamily
    let fontWeight: HeaderFontWeight
    let fontSize: Double
    let alignment: HeaderAlignment
    let showsRule: Bool

    var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasText: Bool {
        !trimmedText.isEmpty
    }

    var clampedFontSize: CGFloat {
        CGFloat(min(max(fontSize, 8), 72))
    }
}

enum HeaderFontFamily: String, CaseIterable, Identifiable {
    case system
    case serif
    case rounded
    case monospaced

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "System"
        case .serif: "Serif"
        case .rounded: "Rounded"
        case .monospaced: "Monospaced"
        }
    }

    var swiftUIFontDesign: Font.Design {
        switch self {
        case .system: .default
        case .serif: .serif
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
    }
}

enum HeaderFontWeight: String, CaseIterable, Identifiable {
    case regular
    case medium
    case semibold
    case bold

    var id: String { rawValue }

    var label: String {
        switch self {
        case .regular: "Regular"
        case .medium: "Medium"
        case .semibold: "Semibold"
        case .bold: "Bold"
        }
    }

    var swiftUIFontWeight: Font.Weight {
        switch self {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        }
    }
}

enum HeaderAlignment: String, CaseIterable, Identifiable {
    case leading
    case center
    case trailing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .leading: "Left"
        case .center: "Center"
        case .trailing: "Right"
        }
    }

    var systemImage: String {
        switch self {
        case .leading: "text.alignleft"
        case .center: "text.aligncenter"
        case .trailing: "text.alignright"
        }
    }

    var swiftUITextAlignment: TextAlignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    var swiftUIFrameAlignment: Alignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }
}

enum PageNumberPlacement: String, CaseIterable, Identifiable {
    case bottomLeading
    case bottomCenter
    case bottomTrailing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bottomLeading: "Left"
        case .bottomCenter: "Center"
        case .bottomTrailing: "Right"
        }
    }

    var systemImage: String {
        switch self {
        case .bottomLeading: "arrow.down.left"
        case .bottomCenter: "arrow.down"
        case .bottomTrailing: "arrow.down.right"
        }
    }

    var swiftUIAlignment: Alignment {
        switch self {
        case .bottomLeading: .bottomLeading
        case .bottomCenter: .bottom
        case .bottomTrailing: .bottomTrailing
        }
    }
}

enum GridPreset: String, CaseIterable, Identifiable {
    case twoByTwo
    case fourByFour
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .twoByTwo: "2x2"
        case .fourByFour: "4x4"
        case .custom: "Custom"
        }
    }

    func dimensions(customColumns: Int, customRows: Int) -> GridDimensions {
        switch self {
        case .twoByTwo:
            GridDimensions(columns: 2, rows: 2)
        case .fourByFour:
            GridDimensions(columns: 4, rows: 4)
        case .custom:
            GridDimensions(
                columns: max(1, customColumns),
                rows: max(1, customRows)
            )
        }
    }
}

struct GridDimensions: Equatable {
    let columns: Int
    let rows: Int

    var capacity: Int {
        columns * rows
    }
}

enum PageOrientation: String, CaseIterable, Identifiable {
    case portrait
    case landscape

    var id: String { rawValue }

    var label: String {
        switch self {
        case .portrait: "Portrait"
        case .landscape: "Landscape"
        }
    }

    func apply(to size: CGSize) -> CGSize {
        switch self {
        case .portrait:
            CGSize(width: min(size.width, size.height), height: max(size.width, size.height))
        case .landscape:
            CGSize(width: max(size.width, size.height), height: min(size.width, size.height))
        }
    }
}

enum PageSizePreset: String, CaseIterable, Identifiable {
    case letter
    case legal
    case tabloid
    case a4
    case a5
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .letter: "Letter 8.5 x 11"
        case .legal: "Legal 8.5 x 14"
        case .tabloid: "Tabloid 11 x 17"
        case .a4: "A4 8.27 x 11.69"
        case .a5: "A5 5.83 x 8.27"
        case .custom: "Custom"
        }
    }

    func size(width: Double, height: Double) -> CGSize {
        let inches: CGSize
        switch self {
        case .letter:
            inches = CGSize(width: 8.5, height: 11)
        case .legal:
            inches = CGSize(width: 8.5, height: 14)
        case .tabloid:
            inches = CGSize(width: 11, height: 17)
        case .a4:
            inches = CGSize(width: 8.27, height: 11.69)
        case .a5:
            inches = CGSize(width: 5.83, height: 8.27)
        case .custom:
            inches = CGSize(
                width: max(1, width),
                height: max(1, height)
            )
        }

        return CGSize(width: inches.width * 72, height: inches.height * 72)
    }
}

#Preview {
    ContentView()
}
