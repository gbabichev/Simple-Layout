//
//  ImageCropEditorSheet.swift
//  Simple Layout
//
//  Created by George Babichev on 6/13/26.
//

import SwiftUI

struct ImageCropEditorSheet: View {
    let image: ImageFile
    let imageScaleMode: ImageScaleMode
    let containerAspectRatio: CGFloat
    let save: (ImageCropAdjustment) -> Void
    let cancel: () -> Void

    @State private var adjustment: ImageCropAdjustment

    init(
        image: ImageFile,
        imageScaleMode: ImageScaleMode,
        containerAspectRatio: CGFloat,
        initialAdjustment: ImageCropAdjustment,
        save: @escaping (ImageCropAdjustment) -> Void,
        cancel: @escaping () -> Void
    ) {
        self.image = image
        self.imageScaleMode = imageScaleMode
        self.containerAspectRatio = containerAspectRatio
        self.save = save
        self.cancel = cancel
        _adjustment = State(initialValue: initialAdjustment)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Adjust Crop")
                .font(.title2)
                .fontWeight(.semibold)

            CropAdjustmentPreview(
                image: image,
                imageScaleMode: imageScaleMode,
                containerAspectRatio: containerAspectRatio,
                adjustment: $adjustment
            )

            VStack(alignment: .leading, spacing: 12) {
                adjustmentSlider(
                    title: "Zoom",
                    valueText: "\(Int((adjustment.zoom * 100).rounded()))%",
                    value: Binding(
                        get: { adjustment.zoom },
                        set: {
                            adjustment = ImageCropAdjustment(
                                zoom: $0,
                                offsetX: adjustment.offsetX,
                                offsetY: adjustment.offsetY
                            )
                        }
                    ),
                    range: ImageCropAdjustment.minimumZoom...ImageCropAdjustment.maximumZoom
                )

                adjustmentSlider(
                    title: "Horizontal",
                    valueText: signedPercent(adjustment.offsetX),
                    value: Binding(
                        get: { adjustment.offsetX },
                        set: {
                            adjustment = ImageCropAdjustment(
                                zoom: adjustment.zoom,
                                offsetX: $0,
                                offsetY: adjustment.offsetY
                            )
                        }
                    ),
                    range: ImageCropAdjustment.minimumOffset...ImageCropAdjustment.maximumOffset
                )

                adjustmentSlider(
                    title: "Vertical",
                    valueText: signedPercent(adjustment.offsetY),
                    value: Binding(
                        get: { adjustment.offsetY },
                        set: {
                            adjustment = ImageCropAdjustment(
                                zoom: adjustment.zoom,
                                offsetX: adjustment.offsetX,
                                offsetY: $0
                            )
                        }
                    ),
                    range: ImageCropAdjustment.minimumOffset...ImageCropAdjustment.maximumOffset
                )
            }

            HStack {
                Button {
                    adjustment = ImageCropAdjustment()
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }

                Spacer()

                Button("Cancel", role: .cancel, action: cancel)

                Button("Done") {
                    save(adjustment)
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 560)
    }

    private func adjustmentSlider(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .frame(width: 84, alignment: .leading)

            Slider(value: value, in: range, step: 0.01)

            Text(valueText)
                .monospacedDigit()
                .frame(width: 52, alignment: .trailing)
        }
    }

    private func signedPercent(_ value: Double) -> String {
        let percent = Int((value * 100).rounded())
        return percent > 0 ? "+\(percent)%" : "\(percent)%"
    }
}

private struct CropAdjustmentPreview: View {
    let image: ImageFile
    let imageScaleMode: ImageScaleMode
    let containerAspectRatio: CGFloat
    @Binding var adjustment: ImageCropAdjustment

    @State private var dragStartAdjustment: ImageCropAdjustment?
    @State private var dragContainerSize = CGSize(width: 1, height: 1)

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color.white)

            if let loadedImage = NSImage(contentsOf: image.url) {
                GeometryReader { proxy in
                    let containerSize = proxy.size
                    let baseDrawSize = previewDrawSize(
                        for: loadedImage.size,
                        in: containerSize,
                        rotationDegrees: image.normalizedRotationDegrees
                    )
                    let adjustedDrawSize = CGSize(
                        width: baseDrawSize.width * CGFloat(adjustment.zoom),
                        height: baseDrawSize.height * CGFloat(adjustment.zoom)
                    )

                    Image(nsImage: loadedImage)
                        .resizable()
                        .frame(width: adjustedDrawSize.width, height: adjustedDrawSize.height)
                        .rotationEffect(.degrees(Double(image.normalizedRotationDegrees)))
                        .offset(
                            x: CGFloat(adjustment.offsetX) * containerSize.width,
                            y: CGFloat(adjustment.offsetY) * containerSize.height
                        )
                        .frame(width: containerSize.width, height: containerSize.height)
                        .clipped()
                        .onAppear {
                            dragContainerSize = containerSize
                        }
                        .onChange(of: containerSize) { _, newSize in
                            dragContainerSize = newSize
                        }
                }
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 42))
                    .foregroundStyle(.secondary)
            }
        }
        .aspectRatio(containerAspectRatio, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .frame(height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
        }
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .onChanged { value in
                    if dragStartAdjustment == nil {
                        dragStartAdjustment = adjustment
                    }

                    guard let dragStartAdjustment else { return }
                    let width = max(dragContainerSize.width, 1)
                    let height = max(dragContainerSize.height, 1)
                    adjustment = ImageCropAdjustment(
                        zoom: dragStartAdjustment.zoom,
                        offsetX: dragStartAdjustment.offsetX + Double(value.translation.width / width),
                        offsetY: dragStartAdjustment.offsetY + Double(value.translation.height / height)
                    )
                }
                .onEnded { _ in
                    dragStartAdjustment = nil
                }
        )
    }

    private func previewDrawSize(
        for imageSize: CGSize,
        in containerSize: CGSize,
        rotationDegrees: Int
    ) -> CGSize {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return containerSize
        }

        let rotatedImageSize = rotatedSize(for: imageSize, rotationDegrees: rotationDegrees)
        let scale: CGFloat
        switch imageScaleMode {
        case .fit:
            scale = min(
                containerSize.width / rotatedImageSize.width,
                containerSize.height / rotatedImageSize.height
            )
        case .fill:
            scale = max(
                containerSize.width / rotatedImageSize.width,
                containerSize.height / rotatedImageSize.height
            )
        }
        let rotatedDrawSize = CGSize(
            width: rotatedImageSize.width * scale,
            height: rotatedImageSize.height * scale
        )

        if rotationDegrees == 90 || rotationDegrees == 270 {
            return CGSize(width: rotatedDrawSize.height, height: rotatedDrawSize.width)
        }

        return rotatedDrawSize
    }

    private func rotatedSize(for imageSize: CGSize, rotationDegrees: Int) -> CGSize {
        if rotationDegrees == 90 || rotationDegrees == 270 {
            return CGSize(width: imageSize.height, height: imageSize.width)
        }

        return imageSize
    }
}
