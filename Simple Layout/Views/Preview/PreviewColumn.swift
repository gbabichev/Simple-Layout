//
//  PreviewColumn.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct PreviewColumn: View {
    let gridDimensions: GridDimensions
    let pageSize: CGSize
    let orientation: PageOrientation
    let cellSpacing: CGFloat
    let pageMargin: CGFloat
    let imageScaleMode: ImageScaleMode
    let imageSlots: [ImageFile?]
    let allImageSlots: [ImageFile?]
    @Binding var arrangementMode: ImageArrangementMode
    let activePageIndex: Int
    let pageCount: Int
    let showsPageNumber: Bool
    let pageNumberPlacement: PageNumberPlacement
    let header: HeaderSettings
    let note: NoteSettings
    let showsImageFilenames: Bool
    let imageCount: Int
    let pageStartIndex: Int
    let placeImage: (ImageDragPayload, Int) -> Void
    let importDroppedImages: ([URL], Int?) -> Void
    let removeImage: (Int) -> Void
    let editNote: (Int) -> Void
    let editCrop: (Int) -> Void
    let rotateImage: (Int) -> Void
    let previewPage: () -> Void
    let addBlankPage: () -> Void
    let removePage: () -> Void
    let movePageEarlier: () -> Void
    let movePageLater: () -> Void
    let previousPage: () -> Void
    let nextPage: () -> Void
    let selectPage: (Int) -> Void

    private var canPreviewPage: Bool {
        imageSlots.contains { $0 != nil }
    }

    private var canAddBlankPage: Bool {
        imageCount > 0 && gridDimensions.capacity > 0
    }

    private var canRemovePage: Bool {
        pageCount > 0
    }

    private var canMovePageEarlier: Bool {
        activePageIndex > 0
    }

    private var canMovePageLater: Bool {
        activePageIndex < pageCount - 1
    }

    var body: some View {
        GeometryReader { proxy in
            let sheetWidth = previewSheetWidth(in: proxy.size)

            ScrollView {
                HStack(alignment: .top, spacing: 0) {
                    Spacer(minLength: 0)

                    VStack(spacing: 16) {
                        previewPager(sheetWidth: sheetWidth)

                        pageThumbnailStrip(width: sheetWidth + 72)

                        pageTools

                        arrangementControl
                    }
                    .padding(.top, 16)

                    Spacer(minLength: 0)
                }
                .frame(width: proxy.size.width)
            }
            //.background(Color(nsColor: .textBackgroundColor).opacity(0.45))
        }
    }

    private func previewPager(sheetWidth: CGFloat) -> some View {
        VStack(spacing: 12) {
            ZStack {
                previewSheet(width: sheetWidth)

                if pageCount > 1 {
                    HStack {
                        pageNavigationButton(
                            systemImage: "chevron.left",
                            isDisabled: activePageIndex == 0,
                            help: "Previous preview page",
                            action: previousPage
                        )

                        Spacer()

                        pageNavigationButton(
                            systemImage: "chevron.right",
                            isDisabled: activePageIndex >= pageCount - 1,
                            help: "Next preview page",
                            action: nextPage
                        )
                    }
                    .padding(.horizontal, 4)
                }
            }
            .frame(width: sheetWidth + 72)

            Text("Preview page \(activePageIndex + 1) of \(max(pageCount, 1))")
                .font(.callout)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private func previewSheetWidth(in availableSize: CGSize) -> CGFloat {
        let aspectRatio = pageSize.height > 0 ? pageSize.width / pageSize.height : 8.5 / 11.0
        let horizontalChrome: CGFloat = 136
        let verticalChrome: CGFloat = pageCount > 1 ? 288 : 240
        let minimumPreviewWidth: CGFloat = pageCount > 1 ? 160 : 220
        let widthBound = availableSize.width - horizontalChrome
        let heightBound = (availableSize.height - verticalChrome) * aspectRatio
        let computedWidth = min(widthBound, heightBound)
        return max(computedWidth, minimumPreviewWidth)
    }

    @ViewBuilder
    private func pageThumbnailStrip(width: CGFloat) -> some View {
        if pageCount > 1 {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 10) {
                    ForEach(0..<pageCount, id: \.self) { pageIndex in
                        PageThumbnailButton(
                            dimensions: gridDimensions,
                            pageSize: pageSize,
                            orientation: orientation,
                            cellSpacing: cellSpacing,
                            pageMargin: pageMargin,
                            imageScaleMode: imageScaleMode,
                            imageSlots: imageSlots(for: pageIndex),
                            pageNumber: pageIndex + 1,
                            isSelected: pageIndex == activePageIndex,
                            showsPageNumber: showsPageNumber,
                            pageNumberPlacement: pageNumberPlacement,
                            header: header,
                            note: note,
                            select: {
                                selectPage(pageIndex)
                            }
                        )
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
            }
            .scrollIndicators(.never)
            .frame(width: width, height: 88)
        }
    }

    private func pageNavigationButton(
        systemImage: String,
        isDisabled: Bool,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color.secondary.opacity(0.08))

                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
            }
            .frame(width: 28, height: 28)
            .contentShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .help(help)
    }

    private func previewSheet(width: CGFloat) -> some View {
        LayoutPreview(
            dimensions: gridDimensions,
            pageSize: pageSize,
            orientation: orientation,
            cellSpacing: cellSpacing,
            pageMargin: pageMargin,
            imageScaleMode: imageScaleMode,
            imageSlots: imageSlots,
            pageStartIndex: pageStartIndex,
            pageNumber: activePageIndex + 1,
            showsPageNumber: showsPageNumber,
            pageNumberPlacement: pageNumberPlacement,
            header: header,
            note: note,
            arrangementMode: arrangementMode,
            showsImageFilenames: showsImageFilenames,
            placeImage: placeImage,
            importDroppedImages: importDroppedImages,
            removeImage: removeImage,
            editNote: editNote,
            editCrop: editCrop,
            rotateImage: rotateImage,
            previewWidth: width
        )
        .contextMenu {
            Button {
                previewPage()
            } label: {
                Label("Preview This Page", systemImage: "eye")
            }
            .disabled(!canPreviewPage)

            Divider()

            Button {
                addBlankPage()
            } label: {
                Label("Add Blank Page", systemImage: "plus.square")
            }
            .disabled(!canAddBlankPage)

            Button {
                movePageEarlier()
            } label: {
                Label("Move Page Earlier", systemImage: "arrow.left")
            }
            .disabled(!canMovePageEarlier)

            Button {
                movePageLater()
            } label: {
                Label("Move Page Later", systemImage: "arrow.right")
            }
            .disabled(!canMovePageLater)

            Button(role: .destructive) {
                removePage()
            } label: {
                Label("Remove Page", systemImage: "trash")
            }
            .disabled(!canRemovePage)
        }
    }

    private func imageSlots(for pageIndex: Int) -> [ImageFile?] {
        let capacity = max(gridDimensions.capacity, 0)
        guard capacity > 0 else { return [] }

        let startIndex = pageIndex * capacity
        return (0..<capacity).map { offset in
            let slotIndex = startIndex + offset
            guard allImageSlots.indices.contains(slotIndex) else { return nil }
            return allImageSlots[slotIndex]
        }
    }

    private var pageTools: some View {
        VStack(spacing: 12) {
            Text("Page Tools")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            HStack(spacing: 8) {
                pageToolButtons
            }
            .controlSize(.large)
        }
    }

    @ViewBuilder
    private var pageToolButtons: some View {
        HStack(spacing: 8) {
            Button {
                addBlankPage()
            } label: {
                Label("Add Blank Page", systemImage: "plus.square")
            }
            .disabled(!canAddBlankPage)
            .help("Add a blank page after the current page")

            Divider()
                .frame(height: 22)

            Button {
                movePageEarlier()
            } label: {
                Label("Move Page Earlier", systemImage: "arrow.left")
            }
            .labelStyle(.iconOnly)
            .disabled(!canMovePageEarlier)
            .help("Move this page earlier")

            Button {
                movePageLater()
            } label: {
                Label("Move Page Later", systemImage: "arrow.right")
            }
            .labelStyle(.iconOnly)
            .disabled(!canMovePageLater)
            .help("Move this page later")

            Button(role: .destructive) {
                removePage()
            } label: {
                Label("Remove Page", systemImage: "trash")
            }
            .labelStyle(.iconOnly)
            .disabled(!canRemovePage)
            .help("Remove this page")
        }
    }

    private var arrangementControl: some View {
        HStack(spacing: 12) {
            Label("Arrange", systemImage: "rectangle.3.group")
                .foregroundStyle(.secondary)

            Picker("Arrange", selection: $arrangementMode) {
                ForEach(ImageArrangementMode.allCases) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 180)
        }
        .controlSize(.large)
    }

}

private struct PageThumbnailButton: View {
    let dimensions: GridDimensions
    let pageSize: CGSize
    let orientation: PageOrientation
    let cellSpacing: CGFloat
    let pageMargin: CGFloat
    let imageScaleMode: ImageScaleMode
    let imageSlots: [ImageFile?]
    let pageNumber: Int
    let isSelected: Bool
    let showsPageNumber: Bool
    let pageNumberPlacement: PageNumberPlacement
    let header: HeaderSettings
    let note: NoteSettings
    let select: () -> Void

    private let thumbnailWidth: CGFloat = 50

    var body: some View {
        VStack(spacing: 3) {
            LayoutPreview(
                dimensions: dimensions,
                pageSize: pageSize,
                orientation: orientation,
                cellSpacing: cellSpacing,
                pageMargin: pageMargin,
                imageScaleMode: imageScaleMode,
                imageSlots: imageSlots,
                pageStartIndex: 0,
                pageNumber: pageNumber,
                showsPageNumber: showsPageNumber,
                pageNumberPlacement: pageNumberPlacement,
                header: header,
                note: note,
                showsImageNotes: false,
                placeImage: { _, _ in },
                importDroppedImages: { _, _ in },
                removeImage: { _ in },
                editNote: { _ in },
                editCrop: { _ in },
                rotateImage: { _ in },
                previewWidth: thumbnailWidth,
                shadowStyle: .thumbnail
            )
            .allowsHitTesting(false)
            .overlay {
                RoundedRectangle(cornerRadius: 7)
                    .stroke(
                        isSelected ? Color.accentColor : Color.black.opacity(0.08),
                        lineWidth: isSelected ? 2 : 1
                    )
            }

            Text("\(pageNumber)")
                .font(.caption2)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                .monospacedDigit()
        }
        .padding(2)
        .contentShape(Rectangle())
        .onTapGesture(perform: select)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Show page \(pageNumber)")
        .accessibilityAddTraits(.isButton)
        .help("Show page \(pageNumber)")
    }
}
