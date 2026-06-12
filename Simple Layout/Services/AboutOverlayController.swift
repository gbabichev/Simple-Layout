//
//  AboutOverlayController.swift
//  Simple Layout
//

import Combine
import Foundation

@MainActor
final class AboutOverlayController: ObservableObject {
    static let shared = AboutOverlayController()

    @Published var isPresented = false

    func present() {
        isPresented = true
    }
}
