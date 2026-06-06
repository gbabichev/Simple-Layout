//
//  ImageSidebarView.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct ImageSidebarView: View {
    let images: [ImageFile]
    let moveUp: (Int) -> Void
    let moveDown: (Int) -> Void
    let remove: (Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if images.isEmpty {
                ContentUnavailableView(
                    "No Images",
                    systemImage: "photo.on.rectangle.angled"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(Array(images.enumerated()), id: \.element.id) { index, image in
                        ImageRow(
                            image: image,
                            index: index,
                            canMoveUp: index > 0,
                            canMoveDown: index < images.count - 1,
                            moveUp: { moveUp(index) },
                            moveDown: { moveDown(index) },
                            remove: { remove(index) }
                        )
                        .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }

            Divider()

            HStack {
                Text("\(images.count) selected")
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding(20)
        }
    }
}
