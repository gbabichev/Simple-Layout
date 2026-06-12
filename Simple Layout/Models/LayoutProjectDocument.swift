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

    init(project: LayoutProject = .empty) {
        self.project = project
    }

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
    static let currentSchemaVersion = 2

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
    var imageSlots: [LayoutProjectImageSlot?]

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
        imageSlots = try container.decodeIfPresent([LayoutProjectImageSlot?].self, forKey: .imageSlots) ?? []
    }

    static var empty: LayoutProject {
        LayoutProject(
            schemaVersion: currentSchemaVersion,
            arrangementMode: .auto,
            selectedGrid: .twoByThree,
            customColumns: 2,
            customRows: 2,
            imageTilePadding: LayoutDefaults.imageTilePadding,
            pageMargin: LayoutDefaults.pageMargin,
            imageScaleMode: .fit,
            selectedPageSize: .letter,
            orientation: .portrait,
            customPageWidth: 8.5,
            customPageHeight: 11,
            showsPageNumbers: false,
            pageNumberPlacement: .bottomTrailing,
            pdfCompression: .balanced,
            headerText: "",
            headerFontFamily: .system,
            headerFontWeight: .semibold,
            headerFontSize: LayoutDefaults.headerFontSize,
            headerAlignment: .center,
            showsHeaderRule: true,
            noteFontFamily: .system,
            noteFontWeight: .semibold,
            noteFontSize: LayoutDefaults.noteFontSize,
            noteAlignment: .center,
            imageSlots: []
        )
    }
}

nonisolated struct LayoutProjectImageSlot: Codable {
    let url: URL
    let bookmarkData: Data?
    let note: String
    let rotationDegrees: Int

    init(image: ImageFile) {
        url = image.url
        bookmarkData = image.bookmarkData ?? Self.securityScopedBookmarkData(for: image.url)
        note = image.note
        rotationDegrees = image.rotationDegrees
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        url = try container.decode(URL.self, forKey: .url)
        bookmarkData = try container.decodeIfPresent(Data.self, forKey: .bookmarkData)
        note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
        rotationDegrees = try container.decodeIfPresent(Int.self, forKey: .rotationDegrees) ?? 0
    }

    func imageFile() -> ImageFile {
        let resolved = resolvedURLAndBookmarkData()
        return ImageFile(
            url: resolved.url,
            note: note,
            bookmarkData: resolved.bookmarkData,
            rotationDegrees: rotationDegrees
        )
    }

    private func resolvedURLAndBookmarkData() -> (url: URL, bookmarkData: Data?) {
        guard let bookmarkData else {
            return (url, Self.securityScopedBookmarkData(for: url))
        }

        var isStale = false
        do {
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )

            if isStale, let refreshedBookmarkData = Self.securityScopedBookmarkData(for: resolvedURL) {
                return (resolvedURL, refreshedBookmarkData)
            }

            return (resolvedURL, bookmarkData)
        } catch {
            return (url, Self.securityScopedBookmarkData(for: url))
        }
    }

    private static func securityScopedBookmarkData(for url: URL) -> Data? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        return try? url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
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
