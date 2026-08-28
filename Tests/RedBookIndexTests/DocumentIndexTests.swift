import Testing
@testable import RedBookIndex

struct DocumentIndexTests {

    @Test
    func defaultsToEmptyMaps() {
        let index = DocumentIndex()
        #expect(index.documentsByID.isEmpty == true)
        #expect(index.linksBySource.isEmpty == true)
        #expect(index.linksByTarget.isEmpty == true)
    }

    @Test
    func explicitValuesAreRetained() {
        let id = DocumentID(rawValue: "doc-1")
        let summary = DocumentSummary(id: id, title: "Doc One")
        let link = DocumentLink(source: id, target: .document(id))
        let index = DocumentIndex(
            documentsByID: [id: summary],
            linksBySource: [id: [link]],
            linksByTarget: [id: [link]]
        )
        #expect(index.documentsByID[id] == summary)
        #expect(index.linksBySource[id] == [link])
    }

    @Test
    func equatable() {
        #expect(DocumentIndex() == DocumentIndex())
        let id = DocumentID(rawValue: "doc-1")
        #expect(DocumentIndex(documentsByID: [id: DocumentSummary(id: id)]) != DocumentIndex())
    }

    @Test
    func documentIDIsHashableAndRawValuePreserving() {
        let a = DocumentID(rawValue: "same")
        let b = DocumentID(rawValue: "same")
        let c = DocumentID(rawValue: "different")
        #expect(a == b)
        #expect(a != c)
        #expect(a.rawValue == "same")
        #expect(Set([a, b, c]).count == 2)
    }

    @Test
    func documentSummaryDefaultsToNilTitle() {
        let summary = DocumentSummary(id: DocumentID(rawValue: "x"))
        #expect(summary.title == nil)
    }

    @Test
    func documentSummaryEquatable() {
        let id = DocumentID(rawValue: "x")
        #expect(DocumentSummary(id: id, title: "A") == DocumentSummary(id: id, title: "A"))
        #expect(DocumentSummary(id: id, title: "A") != DocumentSummary(id: id, title: "B"))
    }
}
