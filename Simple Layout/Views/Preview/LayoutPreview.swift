//
//  LayoutPreview.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct LayoutPreview: View {
    let dimensions: GridDimensions
    let pageSize: CGSize
    let orientation: PageOrientation
    let cellSpacing: CGFloat
    let imageSlots: [ImageFile?]
    let pageStartIndex: Int
    let pageNumber: Int
    let showsPageNumber: Bool
    let pageNumberPlacement: PageNumberPlacement
    let header: HeaderSettings
    let placeImage: (ImageDragPayload, Int) -> Void
    let removeImage: (Int) -> Void

    private var previewAspectRatio: CGFloat {
        guard pageSize.height > 0 else { return 8.5 / 11.0 }
        return pageSize.width / pageSize.height
    }

    private var previewWidth: CGFloat {
        orientation == .portrait ? 310 : 390
    }

    private var previewScale: CGFloat {
        guard pageSize.width > 0 else { return 1 }
        return previewWidth / pageSize.width
    }

    private var headerPreviewFontSize: CGFloat {
        max(header.clampedFontSize * previewScale, 5)
    }

    private var pageNumberPreviewFontSize: CGFloat {
        max(9 * previewScale, 5)
    }

    private var previewCellSpacing: CGFloat {
        max(cellSpacing * previewScale, 0)
    }

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 14, y: 6)

            VStack(spacing: 10) {
                if header.hasText {
                    Text(header.trimmedText)
                        .font(.system(
                            size: headerPreviewFontSize,
                            weight: header.fontWeight.swiftUIFontWeight,
                            design: header.fontFamily.swiftUIFontDesign
                        ))
                        .multilineTextAlignment(header.alignment.swiftUITextAlignment)
                        .lineLimit(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: header.alignment.swiftUIFrameAlignment)

                    if header.showsRule {
                        Divider()
                    }
                }

                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: previewCellSpacing),
                        count: dimensions.columns
                    ),
                    spacing: previewCellSpacing
                ) {
                    ForEach(0..<dimensions.capacity, id: \.self) { index in
                        PreviewGridSlot(
                            image: imageSlots.indices.contains(index) ? imageSlots[index] : nil,
                            destinationIndex: pageStartIndex + index,
                            placeImage: placeImage,
                            removeImage: removeImage
                        )
                        .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
            .padding(18)
        }
        .overlay(alignment: pageNumberPlacement.swiftUIAlignment) {
            if showsPageNumber {
                Text("\(pageNumber)")
                    .font(.system(size: pageNumberPreviewFontSize, weight: .regular))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .padding(.horizontal, max(36 * previewScale, 12))
                    .padding(.bottom, max(18 * previewScale, 8))
            }
        }
        .aspectRatio(previewAspectRatio, contentMode: .fit)
        .frame(width: previewWidth)
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct PreviewGridSlot: View {
    let image: ImageFile?
    let destinationIndex: Int
    let placeImage: (ImageDragPayload, Int) -> Void
    let removeImage: (Int) -> Void

    @State private var isDropTargeted = false
    @State private var isHovered = false

    var body: some View {
        ZStack {
            if let image {
                PreviewImageCell(url: image.url)
                    .onDrag {
                        let payload = ImageDragPayload(operation: .move, imageID: image.id)
                        return NSItemProvider(object: payload.stringValue as NSString)
                    }
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay {
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.black.opacity(0.08))
                }
            }
        }
        .contentShape(Rectangle())
        .overlay(alignment: .topTrailing) {
            if image != nil && isHovered {
                Button {
                    removeImage(destinationIndex)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 18, height: 18)
                        .background(Color.black.opacity(0.72), in: Circle())
                }
                .buttonStyle(.plain)
                .padding(5)
                .help("Remove image")
            }
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.accentColor, lineWidth: 2)
            }
        }
        .onHover { isHovered = $0 }
        .onDrop(of: [.text], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.canLoadObject(ofClass: NSString.self) }) else {
            return false
        }

        provider.loadObject(ofClass: NSString.self) { object, _ in
            guard
                let item = object as? NSString,
                let payload = ImageDragPayload(stringValue: item as String)
            else { return }

            DispatchQueue.main.async {
                placeImage(payload, destinationIndex)
            }
        }

        return true
    }
}

private struct PreviewImageCell: View {
    let url: URL

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white)

            if let image = loadImage() {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            } else {
                Image(systemName: "photo")
                    .foregroundStyle(.secondary)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.black.opacity(0.1))
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func loadImage() -> NSImage? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        return NSImage(contentsOf: url)
    }
}
