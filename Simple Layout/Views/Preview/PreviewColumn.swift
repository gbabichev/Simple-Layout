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
    @Binding var arrangementMode: ImageArrangementMode
    let activePageIndex: Int
    let pageCount: Int
    let showsPageNumber: Bool
    let pageNumberPlacement: PageNumberPlacement
    let header: HeaderSettings
    let note: NoteSettings
    let pageSizeDescription: String
    let imageCount: Int
    let exportMessage: String?
    let pageStartIndex: Int
    let placeImage: (ImageDragPayload, Int) -> Void
    let removeImage: (Int) -> Void
    let editNote: (Int) -> Void
    let rotateImage: (Int) -> Void
    let previewPage: () -> Void
    let addBlankPage: () -> Void
    let removePage: () -> Void
    let movePageEarlier: () -> Void
    let movePageLater: () -> Void
    let previousPage: () -> Void
    let nextPage: () -> Void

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
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                previewPager

                pageTools

                arrangementControl

                previewSummary

                exportSummary
            }
            .padding(32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 460, idealWidth: 520, maxWidth: 580)
        .background(Color(nsColor: .textBackgroundColor).opacity(0.45))
    }

    private var previewPager: some View {
        VStack(spacing: 12) {
            ZStack {
                previewSheet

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
            .frame(width: previewPagerWidth)
            .frame(maxWidth: .infinity, alignment: .center)

            Text("Preview page \(activePageIndex + 1) of \(max(pageCount, 1))")
                .font(.callout)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var previewPagerWidth: CGFloat {
        (orientation == .portrait ? 310 : 390) + 72
    }

    private func pageNavigationButton(
        systemImage: String,
        isDisabled: Bool,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.plain)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 7))
        .disabled(isDisabled)
        .help(help)
    }

    private var previewSheet: some View {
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
            placeImage: placeImage,
            removeImage: removeImage,
            editNote: editNote,
            rotateImage: rotateImage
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
        .frame(maxWidth: .infinity, alignment: .center)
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
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var previewSummary: some View {
        HStack(spacing: 18) {
            SummaryMetric(title: "Sheet", value: pageSizeDescription)
            SummaryMetric(title: "Grid", value: "\(gridDimensions.columns)x\(gridDimensions.rows)")
            SummaryMetric(title: "Slots", value: "\(gridDimensions.capacity)")
        }
    }

    private var exportSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 18) {
                SummaryMetric(title: "Images", value: "\(imageCount)")
                SummaryMetric(title: "Per Page", value: "\(gridDimensions.capacity)")
                SummaryMetric(title: "Pages", value: "\(pageCount)")
            }

            if let exportMessage {
                Label(exportMessage, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
    }
}
