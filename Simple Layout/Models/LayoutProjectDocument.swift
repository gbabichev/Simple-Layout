//
//  LayoutProjectDocument.swift
//  Simple Layout
//
//  Created by George Babichev on 6/7/26.
//

import Foundation
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    nonisolated static let simpleLayoutProject = UTType(
        exportedAs: "com.georgebabichev.simple-layout.project",
        conformingTo: .json
    )
}

nonisolated struct LayoutProjectDocument: FileDocument {
    static var readableContentTypes: [UTType] {
        [.simpleLayoutProject, .json]
    }

    static var writableContentTypes: [UTType] {
        [.simpleLayoutProject]
    }

    var project: LayoutProject

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw LayoutProjectError.invalidProjectFile
        }

        project = try Self.decoder.decode(LayoutProject.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try Self.encoder.encode(project)
        return FileWrapper(regularFileWithContents: data)
    }

    static func data(from project: LayoutProject) throws -> Data {
        try encoder.encode(project)
    }

    static func project(from data: Data) throws -> LayoutProject {
        try decoder.decode(LayoutProject.self, from: data)
    }

    private static let decoder: JSONDecoder = {
        JSONDecoder()
    }()

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()
}

nonisolated struct LayoutProject: Codable {
    static let currentSchemaVersion = 6

    var schemaVersion: Int
    var arrangementMode: ImageArrangementMode
    var selectedGrid: GridPreset
    var customColumns: Int
    var customRows: Int
    var imageTilePadding: Double
    var pageMargin: Double
    var imageScaleMode: ImageScaleMode
    var selectedPageSize: PageSizePreset
    var orientation: PageOrientation
    var customPageWidth: Double
    var customPageHeight: Double
    var showsPageNumbers: Bool
    var pageNumberPlacement: PageNumberPlacement
    var pdfCompression: PDFCompressionPreset
    var headerText: String
    var headerFontFamily: HeaderFontFamily
    var headerFontWeight: HeaderFontWeight
    var headerFontSize: Double
    var headerAlignment: HeaderAlignment
    var showsHeaderRule: Bool
    var noteFontFamily: HeaderFontFamily
    var noteFontWeight: HeaderFontWeight
    var noteFontSize: Double
    var noteAlignment: HeaderAlignment
    var notePlacement: NotePlacement
    var noteTemplatePreset: NoteTemplatePreset
    var customNoteTemplatePattern: String
    var imageLibrary: [LayoutProjectImageSlot]
    var imageSlots: [LayoutProjectImageSlot?]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case arrangementMode
        case selectedGrid
        case customColumns
        case customRows
        case imageTilePadding
        case pageMargin
        case imageScaleMode
        case selectedPageSize
        case orientation
        case customPageWidth
        case customPageHeight
        case showsPageNumbers
        case pageNumberPlacement
        case pdfCompression
        case headerText
        case headerFontFamily
        case headerFontWeight
        case headerFontSize
        case headerAlignment
        case showsHeaderRule
        case noteFontFamily
        case noteFontWeight
        case noteFontSize
        case noteAlignment
        case notePlacement
        case noteTemplatePreset
        case customNoteTemplatePattern
        case imageLibrary
        case imageSlots
    }

    init(
        schemaVersion: Int,
        arrangementMode: ImageArrangementMode,
        selectedGrid: GridPreset,
        customColumns: Int,
        customRows: Int,
        imageTilePadding: Double,
        pageMargin: Double,
        imageScaleMode: ImageScaleMode,
        selectedPageSize: PageSizePreset,
        orientation: PageOrientation,
        customPageWidth: Double,
        customPageHeight: Double,
        showsPageNumbers: Bool,
        pageNumberPlacement: PageNumberPlacement,
        pdfCompression: PDFCompressionPreset,
        headerText: String,
        headerFontFamily: HeaderFontFamily,
        headerFontWeight: HeaderFontWeight,
        headerFontSize: Double,
        headerAlignment: HeaderAlignment,
        showsHeaderRule: Bool,
        noteFontFamily: HeaderFontFamily,
        noteFontWeight: HeaderFontWeight,
        noteFontSize: Double,
        noteAlignment: HeaderAlignment,
        notePlacement: NotePlacement,
        noteTemplatePreset: NoteTemplatePreset,
        customNoteTemplatePattern: String,
        imageLibrary: [LayoutProjectImageSlot],
        imageSlots: [LayoutProjectImageSlot?]
    ) {
        self.schemaVersion = schemaVersion
        self.arrangementMode = arrangementMode
        self.selectedGrid = selectedGrid
        self.customColumns = customColumns
        self.customRows = customRows
        self.imageTilePadding = imageTilePadding
        self.pageMargin = pageMargin
        self.imageScaleMode = imageScaleMode
        self.selectedPageSize = selectedPageSize
        self.orientation = orientation
        self.customPageWidth = customPageWidth
        self.customPageHeight = customPageHeight
        self.showsPageNumbers = showsPageNumbers
        self.pageNumberPlacement = pageNumberPlacement
        self.pdfCompression = pdfCompression
        self.headerText = headerText
        self.headerFontFamily = headerFontFamily
        self.headerFontWeight = headerFontWeight
        self.headerFontSize = headerFontSize
        self.headerAlignment = headerAlignment
        self.showsHeaderRule = showsHeaderRule
        self.noteFontFamily = noteFontFamily
        self.noteFontWeight = noteFontWeight
        self.noteFontSize = noteFontSize
        self.noteAlignment = noteAlignment
        self.notePlacement = notePlacement
        self.noteTemplatePreset = noteTemplatePreset
        self.customNoteTemplatePattern = customNoteTemplatePattern
        self.imageLibrary = imageLibrary
        self.imageSlots = imageSlots
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        arrangementMode = try container.decodeIfPresent(ImageArrangementMode.self, forKey: .arrangementMode) ?? .auto
        selectedGrid = try container.decodeIfPresent(GridPreset.self, forKey: .selectedGrid) ?? .twoByThree
        customColumns = try container.decodeIfPresent(Int.self, forKey: .customColumns) ?? 2
        customRows = try container.decodeIfPresent(Int.self, forKey: .customRows) ?? 2
        imageTilePadding = try container.decodeIfPresent(Double.self, forKey: .imageTilePadding) ?? LayoutDefaults.imageTilePadding
        pageMargin = try container.decodeIfPresent(Double.self, forKey: .pageMargin) ?? LayoutDefaults.pageMargin
        imageScaleMode = try container.decodeIfPresent(ImageScaleMode.self, forKey: .imageScaleMode) ?? .fit
        selectedPageSize = try container.decodeIfPresent(PageSizePreset.self, forKey: .selectedPageSize) ?? .letter
        orientation = try container.decodeIfPresent(PageOrientation.self, forKey: .orientation) ?? .portrait
        customPageWidth = try container.decodeIfPresent(Double.self, forKey: .customPageWidth) ?? 8.5
        customPageHeight = try container.decodeIfPresent(Double.self, forKey: .customPageHeight) ?? 11
        showsPageNumbers = try container.decodeIfPresent(Bool.self, forKey: .showsPageNumbers) ?? false
        pageNumberPlacement = try container.decodeIfPresent(PageNumberPlacement.self, forKey: .pageNumberPlacement) ?? .bottomTrailing
        pdfCompression = try container.decodeIfPresent(PDFCompressionPreset.self, forKey: .pdfCompression) ?? .balanced
        headerText = try container.decodeIfPresent(String.self, forKey: .headerText) ?? ""
        headerFontFamily = try container.decodeIfPresent(HeaderFontFamily.self, forKey: .headerFontFamily) ?? .system
        headerFontWeight = try container.decodeIfPresent(HeaderFontWeight.self, forKey: .headerFontWeight) ?? .semibold
        headerFontSize = try container.decodeIfPresent(Double.self, forKey: .headerFontSize) ?? LayoutDefaults.headerFontSize
        headerAlignment = try container.decodeIfPresent(HeaderAlignment.self, forKey: .headerAlignment) ?? .center
        showsHeaderRule = try container.decodeIfPresent(Bool.self, forKey: .showsHeaderRule) ?? true
        noteFontFamily = try container.decodeIfPresent(HeaderFontFamily.self, forKey: .noteFontFamily) ?? .system
        noteFontWeight = try container.decodeIfPresent(HeaderFontWeight.self, forKey: .noteFontWeight) ?? .semibold
        noteFontSize = try container.decodeIfPresent(Double.self, forKey: .noteFontSize) ?? LayoutDefaults.noteFontSize
        noteAlignment = try container.decodeIfPresent(HeaderAlignment.self, forKey: .noteAlignment) ?? .center
        notePlacement = try container.decodeIfPresent(NotePlacement.self, forKey: .notePlacement) ?? .top
        noteTemplatePreset = try container.decodeIfPresent(NoteTemplatePreset.self, forKey: .noteTemplatePreset) ?? .step
        customNoteTemplatePattern = try container.decodeIfPresent(String.self, forKey: .customNoteTemplatePattern) ?? "Step {n}"
        imageSlots = try container.decodeIfPresent([LayoutProjectImageSlot?].self, forKey: .imageSlots) ?? []
        imageLibrary = try container.decodeIfPresent([LayoutProjectImageSlot].self, forKey: .imageLibrary)
            ?? Self.libraryImageSlots(from: imageSlots)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(arrangementMode, forKey: .arrangementMode)
        try container.encode(selectedGrid, forKey: .selectedGrid)
        try container.encode(customColumns, forKey: .customColumns)
        try container.encode(customRows, forKey: .customRows)
        try container.encode(imageTilePadding, forKey: .imageTilePadding)
        try container.encode(pageMargin, forKey: .pageMargin)
        try container.encode(imageScaleMode, forKey: .imageScaleMode)
        try container.encode(selectedPageSize, forKey: .selectedPageSize)
        try container.encode(orientation, forKey: .orientation)
        try container.encode(customPageWidth, forKey: .customPageWidth)
        try container.encode(customPageHeight, forKey: .customPageHeight)
        try container.encode(showsPageNumbers, forKey: .showsPageNumbers)
        try container.encode(pageNumberPlacement, forKey: .pageNumberPlacement)
        try container.encode(pdfCompression, forKey: .pdfCompression)
        try container.encode(headerText, forKey: .headerText)
        try container.encode(headerFontFamily, forKey: .headerFontFamily)
        try container.encode(headerFontWeight, forKey: .headerFontWeight)
        try container.encode(headerFontSize, forKey: .headerFontSize)
        try container.encode(headerAlignment, forKey: .headerAlignment)
        try container.encode(showsHeaderRule, forKey: .showsHeaderRule)
        try container.encode(noteFontFamily, forKey: .noteFontFamily)
        try container.encode(noteFontWeight, forKey: .noteFontWeight)
        try container.encode(noteFontSize, forKey: .noteFontSize)
        try container.encode(noteAlignment, forKey: .noteAlignment)
        try container.encode(notePlacement, forKey: .notePlacement)
        try container.encode(noteTemplatePreset, forKey: .noteTemplatePreset)
        try container.encode(customNoteTemplatePattern, forKey: .customNoteTemplatePattern)
        try container.encode(imageLibrary, forKey: .imageLibrary)
        try container.encode(imageSlots, forKey: .imageSlots)
    }

    private static func libraryImageSlots(from imageSlots: [LayoutProjectImageSlot?]) -> [LayoutProjectImageSlot] {
        var seenPaths = Set<String>()

        return imageSlots.compactMap { slot in
            guard let slot else { return nil }
            let path = slot.url.standardizedFileURL.path
            guard seenPaths.insert(path).inserted else { return nil }

            return LayoutProjectImageSlot(
                url: slot.url,
                note: "",
                rotationDegrees: slot.rotationDegrees,
                cropAdjustment: slot.cropAdjustment
            )
        }
    }
}

nonisolated struct LayoutProjectImageSlot: Codable {
    let url: URL
    let note: String
    let rotationDegrees: Int
    let cropAdjustment: ImageCropAdjustment

    private enum CodingKeys: String, CodingKey {
        case url
        case note
        case rotationDegrees
        case cropAdjustment
    }

    init(image: ImageFile) {
        url = image.url
        note = image.note
        rotationDegrees = image.rotationDegrees
        cropAdjustment = image.cropAdjustment
    }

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

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        url = try container.decode(URL.self, forKey: .url)
        note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
        rotationDegrees = try container.decodeIfPresent(Int.self, forKey: .rotationDegrees) ?? 0
        cropAdjustment = try container.decodeIfPresent(
            ImageCropAdjustment.self,
            forKey: .cropAdjustment
        ) ?? ImageCropAdjustment()
    }

    func imageFile() -> ImageFile {
        return ImageFile(
            url: url,
            note: note,
            rotationDegrees: rotationDegrees,
            cropAdjustment: cropAdjustment
        )
    }
}

nonisolated enum LayoutProjectError: LocalizedError {
    case invalidProjectFile

    var errorDescription: String? {
        switch self {
        case .invalidProjectFile:
            "The selected project file could not be read."
        }
    }
}
