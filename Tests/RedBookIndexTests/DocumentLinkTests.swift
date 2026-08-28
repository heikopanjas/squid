import Foundation
import Testing
import RedBookCore
@testable import RedBookIndex

struct DocumentLinkTests {

    @Test
    func defaultsToNilLabelAndSpan() {
        let id = DocumentID(rawValue: "x")
        let link = DocumentLink(source: id, target: .path("a.org"))
        #expect(link.label == nil)
        #expect(link.span == nil)
    }

    @Test
    func explicitValuesAreRetained() {
        let id = DocumentID(rawValue: "x")
        let span = SourceSpan(start: .start, end: .start)
        let link = DocumentLink(source: id, target: .unresolved("?"), label: "See also", span: span)
        #expect(link.label == "See also")
        #expect(link.span == span)
    }

    @Test
    func equatable() {
        let id = DocumentID(rawValue: "x")
        #expect(DocumentLink(source: id, target: .path("a")) == DocumentLink(source: id, target: .path("a")))
        #expect(DocumentLink(source: id, target: .path("a")) != DocumentLink(source: id, target: .path("b")))
    }

    @Test
    func linkTargetCasesAreDistinct() throws {
        let id = DocumentID(rawValue: "x")
        let url = try #require(URL(string: "https://example.com"))
        #expect(LinkTarget.document(id) != LinkTarget.path("a"))
        #expect(LinkTarget.path("a") != LinkTarget.url(url))
        #expect(LinkTarget.url(url) != LinkTarget.unresolved("a"))
        #expect(LinkTarget.unresolved("a") == LinkTarget.unresolved("a"))
        #expect(LinkTarget.document(id) == LinkTarget.document(id))
        #expect(LinkTarget.url(url) == LinkTarget.url(url))
    }
}
