//
//  ScanDebouncerTests.swift
//  JustScanTests
//

import Foundation
import Testing
@testable import JustScan

struct ScanDebouncerTests {
    private let start = ContinuousClock.now

    @Test("01 §3: a code flickering in and out of view is one scan")
    func test_flickerIsOneScan() {
        var debouncer = ScanDebouncer()
        let first = debouncer.accepts("A", at: start)
        #expect(first)
        let second = debouncer.accepts("A", at: start + .milliseconds(200))
        #expect(!second)
        let third = debouncer.accepts("A", at: start + .milliseconds(1_100))
        #expect(!third)
    }

    @Test("01 §3: a packet held still for seconds does not count again on a dropped frame")
    func test_heldInViewIsOneScan() {
        var debouncer = ScanDebouncer()
        let first = debouncer.accepts("A", at: start)
        #expect(first)
        debouncer.lost("A", at: start + .seconds(5))
        let second = debouncer.accepts("A", at: start + .milliseconds(5_100))
        #expect(!second)
    }

    @Test("01 §3: the same code after a second out of view is a second scan")
    func test_secondPacketCounts() {
        var debouncer = ScanDebouncer()
        let first = debouncer.accepts("A", at: start)
        #expect(first)
        debouncer.lost("A", at: start + .seconds(1))
        let second = debouncer.accepts("A", at: start + .seconds(2))
        #expect(second)
    }

    @Test("01 §3: a different code is never held up")
    func test_differentCodesAreIndependent() {
        var debouncer = ScanDebouncer()
        let first = debouncer.accepts("A", at: start)
        #expect(first)
        let second = debouncer.accepts("B", at: start + .milliseconds(10))
        #expect(second)
    }
}
