import Foundation
import Testing
@testable import ClipVault

@Suite(.serialized)
@MainActor
struct HistoryQueryTests {
    @Test func searchMatchesAllTermsAcrossContentSourceAndFilePath() {
        let item = ClipItem(kind: .file, text: "Résumé.pdf", filePaths: ["/Users/example/Projects/2026/Résumé.pdf"],
                            sourceAppName: "Finder", sourceAppBundleID: "com.apple.finder", hash: "resume")
        var index = HistorySearchIndex()
        index.update([item])
        #expect(index.matching([item], query: "FINDER resume 2026").map(\.id) == [item.id])
        #expect(index.matching([item], query: "com.apple.finder").count == 1)
        #expect(index.matching([item], query: "\n\t ").count == 1)
        #expect(index.matching([item], query: "resume missing").isEmpty)
    }

    @Test func searchNormalizesWidthCaseAndAccents() {
        #expect(HistorySearchIndex.normalize("ＣＡＦÉ") == "cafe")
        let item = ClipItem(kind: .text, text: "你好，剪貼簿", hash: "chinese")
        var index = HistorySearchIndex()
        index.update([item])
        #expect(index.matching([item], query: "你好 剪貼").count == 1)
    }

    @Test func cachedSearchUpdatesAfterContentOrSourceChanges() {
        var item = ClipItem(kind: .text, text: "before", sourceAppName: "Notes", hash: "cache")
        var index = HistorySearchIndex()
        index.update([item])
        #expect(index.matching([item], query: "before").count == 1)
        item.text = "after"
        item.sourceAppName = "Safari"
        index.update([item])
        #expect(index.matching([item], query: "before").isEmpty)
        #expect(index.matching([item], query: "after safari").count == 1)
        index.update([])
        #expect(index.matching([item], query: "after").isEmpty)
    }

    @Test func groupingUsesInjectedCalendarAndPlacesPinsFirst() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let now = try #require(ISO8601DateFormatter().date(from: "2026-11-17T12:00:00Z"))
        func item(_ days: Int, pinned: Bool = false) -> ClipItem {
            var clip = ClipItem(kind: .text, text: "day \(days)", createdAt: now.addingTimeInterval(Double(days) * 86400), hash: "\(days)")
            clip.isPinned = pinned
            return clip
        }
        let clips = [item(0), item(-1), item(-3), item(-8), item(-30, pinned: true)]
        let sections = HistoryGrouping.sections(for: clips, filter: .all, now: now, calendar: calendar)
        #expect(sections.map(\.id) == ["pinned", "today", "yesterday", "week", "earlier"])
        #expect(sections.flatMap(\.items).first?.isPinned == true)
        #expect(sections.flatMap(\.items).count == clips.count)
    }

    @Test func textFilterIncludesRichTextButNotLinks() {
        let richText = ClipItem(kind: .richText, text: "rich", hash: "rich")
        let link = ClipItem(kind: .link, text: "https://example.com", hash: "link")
        #expect(HistoryFilter.text.matches(richText))
        #expect(!HistoryFilter.text.matches(link))
        #expect(!HistoryFilter.pinned.matches(richText))
        #expect(HistoryGrouping.sections(for: [], filter: .all).isEmpty)
    }

    @Test func searchingLargeHistoryUsesCachedDocuments() {
        let items = (0..<2000).map { index in
            ClipItem(kind: .text, text: String(repeating: "searchable clipboard content ", count: 100) + "unique-\(index)",
                     sourceAppName: "Notes", hash: "\(index)")
        }
        var index = HistorySearchIndex()
        index.update(items)
        for _ in 0..<10 {
            #expect(index.matching(items, query: "notes unique-1999").count == 1)
        }
    }
}
