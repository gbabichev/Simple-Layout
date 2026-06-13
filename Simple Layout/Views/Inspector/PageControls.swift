//
//  PageControls.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct PageControls: View {
    @Binding var selectedPageSize: PageSizePreset
    @Binding var customPageWidth: Double
    @Binding var customPageHeight: Double
    @Binding var orientation: PageOrientation
    @Binding var showsPageNumbers: Bool
    @Binding var pageNumberPlacement: PageNumberPlacement
    @Binding var pdfCompression: PDFCompressionPreset

    let pageSizeDescription: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsRow("Sheet Size", subtitle: pageSizeDescription) {
                Picker("Page", selection: $selectedPageSize) {
                    ForEach(PageSizePreset.allCases) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .frame(width: 220)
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
                .frame(width: 196)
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
                    .frame(width: 220)
                }
            }

            SettingsRow("PDF Compression", subtitle: pdfCompression.subtitle) {
                Picker("PDF Compression", selection: $pdfCompression) {
                    ForEach(PDFCompressionPreset.allCases) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 148)
            }
        }
    }
}
