//
//  NoteControls.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct NoteControls: View {
    @Binding var noteFontFamily: HeaderFontFamily
    @Binding var noteFontWeight: HeaderFontWeight
    @Binding var noteFontSize: Double
    @Binding var noteAlignment: HeaderAlignment

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            InspectorGroup("Typography") {
                VStack(alignment: .leading, spacing: 10) {
                    SettingsRow("Font", subtitle: "Select the system font design and weight.") {
                        HStack(spacing: 10) {
                            Picker("Family", selection: $noteFontFamily) {
                                ForEach(HeaderFontFamily.allCases) { family in
                                    Text(family.label).tag(family)
                                }
                            }
                            .frame(width: 160)

                            Picker("Weight", selection: $noteFontWeight) {
                                ForEach(HeaderFontWeight.allCases) { weight in
                                    Text(weight.label).tag(weight)
                                }
                            }
                            .frame(width: 138)
                        }
                    }

                    ControlRow("Size") {
                        HStack(spacing: 12) {
                            Slider(value: $noteFontSize, in: 6...36, step: 1)
                                .frame(width: 240)

                            Text("\(Int(noteFontSize)) pt")
                                .monospacedDigit()
                                .frame(width: 54, alignment: .trailing)

                            ResetValueButton(title: "Reset note font size") {
                                noteFontSize = LayoutDefaults.noteFontSize
                            }
                        }
                    }
                }
            }

            InspectorGroup("Placement") {
                SettingsRow("Alignment", subtitle: noteAlignment.label) {
                    Picker("Alignment", selection: $noteAlignment) {
                        ForEach(HeaderAlignment.allCases) { alignment in
                            Label(alignment.label, systemImage: alignment.systemImage)
                                .tag(alignment)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 240)
                }
            }
        }
    }
}
