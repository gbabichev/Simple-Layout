//
//  ImageRow.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct ImageRow: View {
    let item: ImageSidebarItem
    let canMoveUp: Bool
    let canMoveDown: Bool
    let moveUp: () -> Void
    let moveDown: () -> Void
    let rotate: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            ThumbnailView(image: item.image)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.image.url.deletingPathExtension().lastPathComponent)
                    .lineLimit(1)

                HStack(spacing: 5) {
                    Image(systemName: item.isPlaced ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(item.isPlaced ? .green : .secondary.opacity(0.55))

                    Text(item.placementSummary)
                        .lineLimit(1)
                }
                .font(.caption)
                .foregroundStyle(item.isPlaced ? .secondary : .tertiary)
            }

            Spacer()

            HStack(spacing: 4) {
                Button(action: moveUp) {
                    Image(systemName: "chevron.up")
                }
                .disabled(!canMoveUp)
                .help("Move up")

                Button(action: moveDown) {
                    Image(systemName: "chevron.down")
                }
                .disabled(!canMoveDown)
                .help("Move down")

                Button(action: rotate) {
                    Image(systemName: "rotate.right")
                }
                .help("Rotate")

                Button(action: remove) {
                    Image(systemName: "trash")
                }
                .help(item.isPlaced ? "Remove from page" : "Remove from sidebar")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onDrag {
            let payload = ImageDragPayload(operation: .copy, imageID: item.image.id)
            return NSItemProvider(object: payload.stringValue as NSString)
        }
    }
}

private struct ThumbnailView: View {
    let image: ImageFile

    var body: some View {
        Group {
            if let thumbnail = loadImage() {
                Image(nsImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .rotationEffect(.degrees(Double(image.normalizedRotationDegrees)))
            } else {
                ZStack {
                    Color(nsColor: .quaternaryLabelColor)
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func loadImage() -> NSImage? {
        return NSImage(contentsOf: image.url)
    }
}
