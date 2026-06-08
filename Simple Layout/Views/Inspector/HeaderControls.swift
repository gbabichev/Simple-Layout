//
//  HeaderControls.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct HeaderControls: View {
    @Binding var headerText: String
    @Binding var headerFontFamily: HeaderFontFamily
    @Binding var headerFontWeight: HeaderFontWeight
    @Binding var headerFontSize: Double
    @Binding var headerAlignment: HeaderAlignment
    @Binding var showsHeaderRule: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            InspectorGroup("Text") {
                HeaderTextEditor(text: $headerText)
            }

            InspectorGroup("Typography") {
                VStack(alignment: .leading, spacing: 10) {
                    SettingsRow("Font", subtitle: "Select the system font design and weight.") {
                        HStack(spacing: 10) {
                            Picker("Family", selection: $headerFontFamily) {
                                ForEach(HeaderFontFamily.allCases) { family in
                                    Text(family.label).tag(family)
                                }
                            }
                            .frame(width: 160)

                            Picker("Weight", selection: $headerFontWeight) {
                                ForEach(HeaderFontWeight.allCases) { weight in
                                    Text(weight.label).tag(weight)
                                }
                            }
                            .frame(width: 138)
                        }
                    }

                    ControlRow("Size") {
                        HStack(spacing: 12) {
                            Slider(value: $headerFontSize, in: 8...72, step: 1)
                                .frame(width: 240)

                            Text("\(Int(headerFontSize)) pt")
                                .monospacedDigit()
                                .frame(width: 54, alignment: .trailing)

                            ResetValueButton(title: "Reset header font size") {
                                headerFontSize = LayoutDefaults.headerFontSize
                            }
                        }
                    }
                }
            }

            InspectorGroup("Placement") {
                SettingsRow("Alignment", subtitle: headerAlignment.label) {
                    Picker("Alignment", selection: $headerAlignment) {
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

            InspectorGroup("Options") {
                SettingsRow("Header Rule", subtitle: "Draw a line below the header text.") {
                    Toggle("", isOn: $showsHeaderRule)
                        .toggleStyle(.switch)
                }
            }
        }
    }
}
