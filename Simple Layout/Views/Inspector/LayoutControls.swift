//
//  LayoutControls.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct LayoutControls: View {
    @Binding var selectedGrid: GridPreset
    @Binding var customColumns: Int
    @Binding var customRows: Int
    @Binding var imageTilePadding: Double
    @Binding var pageMargin: Double
    @Binding var imageScaleMode: ImageScaleMode

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsRow("Preset", subtitle: "Choose how images are arranged on each page.") {
                Picker("Layout", selection: $selectedGrid) {
                    ForEach(GridPreset.allCases) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 132)
            }

            if selectedGrid == .custom {
                SettingsRow("Custom Grid", subtitle: "Set the number of image slots on each page.") {
                    VStack(alignment: .leading, spacing: 8) {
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

            SettingsRow("Image Fit", subtitle: imageScaleMode.subtitle) {
                Picker("Image Fit", selection: $imageScaleMode) {
                    ForEach(ImageScaleMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 132)
            }

            SettingsRow("Margins", subtitle: "Space between the page edge and content.") {
                HStack(spacing: 10) {
                    Slider(value: $pageMargin, in: 0...108, step: 1)
                        .frame(width: 156)

                    Text("\(Int(pageMargin)) pt")
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)

                    ResetValueButton(title: "Reset margins") {
                        pageMargin = LayoutDefaults.pageMargin
                    }
                }
            }

            SettingsRow("Padding", subtitle: "Space between image tiles.") {
                HStack(spacing: 10) {
                    Slider(value: $imageTilePadding, in: 0...36, step: 1)
                        .frame(width: 156)

                    Text("\(Int(imageTilePadding)) pt")
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)

                    ResetValueButton(title: "Reset padding") {
                        imageTilePadding = LayoutDefaults.imageTilePadding
                    }
                }
            }
        }
    }
}
