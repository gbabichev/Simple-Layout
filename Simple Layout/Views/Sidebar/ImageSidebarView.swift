//
//  ImageSidebarView.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct ImageSidebarView: View {
    let items: [ImageSidebarItem]
    let canMoveUp: (Int) -> Bool
    let canMoveDown: (Int) -> Bool
    let moveUp: (Int) -> Void
    let moveDown: (Int) -> Void
    let rotate: (Int) -> Void
    let rotateLibraryImage: (ImageFile.ID) -> Void
    let remove: (Int) -> Void
    let removeLibraryImage: (ImageFile.ID) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if items.isEmpty {
                ContentUnavailableView(
                    "No Images",
                    systemImage: "photo.on.rectangle.angled"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(items) { item in
                        ImageRow(
                            item: item,
                            canMoveUp: item.primarySlotIndex.map(canMoveUp) ?? false,
                            canMoveDown: item.primarySlotIndex.map(canMoveDown) ?? false,
                            moveUp: {
                                guard let slotIndex = item.primarySlotIndex else { return }
                                moveUp(slotIndex)
                            },
                            moveDown: {
                                guard let slotIndex = item.primarySlotIndex else { return }
                                moveDown(slotIndex)
                            },
                            rotate: {
                                if let slotIndex = item.primarySlotIndex {
                                    rotate(slotIndex)
                                } else {
                                    rotateLibraryImage(item.image.id)
                                }
                            },
                            remove: {
                                if let slotIndex = item.primarySlotIndex {
                                    remove(slotIndex)
                                } else {
                                    removeLibraryImage(item.image.id)
                                }
                            }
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
                Text(footerSummary)
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding(20)
        }
    }

    private var footerSummary: String {
        let placedCount = items.filter(\.isPlaced).count
        let photoLabel = items.count == 1 ? "photo" : "photos"

        return "\(placedCount) used / \(items.count) \(photoLabel)"
    }
}
