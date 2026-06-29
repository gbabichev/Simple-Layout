//
//  LayoutPreview.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI
import UniformTypeIdentifiers

private let externalImageDropTypes: [UTType] = [.fileURL, .url]
private let internalImageDropTypes: [UTType] = [.simpleLayoutImageDrag]
private let gridSlotDropTypes = internalImageDropTypes + externalImageDropTypes
private let pageDropTypes = internalImageDropTypes + externalImageDropTypes

struct LayoutPreview: View {
    let dimensions: GridDimensions
    let pageSize: CGSize
    let orientation: PageOrientation
    let cellSpacing: CGFloat
    let pageMargin: CGFloat
    let imageScaleMode: ImageScaleMode
    let imageSlots: [ImageFile?]
    let pageStartIndex: Int
    let pageNumber: Int
    let showsPageNumber: Bool
    let pageNumberPlacement: PageNumberPlacement
    let header: HeaderSettings
    let note: NoteSettings
    var arrangementMode: ImageArrangementMode = .auto
    var showsImageNotes = true
    var showsImageFilenames = false
    let placeImage: (ImageDragPayload, Int) -> Void
    let importDroppedImages: ([URL], Int?) -> Void
    let removeImage: (Int) -> Void
    let editNote: (Int) -> Void
    let editCrop: (Int) -> Void
    let rotateImage: (Int) -> Void
    let previewWidth: CGFloat
    var shadowStyle: LayoutPreviewShadowStyle = .standard

    @State private var isExternalDropTargeted = false

    private var previewAspectRatio: CGFloat {
        guard pageSize.height > 0 else { return 8.5 / 11.0 }
        return pageSize.width / pageSize.height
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

    private var notePreviewFontSize: CGFloat {
        max(note.clampedFontSize * previewScale, 6)
    }

    private var filenamePreviewFontSize: CGFloat {
        max(8 * previewScale, 6)
    }

    private var previewCellSpacing: CGFloat {
        max(cellSpacing * previewScale, 0)
    }

    private var pageChromeInset: CGFloat {
        18 * previewScale
    }

    private var headerToContentGap: CGFloat {
        max(8 * previewScale, 1)
    }

    private var pageNumberToContentGap: CGFloat {
        max(4 * previewScale, 1)
    }

    private var pageNumberBandHeight: CGFloat {
        guard showsPageNumber else { return 0 }

        return pageChromeInset + pageNumberPreviewFontSize + pageNumberToContentGap
    }

    private var pageTextColor: Color {
        Color(red: 0.45, green: 0.45, blue: 0.45)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white)
                .shadow(
                    color: .black.opacity(shadowStyle.opacity),
                    radius: shadowStyle.radius,
                    y: shadowStyle.yOffset
                )

            GeometryReader { proxy in
                let layout = previewLayout(in: proxy.size)

                ZStack(alignment: .topLeading) {
                    if let headerRect = layout.headerRect {
                        Text(header.trimmedText)
                            .font(.system(
                                size: headerPreviewFontSize,
                                weight: header.fontWeight.swiftUIFontWeight,
                                design: header.fontFamily.swiftUIFontDesign
                            ))
                            .foregroundStyle(pageTextColor)
                            .multilineTextAlignment(header.alignment.swiftUITextAlignment)
                            .lineLimit(4)
                            .frame(
                                width: headerRect.width,
                                height: headerRect.height,
                                alignment: header.alignment.swiftUIFrameAlignment
                            )
                            .position(x: headerRect.midX, y: headerRect.midY)

                        if let ruleY = layout.headerRuleY {
                            Rectangle()
                                .fill(Color.black)
                                .frame(width: headerRect.width, height: max(0.5, previewScale))
                                .position(x: headerRect.midX, y: ruleY)
                        }
                    }

                    ForEach(0..<dimensions.capacity, id: \.self) { index in
                        let slotRect = cellRect(at: index, in: layout)

                        PreviewGridSlot(
                            image: imageSlots.indices.contains(index) ? imageSlots[index] : nil,
                            destinationIndex: pageStartIndex + index,
                            imageScaleMode: imageScaleMode,
                            note: note,
                            noteFontSize: notePreviewFontSize,
                            showsImageNotes: showsImageNotes,
                            showsFilename: showsImageFilenames,
                            filenameFontSize: filenamePreviewFontSize,
                            usesCellDropTarget: arrangementMode == .free,
                            placeImage: placeImage,
                            importDroppedImages: importDroppedImages,
                            removeImage: removeImage,
                            editNote: editNote,
                            editCrop: editCrop,
                            rotateImage: rotateImage
                        )
                        .frame(width: slotRect.width, height: slotRect.height)
                        .position(x: slotRect.midX, y: slotRect.midY)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .overlay(alignment: pageNumberPlacement.swiftUIAlignment) {
            if showsPageNumber {
                Text("\(pageNumber)")
                    .font(.system(size: pageNumberPreviewFontSize, weight: .regular))
                    .foregroundStyle(pageTextColor)
                    .monospacedDigit()
                    .padding(.horizontal, pageChromeInset)
                    .padding(.bottom, pageChromeInset)
            }
        }
        .aspectRatio(previewAspectRatio, contentMode: .fit)
        .frame(width: previewWidth)
        .overlay {
            if isExternalDropTargeted {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.accentColor, lineWidth: 2)
            }
        }
        .onDrop(
            of: pageDropTypes,
            delegate: PageDropDelegate(isTargeted: $isExternalDropTargeted) { providers, location in
                if let provider = providers.first(where: canLoadImageDragPayload) {
                    loadImageDragPayload(from: provider) { payload in
                        isExternalDropTargeted = false
                        guard let payload else { return }
                        placeImage(payload, destinationIndex(forDropAt: location) ?? pageStartIndex)
                    }

                    return true
                }

                return loadDroppedFileURLs(from: providers) { urls in
                    isExternalDropTargeted = false
                    let destination = arrangementMode == .auto ? nil : destinationIndex(forDropAt: location)
                    importDroppedImages(urls, destination)
                }
            }
        )
    }

    private func previewLayout(in size: CGSize) -> PreviewPageLayout {
        let margin = max(pageMargin * previewScale, 0)
        let contentWidth = max(size.width - margin * 2, 1)
        var gridTop = margin
        let gridBottom = max(margin, pageNumberBandHeight)
        var headerRect: CGRect?
        var headerRuleY: CGFloat?

        if header.hasText {
            let headerHeight = estimatedHeaderHeight()
            let topInset = min(pageChromeInset, size.height / 2)
            let headerRuleGap = header.showsRule ? max(4 * previewScale, 0.5) : 0
            let requiredTopBand = topInset
                + headerHeight
                + headerRuleGap
                + headerToContentGap
            gridTop = max(gridTop, requiredTopBand)

            let headerHorizontalInset = min(pageChromeInset, size.width / 2)
            let headerWidth = max(size.width - headerHorizontalInset * 2, 1)
            let rect = CGRect(
                x: headerHorizontalInset,
                y: topInset,
                width: headerWidth,
                height: headerHeight
            )
            headerRect = rect
            if header.showsRule {
                headerRuleY = rect.maxY + headerRuleGap
            }
        }

        let gridRect = CGRect(
            x: margin,
            y: gridTop,
            width: contentWidth,
            height: max(size.height - gridTop - gridBottom, 1)
        )
        let columns = max(dimensions.columns, 1)
        let rows = max(dimensions.rows, 1)
        let totalHorizontalSpacing = CGFloat(columns - 1) * previewCellSpacing
        let totalVerticalSpacing = CGFloat(rows - 1) * previewCellSpacing
        let cellWidth = max((gridRect.width - totalHorizontalSpacing) / CGFloat(columns), 1)
        let cellHeight = max((gridRect.height - totalVerticalSpacing) / CGFloat(rows), 1)

        return PreviewPageLayout(
            gridRect: gridRect,
            headerRect: headerRect,
            headerRuleY: headerRuleY,
            columns: columns,
            cellWidth: cellWidth,
            cellHeight: cellHeight,
            cellSpacing: previewCellSpacing
        )
    }

    private func estimatedHeaderHeight() -> CGFloat {
        let explicitLines = header.trimmedText.components(separatedBy: .newlines).count
        let lineCount = min(max(explicitLines, 1), 4)
        let textHeight = headerPreviewFontSize * CGFloat(lineCount) * 1.25
        return max(ceil(textHeight) + 4 * previewScale, 1)
    }

    private func cellRect(at index: Int, in layout: PreviewPageLayout) -> CGRect {
        let column = index % layout.columns
        let row = index / layout.columns

        return CGRect(
            x: layout.gridRect.minX + CGFloat(column) * (layout.cellWidth + layout.cellSpacing),
            y: layout.gridRect.minY + CGFloat(row) * (layout.cellHeight + layout.cellSpacing),
            width: layout.cellWidth,
            height: layout.cellHeight
        )
    }

    private func destinationIndex(forDropAt location: CGPoint) -> Int? {
        let aspectRatio = max(previewAspectRatio, 0.001)
        let previewSize = CGSize(width: previewWidth, height: previewWidth / aspectRatio)
        let layout = previewLayout(in: previewSize)

        guard layout.gridRect.contains(location) else {
            return nil
        }

        let relativeX = max(location.x - layout.gridRect.minX, 0)
        let relativeY = max(location.y - layout.gridRect.minY, 0)
        let columnStride = layout.cellWidth + layout.cellSpacing
        let rowStride = layout.cellHeight + layout.cellSpacing
        let column = min(max(Int(relativeX / max(columnStride, 1)), 0), max(layout.columns - 1, 0))
        let row = min(max(Int(relativeY / max(rowStride, 1)), 0), max(dimensions.rows - 1, 0))

        return pageStartIndex + row * layout.columns + column
    }
}

enum LayoutPreviewShadowStyle {
    case standard
    case thumbnail

    var opacity: Double {
        switch self {
        case .standard:
            0.12
        case .thumbnail:
            0.08
        }
    }

    var radius: CGFloat {
        switch self {
        case .standard:
            14
        case .thumbnail:
            4
        }
    }

    var yOffset: CGFloat {
        switch self {
        case .standard:
            6
        case .thumbnail:
            1
        }
    }
}

private struct PreviewPageLayout {
    let gridRect: CGRect
    let headerRect: CGRect?
    let headerRuleY: CGFloat?
    let columns: Int
    let cellWidth: CGFloat
    let cellHeight: CGFloat
    let cellSpacing: CGFloat
}

private struct PreviewGridSlot: View {
    let image: ImageFile?
    let destinationIndex: Int
    let imageScaleMode: ImageScaleMode
    let note: NoteSettings
    let noteFontSize: CGFloat
    let showsImageNotes: Bool
    let showsFilename: Bool
    let filenameFontSize: CGFloat
    let usesCellDropTarget: Bool
    let placeImage: (ImageDragPayload, Int) -> Void
    let importDroppedImages: ([URL], Int?) -> Void
    let removeImage: (Int) -> Void
    let editNote: (Int) -> Void
    let editCrop: (Int) -> Void
    let rotateImage: (Int) -> Void

    @State private var isDropTargeted = false
    @State private var isHovered = false

    @ViewBuilder
    var body: some View {
        if usesCellDropTarget {
            slotContent
                .onDrop(of: gridSlotDropTypes, isTargeted: $isDropTargeted) { providers in
                    handleDrop(providers)
                }
        } else {
            slotContent
        }
    }

    private var slotContent: some View {
        GeometryReader { proxy in
            let showsFilenameLabel = shouldShowFilename(in: proxy.size)

            VStack(spacing: showsFilenameLabel ? 3 : 0) {
                imageTile
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if showsFilenameLabel, let image {
                    Text(filename(for: image))
                        .font(.system(size: filenameFontSize, weight: .regular))
                        .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .contentShape(Rectangle())
        .overlay(alignment: .top) {
            if image != nil && isHovered {
                GeometryReader { proxy in
                    if usesCompactHoverControls(size: proxy.size) {
                        HStack {
                            Spacer()
                            compactHoverMenu
                        }
                        .padding(4)
                    } else {
                        expandedHoverControls
                            .padding(5)
                    }
                }
            }
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.accentColor, lineWidth: 2)
            }
        }
        .onHover { isHovered = $0 }
        .onTapGesture(count: 2) {
            guard image != nil else { return }

            editNote(destinationIndex)
        }
        .contextMenu {
            if image != nil {
                imageActionItems
            }
        }
    }

    @ViewBuilder
    private var imageTile: some View {
        if let image {
            PreviewImageCell(
                image: image,
                imageScaleMode: imageScaleMode,
                note: note,
                noteFontSize: noteFontSize,
                showsImageNotes: showsImageNotes
            )
                .onDrag {
                    let payload = ImageDragPayload(operation: .move, imageID: image.id)
                    return payload.itemProvider
                }
        } else {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white)
                .overlay {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.black.opacity(0.08))
                }
        }
    }

    private func shouldShowFilename(in size: CGSize) -> Bool {
        showsFilename && image != nil && size.width >= 58 && size.height >= 52
    }

    private func filename(for image: ImageFile) -> String {
        image.url.deletingPathExtension().lastPathComponent
    }

    private var expandedHoverControls: some View {
        HStack {
            HStack(spacing: 5) {
                hoverIconButton(
                    systemImage: image?.hasNote == true ? "pencil" : "note.text",
                    help: image?.hasNote == true ? "Edit note" : "Add note"
                ) {
                    editNote(destinationIndex)
                }

                hoverIconButton(systemImage: "crop", help: "Adjust crop") {
                    editCrop(destinationIndex)
                }
            }

            Spacer()

            HStack(spacing: 5) {
                hoverIconButton(systemImage: "rotate.right", help: "Rotate image") {
                    rotateImage(destinationIndex)
                }

                hoverIconButton(systemImage: "xmark", help: "Remove image") {
                    removeImage(destinationIndex)
                }
            }
        }
    }

    private var compactHoverMenu: some View {
        Menu {
            imageActionItems
        } label: {
            hoverIcon(systemImage: "ellipsis")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Image actions")
    }

    private func hoverIconButton(
        systemImage: String,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            hoverIcon(systemImage: systemImage)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func hoverIcon(systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 18, height: 18)
            .background(Color.black.opacity(0.72), in: Circle())
    }

    private func usesCompactHoverControls(size: CGSize) -> Bool {
        size.width < 128 || size.height < 64
    }

    @ViewBuilder
    private var imageActionItems: some View {
        Button {
            editCrop(destinationIndex)
        } label: {
            Label("Adjust Crop", systemImage: "crop")
        }

        Button {
            editNote(destinationIndex)
        } label: {
            Label(image?.hasNote == true ? "Edit Note" : "Add Note", systemImage: "note.text")
        }

        Button {
            rotateImage(destinationIndex)
        } label: {
            Label("Rotate Image", systemImage: "rotate.right")
        }

        Divider()

        Button(role: .destructive) {
            removeImage(destinationIndex)
        } label: {
            Label("Remove Image", systemImage: "xmark")
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        if let provider = providers.first(where: canLoadImageDragPayload) {
            loadImageDragPayload(from: provider) { payload in
                guard let payload else { return }
                placeImage(payload, destinationIndex)
            }

            return true
        }

        if loadDroppedFileURLs(from: providers, completion: { urls in
            importDroppedImages(urls, destinationIndex)
        }) {
            return true
        }

        return false
    }
}

private nonisolated func canLoadImageDragPayload(_ provider: NSItemProvider) -> Bool {
    provider.hasItemConformingToTypeIdentifier(UTType.simpleLayoutImageDrag.identifier)
}

private func loadImageDragPayload(
    from provider: NSItemProvider,
    completion: @escaping @MainActor (ImageDragPayload?) -> Void
) {
    provider.loadDataRepresentation(forTypeIdentifier: UTType.simpleLayoutImageDrag.identifier) { data, _ in
        let payload = data
            .flatMap { String(data: $0, encoding: .utf8) }
            .flatMap(ImageDragPayload.init(stringValue:))

        DispatchQueue.main.async {
            completion(payload)
        }
    }
}

private struct PageDropDelegate: DropDelegate {
    @Binding var isTargeted: Bool
    let perform: ([NSItemProvider], CGPoint) -> Bool

    func validateDrop(info: DropInfo) -> Bool {
        info.hasItemsConforming(to: pageDropTypes)
    }

    func dropEntered(info: DropInfo) {
        isTargeted = true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .copy)
    }

    func dropExited(info: DropInfo) {
        isTargeted = false
    }

    func performDrop(info: DropInfo) -> Bool {
        isTargeted = false
        let providers = info.itemProviders(for: pageDropTypes)
        let didPerformDrop = perform(providers, info.location)
        DispatchQueue.main.async {
            isTargeted = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            isTargeted = false
        }
        return didPerformDrop
    }
}

private func loadDroppedFileURLs(
    from providers: [NSItemProvider],
    completion: @escaping @Sendable @MainActor ([URL]) -> Void
) -> Bool {
    let fileURLProviders = providers.filter(canLoadDroppedFileURL)
    guard !fileURLProviders.isEmpty else { return false }

    let accumulator = DroppedFileURLAccumulator(
        expectedCount: fileURLProviders.count,
        completion: completion
    )

    for provider in fileURLProviders {
        loadDroppedFileURL(from: provider) { url in
            Task {
                await accumulator.record(url)
            }
        }
    }

    return true
}

private actor DroppedFileURLAccumulator {
    private var remainingCount: Int
    private var urls: [URL] = []
    private let completion: @Sendable @MainActor ([URL]) -> Void

    init(
        expectedCount: Int,
        completion: @escaping @Sendable @MainActor ([URL]) -> Void
    ) {
        remainingCount = expectedCount
        self.completion = completion
    }

    func record(_ url: URL?) async {
        if let url {
            urls.append(url)
        }

        remainingCount -= 1
        guard remainingCount == 0 else { return }

        let completedURLs = urls
        await MainActor.run {
            completion(completedURLs)
        }
    }
}

private nonisolated func canLoadDroppedFileURL(_ provider: NSItemProvider) -> Bool {
    provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
        || provider.hasItemConformingToTypeIdentifier(UTType.url.identifier)
        || provider.canLoadObject(ofClass: NSURL.self)
}

private nonisolated func loadDroppedFileURL(
    from provider: NSItemProvider,
    completion: @escaping @Sendable (URL?) -> Void
) {
    if provider.canLoadObject(ofClass: NSURL.self) {
        loadDroppedNSURL(from: provider, completion: completion)
        return
    }

    let preferredTypeIdentifier = [
        UTType.fileURL.identifier,
        UTType.url.identifier
    ].first { provider.hasItemConformingToTypeIdentifier($0) }

    if let preferredTypeIdentifier {
        provider.loadItem(forTypeIdentifier: preferredTypeIdentifier, options: nil) { item, _ in
            completion(droppedFileURL(from: item))
        }
        return
    }

    completion(nil)
}

private nonisolated func loadDroppedNSURL(
    from provider: NSItemProvider,
    completion: @escaping @Sendable (URL?) -> Void
) {
    guard provider.canLoadObject(ofClass: NSURL.self) else {
        completion(nil)
        return
    }

    provider.loadObject(ofClass: NSURL.self) { object, _ in
        completion(droppedFileURL(from: object))
    }
}

private nonisolated func droppedFileURL(from item: Any?) -> URL? {
    if let url = item as? URL {
        return url
    }

    if let url = item as? NSURL {
        return url as URL
    }

    if let data = item as? Data {
        if let url = URL(dataRepresentation: data, relativeTo: nil) {
            return url
        }

        if let string = String(data: data, encoding: .utf8) {
            return droppedFileURL(from: string)
        }
    }

    if let string = item as? String {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URL(string: trimmed) {
            return url
        }

        return URL(fileURLWithPath: trimmed)
    }

    return nil
}

private struct PreviewImageCell: View {
    let image: ImageFile
    let imageScaleMode: ImageScaleMode
    let note: NoteSettings
    let noteFontSize: CGFloat
    let showsImageNotes: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white)

            if let loadedImage = loadImage() {
                GeometryReader { proxy in
                    VStack(spacing: shouldShowNote ? noteImageGap : 0) {
                        if shouldShowNote && note.placement == .top {
                            noteText
                        }

                        GeometryReader { imageProxy in
                            let availableSize = CGSize(
                                width: max(imageProxy.size.width, 1),
                                height: max(imageProxy.size.height, 1)
                            )
                            let drawSize = previewDrawSize(
                                for: loadedImage.size,
                                in: availableSize,
                                rotationDegrees: image.normalizedRotationDegrees
                            )
                            let adjustedDrawSize = CGSize(
                                width: drawSize.width * CGFloat(image.cropAdjustment.zoom),
                                height: drawSize.height * CGFloat(image.cropAdjustment.zoom)
                            )

                            Image(nsImage: loadedImage)
                                .resizable()
                                .frame(width: adjustedDrawSize.width, height: adjustedDrawSize.height)
                                .rotationEffect(.degrees(Double(image.normalizedRotationDegrees)))
                                .offset(
                                    x: CGFloat(image.cropAdjustment.offsetX) * availableSize.width,
                                    y: CGFloat(image.cropAdjustment.offsetY) * availableSize.height
                                )
                                .frame(
                                    width: availableSize.width,
                                    height: availableSize.height
                                )
                                .clipped()
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if shouldShowNote && note.placement == .bottom {
                            noteText
                        }
                    }
                    .padding(3)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }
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
        return NSImage(contentsOf: image.url)
    }

    private var shouldShowNote: Bool {
        showsImageNotes && image.hasNote
    }

    private var noteImageGap: CGFloat {
        max(noteFontSize * 0.4, 2)
    }

    private var noteText: some View {
        Text(image.trimmedNote)
            .font(.system(
                size: noteFontSize,
                weight: note.fontWeight.swiftUIFontWeight,
                design: note.fontFamily.swiftUIFontDesign
            ))
            .foregroundStyle(.black)
            .lineLimit(3)
            .multilineTextAlignment(note.alignment.swiftUITextAlignment)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: note.alignment.swiftUIFrameAlignment)
            .padding(.horizontal, 4)
            .padding(.vertical, 3)
            .layoutPriority(1)
    }

    private func previewDrawSize(
        for imageSize: CGSize,
        in containerSize: CGSize,
        rotationDegrees: Int
    ) -> CGSize {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return containerSize
        }

        let rotatedImageSize = rotatedSize(for: imageSize, rotationDegrees: rotationDegrees)
        let scale: CGFloat
        switch imageScaleMode {
        case .fit:
            scale = min(
                containerSize.width / rotatedImageSize.width,
                containerSize.height / rotatedImageSize.height
            )
        case .fill:
            scale = max(
                containerSize.width / rotatedImageSize.width,
                containerSize.height / rotatedImageSize.height
            )
        }
        let rotatedDrawSize = CGSize(
            width: rotatedImageSize.width * scale,
            height: rotatedImageSize.height * scale
        )

        if rotationDegrees == 90 || rotationDegrees == 270 {
            return CGSize(width: rotatedDrawSize.height, height: rotatedDrawSize.width)
        }

        return rotatedDrawSize
    }

    private func rotatedSize(for imageSize: CGSize, rotationDegrees: Int) -> CGSize {
        if rotationDegrees == 90 || rotationDegrees == 270 {
            return CGSize(width: imageSize.height, height: imageSize.width)
        }

        return imageSize
    }
}
