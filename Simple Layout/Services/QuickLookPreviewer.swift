//
//  QuickLookPreviewer.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import Foundation
import Combine
import Quartz

final class QuickLookPreviewer: NSObject, ObservableObject {
    private var previewURL: URL?

    func preview(url: URL) {
        previewURL = url

        guard let panel = QLPreviewPanel.shared() else { return }
        unsafe panel.dataSource = self
        unsafe panel.delegate = self
        panel.reloadData()
        panel.makeKeyAndOrderFront(nil)
    }
}

extension QuickLookPreviewer: QLPreviewPanelDataSource {
    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        previewURL == nil ? 0 : 1
    }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
        previewURL as NSURL?
    }
}

extension QuickLookPreviewer: QLPreviewPanelDelegate {}
