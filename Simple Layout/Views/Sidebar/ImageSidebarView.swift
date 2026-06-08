//
//  ImageSidebarView.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct ImageSidebarView: View {
    let placements: [ImagePlacement]
    let canMoveUp: (Int) -> Bool
    let canMoveDown: (Int) -> Bool
    let moveUp: (Int) -> Void
    let moveDown: (Int) -> Void
    let rotate: (Int) -> Void
    let remove: (Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if placements.isEmpty {
                ContentUnavailableView(
                    "No Images",
                    systemImage: "photo.on.rectangle.angled"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(placements) { placement in
                        ImageRow(
                            image: placement.image,
                            slotIndex: placement.slotIndex,
                            canMoveUp: canMoveUp(placement.slotIndex),
                            canMoveDown: canMoveDown(placement.slotIndex),
                            moveUp: { moveUp(placement.slotIndex) },
                            moveDown: { moveDown(placement.slotIndex) },
                            rotate: { rotate(placement.slotIndex) },
                            remove: { remove(placement.slotIndex) }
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
                Text("\(placements.count) selected")
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding(20)
        }
    }
}
