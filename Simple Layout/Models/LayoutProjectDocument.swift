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
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var arrangementMode: ImageArrangementMode
    var selectedGrid: GridPreset
    var customColumns: Int
    var customRows: Int
    var imageTilePadding: Double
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

    static var empty: LayoutProject {
        LayoutProject(
            schemaVersion: currentSchemaVersion,
            arrangementMode: .auto,
            selectedGrid: .twoByThree,
            customColumns: 2,
            customRows: 2,
            imageTilePadding: 12,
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
            headerFontSize: 18,
            headerAlignment: .center,
            showsHeaderRule: true,
            noteFontFamily: .system,
            noteFontWeight: .semibold,
            noteFontSize: 10,
            noteAlignment: .center,
            imageSlots: []
        )
    }
}

nonisolated struct LayoutProjectImageSlot: Codable {
    let url: URL
    let bookmarkData: Data?
    let note: String

    init(image: ImageFile) {
        url = image.url
        bookmarkData = image.bookmarkData ?? Self.securityScopedBookmarkData(for: image.url)
        note = image.note
    }

    func imageFile() -> ImageFile {
        let resolved = resolvedURLAndBookmarkData()
        return ImageFile(
            url: resolved.url,
            note: note,
            bookmarkData: resolved.bookmarkData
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
