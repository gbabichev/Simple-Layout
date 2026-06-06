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

    var body: some View {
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

            SettingsRow("Padding", subtitle: "Space between image tiles.") {
                HStack(spacing: 12) {
                    Slider(value: $imageTilePadding, in: 0...36, step: 1)
                        .frame(width: 200)

                    Text("\(Int(imageTilePadding)) pt")
                        .monospacedDigit()
                        .frame(width: 48, alignment: .trailing)
                }
            }
        }
    }
}
