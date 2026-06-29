//
//  InspectorColumn.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct InspectorColumn: View {
    @Binding var selectedGrid: GridPreset
    @Binding var customColumns: Int
    @Binding var customRows: Int
    @Binding var imageTilePadding: Double
    @Binding var pageMargin: Double
    @Binding var imageScaleMode: ImageScaleMode
    @Binding var showsImageFilenamesInPreview: Bool
    @Binding var selectedPageSize: PageSizePreset
    @Binding var customPageWidth: Double
    @Binding var customPageHeight: Double
    @Binding var orientation: PageOrientation
    @Binding var showsPageNumbers: Bool
    @Binding var pageNumberPlacement: PageNumberPlacement
    @Binding var pdfCompression: PDFCompressionPreset
    @Binding var headerText: String
    @Binding var headerFontFamily: HeaderFontFamily
    @Binding var headerFontWeight: HeaderFontWeight
    @Binding var headerFontSize: Double
    @Binding var headerAlignment: HeaderAlignment
    @Binding var showsHeaderRule: Bool
    @Binding var noteFontFamily: HeaderFontFamily
    @Binding var noteFontWeight: HeaderFontWeight
    @Binding var noteFontSize: Double
    @Binding var noteAlignment: HeaderAlignment
    @Binding var notePlacement: NotePlacement
    @Binding var noteTemplatePreset: NoteTemplatePreset
    @Binding var customNoteTemplatePattern: String

    let canApplyNoteTemplate: Bool
    let pageSizeDescription: String
    let applyNoteTemplate: () -> Void
    let clearNotes: () -> Void

    @State private var selectedTab: InspectorTab = .layoutPages

    var body: some View {
        VStack(spacing: 0) {
            Picker("Settings", selection: $selectedTab) {
                ForEach(InspectorTab.allCases) { tab in
                    Label(tab.title, systemImage: tab.systemImage)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch selectedTab {
                    case .layoutPages:
                        layoutPagesContent
                    case .headerNotes:
                        headerNotesContent
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var layoutPagesContent: some View {
        Group {
            ToolSection("Layout", systemImage: "square.grid.2x2") {
                LayoutControls(
                    selectedGrid: $selectedGrid,
                    customColumns: $customColumns,
                    customRows: $customRows,
                    imageTilePadding: $imageTilePadding,
                    pageMargin: $pageMargin,
                    imageScaleMode: $imageScaleMode,
                    showsImageFilenamesInPreview: $showsImageFilenamesInPreview
                )
            }

            ToolSection("Page", systemImage: "doc") {
                PageControls(
                    selectedPageSize: $selectedPageSize,
                    customPageWidth: $customPageWidth,
                    customPageHeight: $customPageHeight,
                    orientation: $orientation,
                    showsPageNumbers: $showsPageNumbers,
                    pageNumberPlacement: $pageNumberPlacement,
                    pdfCompression: $pdfCompression,
                    pageSizeDescription: pageSizeDescription
                )
            }
        }
    }

    private var headerNotesContent: some View {
        Group {
            ToolSection("Header", systemImage: "textformat") {
                HeaderControls(
                    headerText: $headerText,
                    headerFontFamily: $headerFontFamily,
                    headerFontWeight: $headerFontWeight,
                    headerFontSize: $headerFontSize,
                    headerAlignment: $headerAlignment,
                    showsHeaderRule: $showsHeaderRule
                )
            }

            ToolSection("Notes", systemImage: "note.text") {
                NoteControls(
                    noteFontFamily: $noteFontFamily,
                    noteFontWeight: $noteFontWeight,
                    noteFontSize: $noteFontSize,
                    noteAlignment: $noteAlignment,
                    notePlacement: $notePlacement,
                    noteTemplatePreset: $noteTemplatePreset,
                    customNoteTemplatePattern: $customNoteTemplatePattern,
                    canApplyTemplate: canApplyNoteTemplate,
                    applyTemplate: applyNoteTemplate,
                    clearNotes: clearNotes
                )
            }
        }
    }
}

private enum InspectorTab: String, CaseIterable, Identifiable {
    case layoutPages
    case headerNotes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .layoutPages: "Layout & Pages"
        case .headerNotes: "Header & Notes"
        }
    }

    var systemImage: String {
        switch self {
        case .layoutPages: "square.grid.2x2"
        case .headerNotes: "textformat"
        }
    }
}
