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
    @Binding var noteTemplatePreset: NoteTemplatePreset
    @Binding var customNoteTemplatePattern: String

    let canApplyNoteTemplate: Bool
    let pageSizeDescription: String
    let applyNoteTemplate: () -> Void
    let clearNotes: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ToolSection("Layout", systemImage: "square.grid.2x2") {
                    LayoutControls(
                        selectedGrid: $selectedGrid,
                        customColumns: $customColumns,
                        customRows: $customRows,
                        imageTilePadding: $imageTilePadding,
                        pageMargin: $pageMargin,
                        imageScaleMode: $imageScaleMode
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
                        noteTemplatePreset: $noteTemplatePreset,
                        customNoteTemplatePattern: $customNoteTemplatePattern,
                        canApplyTemplate: canApplyNoteTemplate,
                        applyTemplate: applyNoteTemplate,
                        clearNotes: clearNotes
                    )
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 420, idealWidth: 520, maxWidth: .infinity, alignment: .leading)
    }
}
