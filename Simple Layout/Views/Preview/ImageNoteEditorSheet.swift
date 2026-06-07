//
//  ImageNoteEditorSheet.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct ImageNoteEditorSheet: View {
    let save: (String) -> Void
    let remove: () -> Void
    let cancel: () -> Void

    @State private var note: String

    init(
        initialNote: String,
        save: @escaping (String) -> Void,
        remove: @escaping () -> Void,
        cancel: @escaping () -> Void
    ) {
        self.save = save
        self.remove = remove
        self.cancel = cancel
        _note = State(initialValue: initialNote)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Image Note")
                .font(.headline)

            TextEditor(text: $note)
                .font(.body)
                .scrollContentBackground(.hidden)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.25))
                }
                .frame(height: 96)

            HStack {
                Button("Remove Note", role: .destructive) {
                    remove()
                }
                .disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Spacer()

                Button("Cancel") {
                    cancel()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    save(note)
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 380)
    }
}
