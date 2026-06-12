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
    @Binding var noteTemplatePreset: NoteTemplatePreset
    @Binding var customNoteTemplatePattern: String

    let canApplyTemplate: Bool
    let applyTemplate: () -> Void
    let clearNotes: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            InspectorGroup("Templates") {
                VStack(alignment: .leading, spacing: 10) {
                    SettingsRow("Preset", subtitle: noteTemplateSubtitle) {
                        Picker("Preset", selection: $noteTemplatePreset) {
                            ForEach(NoteTemplatePreset.allCases) { preset in
                                Text(preset.label).tag(preset)
                            }
                        }
                        .frame(width: 240)
                    }

                    if noteTemplatePreset == .custom {
                        SettingsRow("Pattern", subtitle: "{n}, {A}, {page}, {slot}, {row}, {col}") {
                            TextField("Step {n}", text: $customNoteTemplatePattern)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 240)
                        }
                    }

                    ControlRow("Apply") {
                        HStack(spacing: 10) {
                            Button {
                                applyTemplate()
                            } label: {
                                Label("Apply Template", systemImage: "wand.and.stars")
                            }
                            .disabled(!canApplyTemplate)

                            Button(role: .destructive) {
                                clearNotes()
                            } label: {
                                Label("Clear Notes", systemImage: "xmark.circle")
                            }
                            .disabled(!canApplyTemplate)
                        }
                    }
                }
            }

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

    private var noteTemplateSubtitle: String {
        switch noteTemplatePreset {
        case .custom:
            "Use a custom note pattern."
        default:
            noteTemplatePreset.pattern
        }
    }
}
