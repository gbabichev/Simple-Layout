//
//  WindowHostReader.swift
//  Simple Layout
//
//  Created by George Babichev on 6/12/26.
//

import AppKit
import SwiftUI

struct WindowHostReader: NSViewRepresentable {
    @Binding var window: NSWindow?

    func makeNSView(context: Context) -> WindowHostReaderNSView {
        let view = WindowHostReaderNSView()
        view.onWindowChange = { newWindow in
            guard window !== newWindow else { return }
            window = newWindow
        }
        return view
    }

    func updateNSView(_ nsView: WindowHostReaderNSView, context: Context) {
        nsView.onWindowChange = { newWindow in
            guard window !== newWindow else { return }
            window = newWindow
        }
        nsView.reportWindowAfterUpdate()
    }
}

final class WindowHostReaderNSView: NSView {
    var onWindowChange: ((NSWindow?) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        reportWindowAfterUpdate()
    }

    func reportWindowAfterUpdate() {
        let currentWindow = unsafe window
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            onWindowChange?(currentWindow)
        }
    }
}
