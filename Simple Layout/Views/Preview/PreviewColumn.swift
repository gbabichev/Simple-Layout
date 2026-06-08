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
    let previousPage: () -> Void
    let nextPage: () -> Void

    private var canPreviewPage: Bool {
        imageSlots.contains { $0 != nil }
    }

    private var canAddBlankPage: Bool {
        imageCount > 0 && gridDimensions.capacity > 0
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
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
                }

                previewActions

                arrangementControl

                if pageCount > 1 {
                    PreviewPageControls(
                        activePageIndex: activePageIndex,
                        pageCount: pageCount,
                        previousPage: previousPage,
                        nextPage: nextPage
                    )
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

    private var previewActions: some View {
        HStack {
            Button {
                addBlankPage()
            } label: {
                Label("Add Blank Page", systemImage: "plus.square")
            }
            .disabled(!canAddBlankPage)
            .help("Add a blank page after the current page")
        }
        .controlSize(.large)
        .frame(maxWidth: .infinity, alignment: .center)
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
