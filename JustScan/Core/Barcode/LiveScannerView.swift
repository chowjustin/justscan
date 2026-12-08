//
//  LiveScannerView.swift
//  JustScan
//
//  The continuous scanner: a live camera that stays open while the operator
//  passes item after item in front of it (01 §3). VisionKit stops here — what
//  crosses to a feature is a plain `String`.
//
//  Scanning runs only while the view is on screen and not paused, so a tab
//  switch, a sheet, or the app going to the background releases the camera.
//

import SwiftUI
import UIKit
import Vision
import VisionKit

struct LiveScannerView: UIViewControllerRepresentable {
    let isPaused: Bool
    let onCode: (String) -> Void
    /// The camera was refused or taken away after it opened.
    let onUnavailable: () -> Void

    func makeUIViewController(context: Context) -> LiveScannerController {
        let controller = LiveScannerController()
        configure(controller)
        return controller
    }

    func updateUIViewController(_ controller: LiveScannerController, context: Context) {
        configure(controller)
    }

    private func configure(_ controller: LiveScannerController) {
        controller.onCode = onCode
        controller.onUnavailable = onUnavailable
        controller.isPaused = isPaused
    }
}

final class LiveScannerController: UIViewController, DataScannerViewControllerDelegate {
    var onCode: (String) -> Void = { _ in }
    var onUnavailable: () -> Void = {}
    var isPaused = false {
        didSet { if isPaused != oldValue { syncScanning() } }
    }

    private var isOnScreen = false
    private var visibleCodes: Set<String> = []
    private var debouncer = ScanDebouncer()
    private let clock = ContinuousClock()

    private let scanner = DataScannerViewController(
        recognizedDataTypes: [.barcode(symbologies: BarcodeScanPresenter.symbologies)],
        qualityLevel: .balanced,
        recognizesMultipleItems: false,
        isHighFrameRateTrackingEnabled: false,
        isPinchToZoomEnabled: true,
        isGuidanceEnabled: false,
        isHighlightingEnabled: true
    )

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        scanner.delegate = self
        addChild(scanner)
        scanner.view.frame = view.bounds
        scanner.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(scanner.view)
        scanner.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isOnScreen = true
        syncScanning()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        isOnScreen = false
        syncScanning()
    }

    private func syncScanning() {
        guard isOnScreen, !isPaused else {
            if scanner.isScanning { scanner.stopScanning() }
            return
        }
        guard !scanner.isScanning else { return }

        // Whatever was in view when the camera paused is probably still lying
        // there. The extra second covers the camera's own start-up.
        let resumedAt = clock.now.advanced(by: .seconds(1))
        for code in visibleCodes { debouncer.lost(code, at: resumedAt) }
        visibleCodes = []

        do {
            try scanner.startScanning()
        } catch {
            onUnavailable()
        }
    }

    // MARK: - DataScannerViewControllerDelegate

    func dataScanner(_ dataScanner: DataScannerViewController,
                     didAdd addedItems: [RecognizedItem],
                     allItems: [RecognizedItem]) {
        for code in addedItems.compactMap(BarcodeScanPresenter.payload) {
            visibleCodes.insert(code)
            if debouncer.accepts(code, at: clock.now) { onCode(code) }
        }
    }

    func dataScanner(_ dataScanner: DataScannerViewController,
                     didRemove removedItems: [RecognizedItem],
                     allItems: [RecognizedItem]) {
        for code in removedItems.compactMap(BarcodeScanPresenter.payload) {
            visibleCodes.remove(code)
            debouncer.lost(code, at: clock.now)
        }
    }

    func dataScanner(_ dataScanner: DataScannerViewController,
                     becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
        onUnavailable()
    }
}
