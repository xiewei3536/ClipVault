import Foundation
import Testing
@testable import ClipVault

@Suite(.serialized)
@MainActor
struct PanelControllerTests {
    @Test func liveMutationsPreserveSelectionAndRefreshPreviewAndCounts() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ClipVaultPanelTests-\(UUID())")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let first = ClipItem(kind: .text, text: "first", hash: "first")
        let second = ClipItem(kind: .link, text: "https://example.com", hash: "second")
        store.ingest(first)
        store.ingest(second)
        let controller = PanelController(store: store)
        controller.selectedID = first.id
        controller.previewItem = first
        store.markUsed(first)
        #expect(controller.selectedID == first.id)
        #expect(controller.previewItem?.useCount == 2)
        #expect(controller.filterCounts[.all] == 2)
        #expect(controller.filterCounts[.text] == 1)
        #expect(controller.quickIndex(of: first) == 1)
        controller.delete(first)
        #expect(controller.selectedID == second.id)
        #expect(controller.previewItem == nil)
        #expect(controller.filterCounts[.all] == 1)
        #expect(store.flush())
    }

    @Test func searchFilteringNavigationAndPinnedOrderStayInSync() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ClipVaultPanelTests-\(UUID())")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = HistoryStore(baseDir: dir)
        let first = ClipItem(kind: .text, text: "design notes", sourceAppName: "Notes", hash: "first")
        let second = ClipItem(kind: .link, text: "https://example.com/design", sourceAppName: "Safari", hash: "second")
        store.ingest(first)
        store.ingest(second)
        let controller = PanelController(store: store)
        controller.togglePin(first)
        #expect(controller.flatItems.first?.id == first.id)
        #expect(controller.quickIndex(of: first) == 1)
        controller.searchText = "safari design"
        #expect(controller.flatItems.map(\.id) == [second.id])
        #expect(controller.selectedID == second.id)
        #expect(controller.filterCounts[.text] == 0)
        controller.filter = .text
        #expect(controller.flatItems.isEmpty)
        #expect(controller.selectedID == nil)
        controller.filter = .all
        controller.searchText = ""
        controller.selectedID = first.id
        controller.moveSelection(by: -1)
        #expect(controller.selectedID == second.id)
        controller.moveSelection(by: 1)
        #expect(controller.selectedID == first.id)
        #expect(store.flush())
    }
}
