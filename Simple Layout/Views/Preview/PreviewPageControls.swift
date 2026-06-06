//
//  PreviewPageControls.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct PreviewPageControls: View {
    let activePageIndex: Int
    let pageCount: Int
    let previousPage: () -> Void
    let nextPage: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text("Preview page \(activePageIndex + 1) of \(pageCount)")
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Spacer()

            Button {
                previousPage()
            } label: {
                Image(systemName: "chevron.left")
            }
            .help("Previous page")
            .disabled(activePageIndex == 0)

            Button {
                nextPage()
            } label: {
                Image(systemName: "chevron.right")
            }
            .help("Next page")
            .disabled(activePageIndex >= pageCount - 1)
        }
        .buttonStyle(.bordered)
        .frame(maxWidth: 420)
    }
}
