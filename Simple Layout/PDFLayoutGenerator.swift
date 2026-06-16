//
//  PDFLayoutGenerator.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

nonisolated struct PDFExportSettings: Sendable {
    let columns: Int
    let rows: Int
    let pageSize: CGSize
    let cellSpacing: CGFloat
    let margin: CGFloat
    let imageScaleMode: ImageScaleMode
    let showsPageNumbers: Bool
    let pageNumberPlacement: PageNumberPlacement
    let pageNumberStart: Int
    let imageCompression: PDFCompressionPreset
    let header: HeaderSettings
    let note: NoteSettings

    let minimumHeaderHeight: CGFloat = 40
    let headerSpacing: CGFloat = 16
    let pageNumberFontSize: CGFloat = 9
    let imageTilePadding: CGFloat = 6
    let imageNoteHorizontalPadding: CGFloat = 8
    let imageNoteVerticalPadding: CGFloat = 6
    let imageNoteGap: CGFloat = 6

    var capacity: Int {
        columns * rows
    }
}

nonisolated struct PDFExportProgress: Equatable, Sendable {
    let completedImages: Int
    let totalImages: Int
    let completedPages: Int
    let totalPages: Int

    var fractionCompleted: Double {
        guard totalImages > 0 else { return 0 }
        return min(max(Double(completedImages) / Double(totalImages), 0), 1)
    }
}

nonisolated enum PDFLayoutGenerator {
    private static let pageTextColor = NSColor(calibratedWhite: 0.45, alpha: 1)
    private static let pageChromeInset: CGFloat = 18
    private static let headerRuleGap: CGFloat = 4
    private static let headerToContentGap: CGFloat = 8
    private static let pageNumberToContentGap: CGFloat = 4

    static func export(
        imageSlots: [PDFImageSlot?],
        settings: PDFExportSettings,
        outputURL: URL,
        progressHandler: (@Sendable (PDFExportProgress) -> Void)? = nil
    ) throws {
        guard imageSlots.contains(where: { $0 != nil }) else {
            throw PDFLayoutError.noImages
        }

        guard settings.columns > 0, settings.rows > 0, settings.capacity > 0 else {
            throw PDFLayoutError.invalidGrid
        }

        guard settings.pageSize.width > 0, settings.pageSize.height > 0 else {
            throw PDFLayoutError.invalidPageSize
        }

        let pageImageSlots = imageSlots.chunked(into: settings.capacity)
        let totalPages = pageImageSlots.count
        let totalImages = imageSlots.reduce(0) { count, imageSlot in
            imageSlot == nil ? count : count + 1
        }
        var completedImages = 0
        var lastProgressReportTime = 0.0
        func reportProgress(completedPages: Int, force: Bool = false) {
            guard let progressHandler else { return }

            let now = Date.timeIntervalSinceReferenceDate
            let isComplete = completedImages >= totalImages
            guard force || isComplete || now - lastProgressReportTime >= 0.15 else { return }

            lastProgressReportTime = now
            progressHandler(PDFExportProgress(
                completedImages: completedImages,
                totalImages: totalImages,
                completedPages: completedPages,
                totalPages: totalPages
            ))
        }
        reportProgress(completedPages: 0, force: true)

        var mediaBox = CGRect(origin: .zero, size: settings.pageSize)
        guard let context = unsafe CGContext(outputURL as CFURL, mediaBox: &mediaBox, nil) else {
            throw PDFLayoutError.couldNotCreatePDF
        }

        defer {
            context.closePDF()
        }

        for (pageIndex, pageImageSlots) in pageImageSlots.enumerated() {
            try Task.checkCancellation()
            context.beginPDFPage(nil)
            do {
                drawPageBackground(in: context, pageRect: mediaBox)
                try drawPage(
                    imageSlots: pageImageSlots,
                    pageNumber: settings.pageNumberStart + pageIndex,
                    settings: settings,
                    context: context,
                    pageRect: mediaBox
                ) {
                    completedImages += 1
                    reportProgress(completedPages: pageIndex)
                }
                context.endPDFPage()
            } catch {
                context.endPDFPage()
                throw error
            }

            reportProgress(
                completedPages: pageIndex + 1,
                force: pageIndex + 1 == totalPages
            )
        }
    }

    private static func drawPage(
        imageSlots: [PDFImageSlot?],
        pageNumber: Int,
        settings: PDFExportSettings,
        context: CGContext,
        pageRect: CGRect,
        imageProgressHandler: (() -> Void)? = nil
    ) throws {
        let graphicsContext = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphicsContext
        defer { NSGraphicsContext.restoreGraphicsState() }

        let pageMargin = max(settings.margin, 0)
        let contentWidth = pageRect.width - pageMargin * 2
        var gridTop = pageRect.maxY - pageMargin
        let pageNumberBandHeight = settings.showsPageNumbers
            ? pageChromeInset + settings.pageNumberFontSize + 4 + pageNumberToContentGap
            : 0
        let gridBottom = max(pageMargin, pageNumberBandHeight)

        if settings.header.hasText {
            let headerHorizontalInset = min(pageChromeInset, pageRect.width / 2)
            let headerContentWidth = max(pageRect.width - headerHorizontalInset * 2, 1)
            let attributes = headerAttributes(for: settings.header)
            let measuredHeight = measuredHeaderHeight(
                for: settings.header.trimmedText,
                width: headerContentWidth,
                minimumHeight: 0,
                attributes: attributes
            )
            let topInset = min(pageChromeInset, pageRect.height / 2)
            let ruleGap = settings.header.showsRule ? headerRuleGap : 0
            let requiredTopBand = topInset
                + measuredHeight
                + ruleGap
                + headerToContentGap
            gridTop = min(gridTop, pageRect.maxY - requiredTopBand)

            let headerY = pageRect.maxY - topInset - measuredHeight
            let headerRect = CGRect(
                x: headerHorizontalInset,
                y: headerY,
                width: headerContentWidth,
                height: measuredHeight
            )
            drawHeader(settings.header.trimmedText, in: headerRect, attributes: attributes)
            if settings.header.showsRule {
                drawHeaderRule(
                    at: headerY - headerRuleGap,
                    pageRect: pageRect,
                    margin: headerHorizontalInset
                )
            }
        }

        let gridRect = CGRect(
            x: pageMargin,
            y: gridBottom,
            width: contentWidth,
            height: gridTop - gridBottom
        )

        guard gridRect.width > 0, gridRect.height > 0 else {
            throw PDFLayoutError.pageTooSmall
        }

        let totalHorizontalSpacing = CGFloat(settings.columns - 1) * settings.cellSpacing
        let totalVerticalSpacing = CGFloat(settings.rows - 1) * settings.cellSpacing
        let cellWidth = (gridRect.width - totalHorizontalSpacing) / CGFloat(settings.columns)
        let cellHeight = (gridRect.height - totalVerticalSpacing) / CGFloat(settings.rows)

        guard cellWidth > 0, cellHeight > 0 else {
            throw PDFLayoutError.pageTooSmall
        }

        for (index, imageSlot) in imageSlots.enumerated() {
            guard let imageSlot else { continue }
            try Task.checkCancellation()

            let column = index % settings.columns
            let row = index / settings.columns
            let cellRect = CGRect(
                x: gridRect.minX + CGFloat(column) * (cellWidth + settings.cellSpacing),
                y: gridRect.maxY - CGFloat(row + 1) * cellHeight - CGFloat(row) * settings.cellSpacing,
                width: cellWidth,
                height: cellHeight
            )

            let imageRect = imageRect(for: imageSlot, in: cellRect, settings: settings)
            try drawImage(
                imageSlot,
                in: imageRect,
                settings: settings
            )
            try Task.checkCancellation()
            imageProgressHandler?()
            if imageSlot.hasNote {
                drawImageNote(imageSlot.trimmedNote, in: cellRect, settings: settings)
            }
        }

        if settings.showsPageNumbers {
            drawPageNumber(pageNumber, settings: settings, pageRect: pageRect)
        }
    }

    private static func drawPageBackground(in context: CGContext, pageRect: CGRect) {
        context.setFillColor(NSColor.white.cgColor)
        context.fill(pageRect)
    }

    private static func headerAttributes(for header: HeaderSettings) -> [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = header.alignment.nsTextAlignment
        paragraphStyle.lineBreakMode = .byWordWrapping

        return [
            .font: font(for: header),
            .foregroundColor: pageTextColor,
            .paragraphStyle: paragraphStyle
        ]
    }

    private static func font(for header: HeaderSettings) -> NSFont {
        let baseFont = NSFont.systemFont(
            ofSize: header.clampedFontSize,
            weight: header.fontWeight.nsFontWeight
        )

        guard
            let descriptor = baseFont.fontDescriptor.withDesign(header.fontFamily.nsFontDesign),
            let font = NSFont(descriptor: descriptor, size: header.clampedFontSize)
        else {
            return baseFont
        }

        return font
    }

    private static func font(for note: NoteSettings) -> NSFont {
        let baseFont = NSFont.systemFont(
            ofSize: note.clampedFontSize,
            weight: note.fontWeight.nsFontWeight
        )

        guard
            let descriptor = baseFont.fontDescriptor.withDesign(note.fontFamily.nsFontDesign),
            let font = NSFont(descriptor: descriptor, size: note.clampedFontSize)
        else {
            return baseFont
        }

        return font
    }

    private static func measuredHeaderHeight(
        for text: String,
        width: CGFloat,
        minimumHeight: CGFloat,
        attributes: [NSAttributedString.Key: Any]
    ) -> CGFloat {
        let attributedHeader = NSAttributedString(string: text, attributes: attributes)
        let textBounds = attributedHeader.boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        )

        return max(minimumHeight, ceil(textBounds.height) + 4)
    }

    private static func drawHeader(
        _ header: String,
        in rect: CGRect,
        attributes: [NSAttributedString.Key: Any]
    ) {
        let attributedHeader = NSAttributedString(string: header, attributes: attributes)
        let textBounds = attributedHeader.boundingRect(
            with: CGSize(width: rect.width, height: rect.height),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        )
        let drawRect = CGRect(
            x: rect.minX,
            y: rect.midY - ceil(textBounds.height) / 2,
            width: rect.width,
            height: ceil(textBounds.height) + 2
        )

        attributedHeader.draw(with: drawRect, options: [.usesLineFragmentOrigin, .usesFontLeading])
    }

    private static func drawHeaderRule(at y: CGFloat, pageRect: CGRect, margin: CGFloat) {
        NSColor.black.setStroke()
        let rule = NSBezierPath()
        rule.lineWidth = 0.5
        rule.move(to: CGPoint(x: margin, y: y))
        rule.line(to: CGPoint(x: pageRect.maxX - margin, y: y))
        rule.stroke()
    }

    private static func drawPageNumber(
        _ pageNumber: Int,
        settings: PDFExportSettings,
        pageRect: CGRect
    ) {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = settings.pageNumberPlacement.nsTextAlignment

        let attributedPageNumber = NSAttributedString(
            string: "\(pageNumber)",
            attributes: [
                .font: NSFont.systemFont(ofSize: settings.pageNumberFontSize, weight: .regular),
                .foregroundColor: pageTextColor,
                .paragraphStyle: paragraphStyle
            ]
        )
        let drawRect = CGRect(
            x: pageChromeInset,
            y: pageChromeInset,
            width: max(pageRect.width - pageChromeInset * 2, 1),
            height: settings.pageNumberFontSize + 4
        )

        attributedPageNumber.draw(with: drawRect, options: [.usesLineFragmentOrigin, .usesFontLeading])
    }

    private static func drawImageNote(
        _ note: String,
        in cellRect: CGRect,
        settings: PDFExportSettings
    ) {
        let attributes = noteAttributes(for: settings.note)
        let noteLayout = imageNoteLayout(for: note, in: cellRect, settings: settings, attributes: attributes)

        let drawRect = CGRect(
            x: noteLayout.noteRect.minX + settings.imageNoteHorizontalPadding,
            y: noteLayout.noteRect.maxY - settings.imageNoteVerticalPadding - noteLayout.textHeight,
            width: noteLayout.textWidth,
            height: noteLayout.textHeight
        )
        let attributedNote = NSAttributedString(string: note, attributes: attributes)
        attributedNote.draw(with: drawRect, options: [.usesLineFragmentOrigin, .usesFontLeading])
    }

    private static func imageRect(
        for imageSlot: PDFImageSlot,
        in cellRect: CGRect,
        settings: PDFExportSettings
    ) -> CGRect {
        let tileRect = cellRect.insetBy(dx: settings.imageTilePadding, dy: settings.imageTilePadding)
        guard imageSlot.hasNote else { return tileRect }

        let noteLayout = imageNoteLayout(for: imageSlot.trimmedNote, in: cellRect, settings: settings)
        switch settings.note.placement {
        case .top:
            let imageMaxY = noteLayout.noteRect.minY - settings.imageNoteGap
            return CGRect(
                x: tileRect.minX,
                y: tileRect.minY,
                width: tileRect.width,
                height: max(imageMaxY - tileRect.minY, 1)
            )
        case .bottom:
            let imageMinY = noteLayout.noteRect.maxY + settings.imageNoteGap
            return CGRect(
                x: tileRect.minX,
                y: imageMinY,
                width: tileRect.width,
                height: max(tileRect.maxY - imageMinY, 1)
            )
        }
    }

    private static func imageNoteLayout(
        for note: String,
        in cellRect: CGRect,
        settings: PDFExportSettings,
        attributes: [NSAttributedString.Key: Any]? = nil
    ) -> PDFImageNoteLayout {
        let attributes = attributes ?? noteAttributes(for: settings.note)
        let tileRect = cellRect.insetBy(dx: settings.imageTilePadding, dy: settings.imageTilePadding)
        let textWidth = max(tileRect.width - settings.imageNoteHorizontalPadding * 2, 1)
        let attributedNote = NSAttributedString(string: note, attributes: attributes)
        let textBounds = attributedNote.boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        )
        let maximumNoteBlockHeight = max(tileRect.height * 0.35, 1)
        let maximumTextHeight = max(
            maximumNoteBlockHeight - settings.imageNoteVerticalPadding * 2,
            1
        )
        let textHeight = min(ceil(textBounds.height) + 2, maximumTextHeight)
        let noteHeight = min(
            textHeight + settings.imageNoteVerticalPadding * 2,
            maximumNoteBlockHeight
        )
        let noteY: CGFloat
        switch settings.note.placement {
        case .top:
            noteY = tileRect.maxY - noteHeight
        case .bottom:
            noteY = tileRect.minY
        }
        let noteRect = CGRect(x: tileRect.minX, y: noteY, width: tileRect.width, height: noteHeight)

        return PDFImageNoteLayout(
            noteRect: noteRect,
            textWidth: textWidth,
            textHeight: textHeight
        )
    }

    private static func noteAttributes(for note: NoteSettings) -> [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = note.alignment.nsTextAlignment
        paragraphStyle.lineBreakMode = .byWordWrapping

        return [
            .font: font(for: note),
            .foregroundColor: NSColor.black,
            .paragraphStyle: paragraphStyle
        ]
    }

    private static func drawImage(
        _ imageSlot: PDFImageSlot,
        in cellRect: CGRect,
        settings: PDFExportSettings
    ) throws {
        let imageURL = imageSlot.url

        guard let image = NSImage(contentsOf: imageURL), image.size.width > 0, image.size.height > 0 else {
            throw PDFLayoutError.couldNotLoadImage(imageURL.lastPathComponent)
        }

        let rotationDegrees = imageSlot.normalizedRotationDegrees
        let rotatedSize = rotatedImageSize(image.size, rotationDegrees: rotationDegrees)
        let baseDrawRect = aspectRect(for: rotatedSize, in: cellRect, mode: settings.imageScaleMode)
        let drawRect = adjustedImageDrawRect(
            baseDrawRect,
            in: cellRect,
            adjustment: imageSlot.cropAdjustment
        )
        let unrotatedDrawSize = unrotatedDrawSize(for: drawRect.size, rotationDegrees: rotationDegrees)
        let outputImage = optimizedImage(
            at: imageURL,
            targetPointSize: unrotatedDrawSize,
            compression: settings.imageCompression
        ) ?? image

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        NSBezierPath(rect: cellRect).addClip()

        if rotationDegrees == 0 {
            outputImage.draw(
                in: drawRect,
                from: .zero,
                operation: .sourceOver,
                fraction: 1.0,
                respectFlipped: false,
                hints: [.interpolation: NSImageInterpolation.high]
            )
            return
        }

        let transform = NSAffineTransform()
        transform.translateX(by: drawRect.midX, yBy: drawRect.midY)
        transform.rotate(byDegrees: -CGFloat(rotationDegrees))
        transform.concat()

        let rotatedDrawRect = CGRect(
            x: -unrotatedDrawSize.width / 2,
            y: -unrotatedDrawSize.height / 2,
            width: unrotatedDrawSize.width,
            height: unrotatedDrawSize.height
        )
        outputImage.draw(
            in: rotatedDrawRect,
            from: .zero,
            operation: .sourceOver,
            fraction: 1.0,
            respectFlipped: false,
            hints: [.interpolation: NSImageInterpolation.high]
        )
    }

    private static func optimizedImage(
        at imageURL: URL,
        targetPointSize: CGSize,
        compression: PDFCompressionPreset
    ) -> NSImage? {
        guard let maximumDPI = compression.maximumDPI else { return nil }

        let targetMaxPixelSize = max(targetPointSize.width, targetPointSize.height) / 72 * maximumDPI
        let requestedMaxPixelSize = max(1, Int(ceil(targetMaxPixelSize)))

        guard let source = CGImageSourceCreateWithURL(imageURL as CFURL, nil) else {
            return nil
        }

        let thumbnailMaxPixelSize = min(
            requestedMaxPixelSize,
            sourceMaximumPixelSize(from: source) ?? requestedMaxPixelSize
        )

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: thumbnailMaxPixelSize
        ]

        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            thumbnailOptions as CFDictionary
        ) else {
            return nil
        }

        guard let jpegData = flattenedJPEGData(
            from: thumbnail,
            quality: compression.jpegQuality
        ) else {
            return NSImage(cgImage: thumbnail, size: .zero)
        }

        return NSImage(data: jpegData)
    }

    private static func sourceMaximumPixelSize(from source: CGImageSource) -> Int? {
        guard
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int
        else {
            return nil
        }

        return max(width, height)
    }

    private static func flattenedJPEGData(from image: CGImage, quality: CGFloat) -> Data? {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0 else { return nil }

        guard let bitmapContext = unsafe CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else {
            return nil
        }

        let drawRect = CGRect(x: 0, y: 0, width: width, height: height)
        bitmapContext.setFillColor(NSColor.white.cgColor)
        bitmapContext.fill(drawRect)
        bitmapContext.draw(image, in: drawRect)

        guard let flattenedImage = bitmapContext.makeImage() else {
            return nil
        }

        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }

        let destinationOptions = [
            kCGImageDestinationLossyCompressionQuality: min(max(quality, 0), 1)
        ] as CFDictionary

        CGImageDestinationAddImage(destination, flattenedImage, destinationOptions)
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }

        return data as Data
    }

    private static func adjustedImageDrawRect(
        _ drawRect: CGRect,
        in container: CGRect,
        adjustment: ImageCropAdjustment
    ) -> CGRect {
        let zoom = CGFloat(adjustment.zoom)
        let adjustedSize = CGSize(
            width: drawRect.width * zoom,
            height: drawRect.height * zoom
        )
        let center = CGPoint(
            x: drawRect.midX + CGFloat(adjustment.offsetX) * container.width,
            y: drawRect.midY - CGFloat(adjustment.offsetY) * container.height
        )

        return CGRect(
            x: center.x - adjustedSize.width / 2,
            y: center.y - adjustedSize.height / 2,
            width: adjustedSize.width,
            height: adjustedSize.height
        )
    }

    private static func aspectRect(for imageSize: CGSize, in container: CGRect, mode: ImageScaleMode) -> CGRect {
        let scale: CGFloat
        switch mode {
        case .fit:
            scale = min(container.width / imageSize.width, container.height / imageSize.height)
        case .fill:
            scale = max(container.width / imageSize.width, container.height / imageSize.height)
        }
        let drawSize = CGSize(
            width: imageSize.width * scale,
            height: imageSize.height * scale
        )

        return CGRect(
            x: container.midX - drawSize.width / 2,
            y: container.midY - drawSize.height / 2,
            width: drawSize.width,
            height: drawSize.height
        )
    }

    private static func rotatedImageSize(_ size: CGSize, rotationDegrees: Int) -> CGSize {
        if rotationDegrees == 90 || rotationDegrees == 270 {
            CGSize(width: size.height, height: size.width)
        } else {
            size
        }
    }

    private static func unrotatedDrawSize(for rotatedSize: CGSize, rotationDegrees: Int) -> CGSize {
        if rotationDegrees == 90 || rotationDegrees == 270 {
            CGSize(width: rotatedSize.height, height: rotatedSize.width)
        } else {
            rotatedSize
        }
    }
}

enum PDFLayoutError: LocalizedError {
    case noImages
    case invalidGrid
    case invalidPageSize
    case pageTooSmall
    case couldNotCreatePDF
    case couldNotLoadImage(String)

    var errorDescription: String? {
        switch self {
        case .noImages:
            "Add at least one image before exporting."
        case .invalidGrid:
            "The selected grid is invalid."
        case .invalidPageSize:
            "The selected page size is invalid."
        case .pageTooSmall:
            "The page is too small for the selected grid."
        case .couldNotCreatePDF:
            "The PDF file could not be created."
        case .couldNotLoadImage(let filename):
            "The image \"\(filename)\" could not be loaded."
        }
    }
}

private struct PDFImageNoteLayout {
    let noteRect: CGRect
    let textWidth: CGFloat
    let textHeight: CGFloat
}

private extension Array {
    nonisolated func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [] }

        return stride(from: 0, to: count, by: size).map { startIndex in
            Array(self[startIndex..<Swift.min(startIndex + size, count)])
        }
    }
}

private extension HeaderFontFamily {
    nonisolated var nsFontDesign: NSFontDescriptor.SystemDesign {
        switch self {
        case .system: .default
        case .serif: .serif
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
    }
}

private extension HeaderFontWeight {
    nonisolated var nsFontWeight: NSFont.Weight {
        switch self {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        }
    }
}

private extension HeaderAlignment {
    nonisolated var nsTextAlignment: NSTextAlignment {
        switch self {
        case .leading: .left
        case .center: .center
        case .trailing: .right
        }
    }
}

private extension PageNumberPlacement {
    nonisolated var nsTextAlignment: NSTextAlignment {
        switch self {
        case .bottomLeading: .left
        case .bottomCenter: .center
        case .bottomTrailing: .right
        }
    }
}
