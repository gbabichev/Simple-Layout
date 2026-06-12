//
//  ImageAccessRecoveryOverlay.swift
//  Simple Layout
//
//  Created by George Babichev on 6/12/26.
//

import SwiftUI

struct ImageAccessRecoveryOverlay: View {
    let issues: [ImageAccessIssue]
    let locate: (ImageAccessIssue) -> Void
    let findInFolder: () -> Void
    let retry: () -> Void
    let ignore: () -> Void

    private var title: String {
        issues.count == 1 ? "Image Problem Found" : "\(issues.count) Image Problems Found"
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.black.opacity(0.28)
                    .ignoresSafeArea()

                content
                    .frame(width: min(680, max(420, proxy.size.width - 56)))
                    .padding(28)
            }
        }
        .transition(.opacity)
        .onExitCommand {
            ignore()
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.orange)

                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.title3.weight(.semibold))

                    Text("These images are still listed in this project, but Simple Layout cannot load them from the saved file paths.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("Missing means the file is not at the saved path. Unreadable means the file exists, but cannot be read or decoded as an image.", systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Label("Use Locate to choose the exact image for one slot. Use Find in Folder if a group of images moved together.", systemImage: "folder")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Affected Images")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(issues) { issue in
                            ImageAccessIssueRow(
                                issue: issue,
                                locate: { locate(issue) }
                            )
                        }
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxHeight: 260)
            }

            HStack(spacing: 10) {
                Button {
                    ignore()
                } label: {
                    Label("Ignore", systemImage: "xmark")
                }
                .keyboardShortcut(.cancelAction)

                Spacer(minLength: 0)

                Button {
                    retry()
                } label: {
                    Label("Retry", systemImage: "arrow.clockwise")
                }

                Button {
                    findInFolder()
                } label: {
                    Label("Find in Folder", systemImage: "folder")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(NSColor.windowBackgroundColor))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12))
        }
        .shadow(color: Color.black.opacity(0.24), radius: 24, x: 0, y: 12)
    }
}

private struct ImageAccessIssueRow: View {
    let issue: ImageAccessIssue
    let locate: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "photo")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(issue.fileName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Text(issue.kind.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(issue.kind == .missing ? .red : .orange)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill((issue.kind == .missing ? Color.red : Color.orange).opacity(0.12))
                        )

                    Text("Page \(issue.pageNumber), slot \(issue.slotNumber)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                }

                Text(issue.path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }

            Spacer(minLength: 0)

            Button {
                locate()
            } label: {
                Label("Locate", systemImage: "magnifyingglass")
                    .labelStyle(.titleAndIcon)
            }
            .controlSize(.small)
            .help("Choose the exact image for this slot")
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.055))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.07))
        }
    }
}
