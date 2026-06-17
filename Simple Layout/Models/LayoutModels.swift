//
//  LayoutModels.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import Foundation
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    nonisolated static let simpleLayoutImageDrag = UTType(importedAs: "com.georgebabichev.simple-layout.image-drag")
}

struct AppAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

nonisolated enum LayoutDefaults {
    static let imageTilePadding = 12.0
    static let pageMargin = 36.0
    static let headerFontSize = 18.0
    static let noteFontSize = 10.0
}

nonisolated struct ImageFile: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    var note = ""
    var rotationDegrees = 0
    var cropAdjustment = ImageCropAdjustment()

    init(
        url: URL,
        note: String = "",
        rotationDegrees: Int = 0,
        cropAdjustment: ImageCropAdjustment = ImageCropAdjustment()
    ) {
        self.url = url
        self.note = note
        self.rotationDegrees = rotationDegrees
        self.cropAdjustment = cropAdjustment
    }

    var trimmedNote: String {
        note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasNote: Bool {
        !trimmedNote.isEmpty
    }

    var normalizedRotationDegrees: Int {
        let normalizedDegrees = ((rotationDegrees % 360) + 360) % 360
        return (normalizedDegrees / 90) * 90
    }
}

nonisolated struct ImageCropAdjustment: Hashable, Codable, Sendable {
    var zoom: Double
    var offsetX: Double
    var offsetY: Double

    static let minimumZoom = 0.5
    static let maximumZoom = 4.0
    static let minimumOffset = -1.0
    static let maximumOffset = 1.0

    init(zoom: Double = 1.0, offsetX: Double = 0.0, offsetY: Double = 0.0) {
        self.zoom = min(max(zoom, Self.minimumZoom), Self.maximumZoom)
        self.offsetX = min(max(offsetX, Self.minimumOffset), Self.maximumOffset)
        self.offsetY = min(max(offsetY, Self.minimumOffset), Self.maximumOffset)
    }

    var isDefault: Bool {
        zoom == 1.0 && offsetX == 0.0 && offsetY == 0.0
    }
}

struct ImagePlacement: Identifiable {
    let slotIndex: Int
    let image: ImageFile

    var id: ImageFile.ID {
        image.id
    }
}

struct ImageSidebarItem: Identifiable {
    let image: ImageFile
    let placementSlotIndices: [Int]
    let placementSummary: String

    var id: ImageFile.ID {
        image.id
    }

    var isPlaced: Bool {
        !placementSlotIndices.isEmpty
    }

    var primarySlotIndex: Int? {
        placementSlotIndices.first
    }
}

struct ImageNoteEditorState: Identifiable {
    let slotIndex: Int
    let initialNote: String

    var id: Int {
        slotIndex
    }
}

struct ImageCropEditorState: Identifiable {
    let slotIndex: Int
    let image: ImageFile
    let containerAspectRatio: CGFloat

    var id: Int {
        slotIndex
    }
}

enum ImageAccessIssueKind: Equatable {
    case missing
    case unreadable

    var label: String {
        switch self {
        case .missing: "Missing"
        case .unreadable: "Unreadable"
        }
    }
}

struct ImageAccessIssue: Identifiable, Equatable {
    let slotIndex: Int
    let fileName: String
    let path: String
    let pageNumber: Int
    let slotNumber: Int
    let kind: ImageAccessIssueKind

    var id: Int {
        slotIndex
    }
}

nonisolated enum NoteTemplatePreset: String, CaseIterable, Codable, Identifiable {
    case step
    case number
    case image
    case figure
    case photo
    case letter
    case pageSlot
    case rowColumn
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .step: "Step"
        case .number: "Number"
        case .image: "Image"
        case .figure: "Figure"
        case .photo: "Photo"
        case .letter: "Letter"
        case .pageSlot: "Page Slot"
        case .rowColumn: "Row / Column"
        case .custom: "Custom"
        }
    }

    var pattern: String {
        switch self {
        case .step: "Step {n}"
        case .number: "{n}"
        case .image: "Image {n}"
        case .figure: "Figure {n}"
        case .photo: "Photo {n}"
        case .letter: "{A}"
        case .pageSlot: "Page {page} - {slot}"
        case .rowColumn: "Row {row} Column {col}"
        case .custom: ""
        }
    }
}

nonisolated struct PDFImageSlot: Sendable {
    let url: URL
    let note: String
    let rotationDegrees: Int
    let cropAdjustment: ImageCropAdjustment

    init(
        url: URL,
        note: String = "",
        rotationDegrees: Int = 0,
        cropAdjustment: ImageCropAdjustment = ImageCropAdjustment()
    ) {
        self.url = url
        self.note = note
        self.rotationDegrees = rotationDegrees
        self.cropAdjustment = cropAdjustment
    }

    var trimmedNote: String {
        note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasNote: Bool {
        !trimmedNote.isEmpty
    }

    var normalizedRotationDegrees: Int {
        let normalizedDegrees = ((rotationDegrees % 360) + 360) % 360
        return (normalizedDegrees / 90) * 90
    }
}

nonisolated enum ImageArrangementMode: String, CaseIterable, Identifiable, Codable {
    case auto
    case free

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: "Auto"
        case .free: "Free"
        }
    }
}

nonisolated enum ImageDragOperation: String, Sendable {
    case move
    case copy
}

nonisolated struct ImageDragPayload: Sendable {
    let operation: ImageDragOperation
    let imageID: ImageFile.ID

    private static let prefix = "simple-layout-image"
    private static let separator = "|"

    var stringValue: String {
        [Self.prefix, operation.rawValue, imageID.uuidString].joined(separator: Self.separator)
    }

    init(operation: ImageDragOperation, imageID: ImageFile.ID) {
        self.operation = operation
        self.imageID = imageID
    }

    init?(stringValue: String) {
        let components = stringValue.components(separatedBy: Self.separator)
        guard
            components.count == 3,
            components[0] == Self.prefix,
            let operation = ImageDragOperation(rawValue: components[1]),
            let imageID = ImageFile.ID(uuidString: components[2])
        else { return nil }

        self.operation = operation
        self.imageID = imageID
    }

    var itemProvider: NSItemProvider {
        let provider = NSItemProvider()
        let data = Data(stringValue.utf8)
        provider.registerDataRepresentation(
            forTypeIdentifier: UTType.simpleLayoutImageDrag.identifier,
            visibility: .ownProcess
        ) { completion in
            completion(data, nil)
            return nil
        }

        return provider
    }
}

nonisolated struct HeaderSettings: Equatable, Sendable {
    let text: String
    let fontFamily: HeaderFontFamily
    let fontWeight: HeaderFontWeight
    let fontSize: Double
    let alignment: HeaderAlignment
    let showsRule: Bool

    var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasText: Bool {
        !trimmedText.isEmpty
    }

    var clampedFontSize: CGFloat {
        CGFloat(min(max(fontSize, 8), 72))
    }
}

nonisolated struct NoteSettings: Equatable, Sendable {
    let fontFamily: HeaderFontFamily
    let fontWeight: HeaderFontWeight
    let fontSize: Double
    let alignment: HeaderAlignment
    let placement: NotePlacement

    var clampedFontSize: CGFloat {
        CGFloat(min(max(fontSize, 6), 36))
    }
}

nonisolated enum NotePlacement: String, CaseIterable, Identifiable, Codable, Sendable {
    case top
    case bottom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .top: "Top"
        case .bottom: "Bottom"
        }
    }

    var systemImage: String {
        switch self {
        case .top: "arrow.up.to.line"
        case .bottom: "arrow.down.to.line"
        }
    }
}

nonisolated enum HeaderFontFamily: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case serif
    case rounded
    case monospaced

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "System"
        case .serif: "Serif"
        case .rounded: "Rounded"
        case .monospaced: "Monospaced"
        }
    }

    var swiftUIFontDesign: Font.Design {
        switch self {
        case .system: .default
        case .serif: .serif
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
    }
}

nonisolated enum HeaderFontWeight: String, CaseIterable, Identifiable, Codable, Sendable {
    case regular
    case medium
    case semibold
    case bold

    var id: String { rawValue }

    var label: String {
        switch self {
        case .regular: "Regular"
        case .medium: "Medium"
        case .semibold: "Semibold"
        case .bold: "Bold"
        }
    }

    var swiftUIFontWeight: Font.Weight {
        switch self {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        }
    }
}

nonisolated enum HeaderAlignment: String, CaseIterable, Identifiable, Codable, Sendable {
    case leading
    case center
    case trailing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .leading: "Left"
        case .center: "Center"
        case .trailing: "Right"
        }
    }

    var systemImage: String {
        switch self {
        case .leading: "text.alignleft"
        case .center: "text.aligncenter"
        case .trailing: "text.alignright"
        }
    }

    var swiftUITextAlignment: TextAlignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    var swiftUIFrameAlignment: Alignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }
}

nonisolated enum PageNumberPlacement: String, CaseIterable, Identifiable, Codable, Sendable {
    case bottomLeading
    case bottomCenter
    case bottomTrailing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bottomLeading: "Left"
        case .bottomCenter: "Center"
        case .bottomTrailing: "Right"
        }
    }

    var systemImage: String {
        switch self {
        case .bottomLeading: "arrow.down.left"
        case .bottomCenter: "arrow.down"
        case .bottomTrailing: "arrow.down.right"
        }
    }

    var swiftUIAlignment: Alignment {
        switch self {
        case .bottomLeading: .bottomLeading
        case .bottomCenter: .bottom
        case .bottomTrailing: .bottomTrailing
        }
    }
}

nonisolated enum PDFCompressionPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case original
    case balanced
    case smallFile

    var id: String { rawValue }

    var label: String {
        switch self {
        case .original: "Original"
        case .balanced: "Balanced"
        case .smallFile: "Small File"
        }
    }

    var subtitle: String {
        switch self {
        case .original: "Keep source image quality."
        case .balanced: "Reduce file size with print-friendly quality."
        case .smallFile: "Prioritize smaller PDFs."
        }
    }

    var maximumDPI: CGFloat? {
        switch self {
        case .original: nil
        case .balanced: 220
        case .smallFile: 140
        }
    }

    var jpegQuality: CGFloat {
        switch self {
        case .original: 1
        case .balanced: 0.82
        case .smallFile: 0.62
        }
    }
}

nonisolated enum ImageScaleMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case fit
    case fill

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fit: "Fit"
        case .fill: "Fill"
        }
    }

    var subtitle: String {
        switch self {
        case .fit: "Show the full image inside each tile."
        case .fill: "Fill each tile and crop overflow."
        }
    }
}

nonisolated enum GridPreset: String, CaseIterable, Identifiable, Codable {
    case twoByTwo
    case twoByThree
    case threeByThree
    case threeByFour
    case fourByFour
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .twoByTwo: "2x2"
        case .twoByThree: "2x3"
        case .threeByThree: "3x3"
        case .threeByFour: "3x4"
        case .fourByFour: "4x4"
        case .custom: "Custom"
        }
    }

    func dimensions(customColumns: Int, customRows: Int) -> GridDimensions {
        switch self {
        case .twoByTwo:
            GridDimensions(columns: 2, rows: 2)
        case .twoByThree:
            GridDimensions(columns: 2, rows: 3)
        case .threeByThree:
            GridDimensions(columns: 3, rows: 3)
        case .threeByFour:
            GridDimensions(columns: 3, rows: 4)
        case .fourByFour:
            GridDimensions(columns: 4, rows: 4)
        case .custom:
            GridDimensions(
                columns: max(1, customColumns),
                rows: max(1, customRows)
            )
        }
    }
}

struct GridDimensions: Equatable {
    let columns: Int
    let rows: Int

    var capacity: Int {
        columns * rows
    }
}

nonisolated enum PageOrientation: String, CaseIterable, Identifiable, Codable {
    case portrait
    case landscape

    var id: String { rawValue }

    var label: String {
        switch self {
        case .portrait: "Portrait"
        case .landscape: "Landscape"
        }
    }

    func apply(to size: CGSize) -> CGSize {
        switch self {
        case .portrait:
            CGSize(width: min(size.width, size.height), height: max(size.width, size.height))
        case .landscape:
            CGSize(width: max(size.width, size.height), height: min(size.width, size.height))
        }
    }
}

nonisolated enum PageSizePreset: String, CaseIterable, Identifiable, Codable {
    case letter
    case legal
    case tabloid
    case a4
    case a5
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .letter: "Letter 8.5 x 11"
        case .legal: "Legal 8.5 x 14"
        case .tabloid: "Tabloid 11 x 17"
        case .a4: "A4 8.27 x 11.69"
        case .a5: "A5 5.83 x 8.27"
        case .custom: "Custom"
        }
    }

    func size(width: Double, height: Double) -> CGSize {
        let inches: CGSize
        switch self {
        case .letter:
            inches = CGSize(width: 8.5, height: 11)
        case .legal:
            inches = CGSize(width: 8.5, height: 14)
        case .tabloid:
            inches = CGSize(width: 11, height: 17)
        case .a4:
            inches = CGSize(width: 8.27, height: 11.69)
        case .a5:
            inches = CGSize(width: 5.83, height: 8.27)
        case .custom:
            inches = CGSize(
                width: max(1, width),
                height: max(1, height)
            )
        }

        return CGSize(width: inches.width * 72, height: inches.height * 72)
    }
}
