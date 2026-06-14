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
            }

            if selectedGrid == .custom {
                SettingsRow("Custom Grid", subtitle: "Set the number of image slots on each page.") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            GridDimensionField(title: "Columns", value: $customColumns)
                            GridDimensionField(title: "Rows", value: $customRows)
                        }

                        Text("\(customColumns) x \(customRows), \(customColumns * customRows) slots/page")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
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
            }

            SettingsRow("Margins", subtitle: "Space between the page edge and content.") {
                HStack(spacing: 10) {
                    Slider(value: $pageMargin, in: 0...108, step: 1)
                        .layoutPriority(1)

                    Text("\(Int(pageMargin)) pt")
                        .monospacedDigit()

                    ResetValueButton(title: "Reset margins") {
                        pageMargin = LayoutDefaults.pageMargin
                    }
                }
            }

            SettingsRow("Padding", subtitle: "Space between image tiles.") {
                HStack(spacing: 10) {
                    Slider(value: $imageTilePadding, in: 0...36, step: 1)
                        .layoutPriority(1)

                    Text("\(Int(imageTilePadding)) pt")
                        .monospacedDigit()

                    ResetValueButton(title: "Reset padding") {
                        imageTilePadding = LayoutDefaults.imageTilePadding
                    }
                }
            }
        }
    }
}

private struct GridDimensionField: View {
    let title: String
    @Binding var value: Int

    private var clampedValue: Binding<Int> {
        Binding {
            min(max(value, 1), 12)
        } set: { newValue in
            value = min(max(newValue, 1), 12)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                TextField("", value: clampedValue, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 46)
                    .monospacedDigit()

                Stepper(title, value: clampedValue, in: 1...12)
                    .labelsHidden()
                    .fixedSize()
            }
        }
    }
}
